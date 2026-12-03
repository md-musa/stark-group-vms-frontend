import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/features/documents/models/upload_document_request.dart';
import 'package:frontend/features/documents/services/document_file_helper_stub.dart'
    if (dart.library.js_interop) 'package:frontend/features/documents/services/document_file_helper_web.dart';

abstract class DocumentFileHelper {
  Future<SelectedDocumentFile?> pickDocumentFile();

  Future<void> saveDownloadedBytes(
    Uint8List bytes,
    String fileName,
    String mimeType,
  );

  Future<void> openPreviewBytes(
    Uint8List bytes,
    String fileName,
    String mimeType,
  );
}

final documentFileHelperProvider = Provider<DocumentFileHelper>((ref) {
  return createDocumentFileHelper();
});
