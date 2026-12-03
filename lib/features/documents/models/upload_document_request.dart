import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:intl/intl.dart';
import 'package:frontend/features/documents/models/document_type.dart';

const int maxDocumentFileSizeBytes = 10 * 1024 * 1024;

const Map<String, String> allowedDocumentMimeTypes = {
  'pdf': 'application/pdf',
  'jpg': 'image/jpeg',
  'jpeg': 'image/jpeg',
  'png': 'image/png',
  'webp': 'image/webp',
};

class SelectedDocumentFile {
  final String fileName;
  final Uint8List bytes;
  final String? browserMimeType;

  const SelectedDocumentFile({
    required this.fileName,
    required this.bytes,
    this.browserMimeType,
  });

  int get sizeBytes => bytes.length;

  String get extension {
    final lastDot = fileName.lastIndexOf('.');
    if (lastDot <= 0 || lastDot == fileName.length - 1) return '';
    return fileName.substring(lastDot + 1).toLowerCase();
  }

  String? get resolvedContentType {
    final expected = allowedDocumentMimeTypes[extension];
    if (expected != null) return expected;
    if (browserMimeType != null && browserMimeType!.trim().isNotEmpty) {
      return browserMimeType!.trim().toLowerCase();
    }
    return null;
  }

  String? validate() {
    if (bytes.isEmpty) {
      return 'Selected file must not be empty.';
    }
    if (bytes.length > maxDocumentFileSizeBytes) {
      return 'File size must not exceed 10 MB.';
    }
    if (!allowedDocumentMimeTypes.containsKey(extension)) {
      return 'Unsupported file type. Allowed: pdf, jpg, jpeg, png, webp.';
    }
    return null;
  }
}

class UploadDocumentRequest {
  final DocumentType documentType;
  final DateTime? issueDate;
  final DateTime? expiryDate;
  final SelectedDocumentFile file;

  const UploadDocumentRequest({
    required this.documentType,
    this.issueDate,
    this.expiryDate,
    required this.file,
  });

  FormData toFormData() {
    final dateFormat = DateFormat('yyyy-MM-dd');
    final contentType = file.resolvedContentType;

    final map = <String, dynamic>{
      'documentType': documentType.value,
      if (issueDate != null) 'issueDate': dateFormat.format(issueDate!),
      if (expiryDate != null) 'expiryDate': dateFormat.format(expiryDate!),
      'file': MultipartFile.fromBytes(
        file.bytes,
        filename: file.fileName,
        contentType: contentType != null
            ? DioMediaType.parse(contentType)
            : null,
      ),
    };

    return FormData.fromMap(map);
  }
}
