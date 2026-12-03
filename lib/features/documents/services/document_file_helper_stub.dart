import 'dart:typed_data';

import 'package:frontend/features/documents/models/upload_document_request.dart';
import 'package:frontend/features/documents/services/document_file_helper.dart';

class _StubDocumentFileHelper implements DocumentFileHelper {
  @override
  Future<SelectedDocumentFile?> pickDocumentFile() async => null;

  @override
  Future<void> saveDownloadedBytes(
    Uint8List bytes,
    String fileName,
    String mimeType,
  ) async {}

  @override
  Future<void> openPreviewBytes(
    Uint8List bytes,
    String fileName,
    String mimeType,
  ) async {}
}

DocumentFileHelper createDocumentFileHelper() => _StubDocumentFileHelper();
