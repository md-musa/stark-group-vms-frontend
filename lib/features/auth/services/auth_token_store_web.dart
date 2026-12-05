import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:math';
import 'dart:typed_data';

// ignore: depend_on_referenced_packages
import 'package:web/web.dart' as web;
import 'package:frontend/features/auth/services/auth_token_store.dart';

class _WebCryptoIndexedDbTokenStore implements AuthTokenStore {
  static const String _dbName = 'fleetora_auth';
  static const String _storeName = 'tokens';
  static const String _keyRecordId = 'wrapping_key';
  static const String _tokenRecordId = 'refresh_payload';

  String? _accessToken;
  String? _memoryRefreshToken;
  final Random _random = Random.secure();

  @override
  String? get accessToken => _accessToken;

  @override
  void setAccessToken(String? token) {
    _accessToken = token;
  }

  bool get _canUseWebCrypto => web.window.isSecureContext;

  @override
  Future<void> saveRefreshToken(String? token) async {
    _memoryRefreshToken = token;
    if (token == null || token.isEmpty) {
      await _deleteStoredRecord(_tokenRecordId);
      return;
    }
    if (!_canUseWebCrypto) return;

    try {
      final db = await _openDatabase();
      final key = await _getOrCreateKey(db);
      final iv = Uint8List.fromList(
        List<int>.generate(12, (_) => _random.nextInt(256)),
      );
      final plainBytes = Uint8List.fromList(utf8.encode(token));

      final encryptedAny = await web.window.crypto.subtle
          .encrypt(
            {'name': 'AES-GCM', 'iv': iv.toJS}.jsify()!,
            key,
            plainBytes.toJS,
          )
          .toDart;
      final cipherBytes = (encryptedAny as JSArrayBuffer).toDart.asUint8List();

      final payloadJson = jsonEncode({
        'iv': base64Encode(iv),
        'ct': base64Encode(cipherBytes),
      });
      await _putRecord(db, _tokenRecordId, payloadJson.toJS);
      db.close();
    } catch (_) {
      // Fallback stays strictly in memory; never write plain-text tokens to localStorage.
    }
  }

  @override
  Future<String?> readRefreshToken() async {
    if (_memoryRefreshToken != null && _memoryRefreshToken!.isNotEmpty) {
      return _memoryRefreshToken;
    }
    if (!_canUseWebCrypto) return null;

    try {
      final db = await _openDatabase();
      final keyAny = await _getRecord(db, _keyRecordId);
      final payloadAny = await _getRecord(db, _tokenRecordId);
      db.close();

      if (keyAny == null || payloadAny == null) {
        return null;
      }

      final payloadStr = (payloadAny as JSString).toDart;
      final map = jsonDecode(payloadStr) as Map<String, dynamic>;
      final iv = base64Decode(map['iv'] as String);
      final cipherBytes = base64Decode(map['ct'] as String);

      final decryptedAny = await web.window.crypto.subtle
          .decrypt(
            {'name': 'AES-GCM', 'iv': iv.toJS}.jsify()!,
            keyAny as web.CryptoKey,
            cipherBytes.toJS,
          )
          .toDart;
      final plainBytes = (decryptedAny as JSArrayBuffer).toDart.asUint8List();
      final decoded = utf8.decode(plainBytes);
      _memoryRefreshToken = decoded;
      return decoded;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> clear() async {
    _accessToken = null;
    _memoryRefreshToken = null;
    await _deleteStoredRecord(_tokenRecordId);
    await _deleteStoredRecord(_keyRecordId);
  }

  Future<web.IDBDatabase> _openDatabase() {
    final completer = Completer<web.IDBDatabase>();
    final request = web.window.indexedDB.open(_dbName, 1);

    request.onupgradeneeded = ((web.Event _) {
      final db = request.result as web.IDBDatabase;
      if (!db.objectStoreNames.contains(_storeName)) {
        db.createObjectStore(_storeName);
      }
    }).toJS;

    request.onsuccess = ((web.Event _) {
      if (!completer.isCompleted) {
        completer.complete(request.result as web.IDBDatabase);
      }
    }).toJS;

    request.onerror = ((web.Event _) {
      if (!completer.isCompleted) {
        completer.completeError(
          request.error ?? StateError('IndexedDB open error'),
        );
      }
    }).toJS;

    return completer.future;
  }

  Future<web.CryptoKey> _getOrCreateKey(web.IDBDatabase db) async {
    final existing = await _getRecord(db, _keyRecordId);
    if (existing != null) {
      return existing as web.CryptoKey;
    }

    final generatedAny = await web.window.crypto.subtle
        .generateKey(
          {'name': 'AES-GCM', 'length': 256}.jsify()!,
          false,
          ['encrypt'.toJS, 'decrypt'.toJS].toJS,
        )
        .toDart;
    final key = generatedAny as web.CryptoKey;
    await _putRecord(db, _keyRecordId, key);
    return key;
  }

  Future<JSAny?> _getRecord(web.IDBDatabase db, String key) {
    final completer = Completer<JSAny?>();
    final tx = db.transaction(_storeName.toJS, 'readonly');
    final store = tx.objectStore(_storeName);
    final req = store.get(key.toJS);

    req.onsuccess = ((web.Event _) {
      if (!completer.isCompleted) completer.complete(req.result);
    }).toJS;
    req.onerror = ((web.Event _) {
      if (!completer.isCompleted) {
        completer.completeError(req.error ?? StateError('IndexedDB get error'));
      }
    }).toJS;
    return completer.future;
  }

  Future<void> _putRecord(web.IDBDatabase db, String key, JSAny value) {
    final completer = Completer<void>();
    final tx = db.transaction(_storeName.toJS, 'readwrite');
    final store = tx.objectStore(_storeName);
    final req = store.put(value, key.toJS);

    req.onsuccess = ((web.Event _) {
      if (!completer.isCompleted) completer.complete();
    }).toJS;
    req.onerror = ((web.Event _) {
      if (!completer.isCompleted) {
        completer.completeError(req.error ?? StateError('IndexedDB put error'));
      }
    }).toJS;
    return completer.future;
  }

  Future<void> _deleteStoredRecord(String key) async {
    try {
      final db = await _openDatabase();
      final completer = Completer<void>();
      final tx = db.transaction(_storeName.toJS, 'readwrite');
      final store = tx.objectStore(_storeName);
      final req = store.delete(key.toJS);
      req.onsuccess = ((web.Event _) {
        db.close();
        if (!completer.isCompleted) completer.complete();
      }).toJS;
      req.onerror = ((web.Event _) {
        db.close();
        if (!completer.isCompleted) completer.complete();
      }).toJS;
      await completer.future;
    } catch (_) {
      // Ignore cleanup errors on locked/unavailable browser contexts.
    }
  }
}

AuthTokenStore createPlatformAuthTokenStore() =>
    _WebCryptoIndexedDbTokenStore();
