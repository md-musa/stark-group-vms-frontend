import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

// ignore: depend_on_referenced_packages
import 'package:web/web.dart' as web;
import 'package:frontend/features/documents/models/upload_document_request.dart';
import 'package:frontend/features/documents/services/document_file_helper.dart';

class _WebDocumentFileHelper implements DocumentFileHelper {
  @override
  Future<SelectedDocumentFile?> pickDocumentFile() {
    final completer = Completer<SelectedDocumentFile?>();
    final input = web.HTMLInputElement()
      ..type = 'file'
      ..accept = '.pdf,.jpg,.jpeg,.png,.webp';

    late StreamSubscription<web.Event> changeSub;
    late StreamSubscription<web.Event> cancelSub;

    void cleanup() {
      changeSub.cancel();
      cancelSub.cancel();
    }

    changeSub = web.EventStreamProviders.changeEvent.forTarget(input).listen((
      _,
    ) async {
      cleanup();
      final files = input.files;
      final file = files?.item(0);
      if (file == null) {
        if (!completer.isCompleted) completer.complete(null);
        return;
      }

      try {
        final buffer = await file.arrayBuffer().toDart;
        final bytes = buffer.toDart.asUint8List();
        if (!completer.isCompleted) {
          completer.complete(
            SelectedDocumentFile(
              fileName: file.name,
              bytes: bytes,
              browserMimeType: file.type,
            ),
          );
        }
      } catch (e) {
        if (!completer.isCompleted) completer.completeError(e);
      }
    });

    cancelSub = web.EventStreamProviders.cancelEvent.forTarget(input).listen((
      _,
    ) {
      cleanup();
      if (!completer.isCompleted) completer.complete(null);
    });

    input.click();
    return completer.future;
  }

  @override
  Future<void> saveDownloadedBytes(
    Uint8List bytes,
    String fileName,
    String mimeType,
  ) async {
    final blob = web.Blob(
      [bytes.toJS].toJS,
      web.BlobPropertyBag(type: mimeType),
    );
    final url = web.URL.createObjectURL(blob);
    final anchor = web.HTMLAnchorElement()
      ..href = url
      ..download = fileName;
    web.document.body?.append(anchor);
    anchor.click();
    anchor.remove();
    Future<void>.delayed(
      const Duration(seconds: 1),
      () => web.URL.revokeObjectURL(url),
    );
  }

  @override
  Future<void> openPreviewBytes(
    Uint8List bytes,
    String fileName,
    String mimeType,
  ) async {
    final blob = web.Blob(
      [bytes.toJS].toJS,
      web.BlobPropertyBag(type: mimeType),
    );
    final url = web.URL.createObjectURL(blob);
    web.window.open(url, '_blank');
    Future<void>.delayed(
      const Duration(minutes: 1),
      () => web.URL.revokeObjectURL(url),
    );
  }
}

DocumentFileHelper createDocumentFileHelper() => _WebDocumentFileHelper();
