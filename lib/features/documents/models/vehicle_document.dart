import 'package:frontend/features/documents/models/document_expiry_status.dart';
import 'package:frontend/features/documents/models/document_type.dart';

class VehicleDocument {
  final int id;
  final int vehicleId;
  final DocumentType documentType;
  final String fileName;
  final DateTime? issueDate;
  final DateTime? expiryDate;
  final DateTime? uploadedAt;

  const VehicleDocument({
    required this.id,
    required this.vehicleId,
    required this.documentType,
    required this.fileName,
    this.issueDate,
    this.expiryDate,
    this.uploadedAt,
  });

  String get fileExtension {
    final lastDot = fileName.lastIndexOf('.');
    if (lastDot <= 0 || lastDot == fileName.length - 1) return '';
    return fileName.substring(lastDot + 1).toLowerCase();
  }

  bool get isImage =>
      const {'jpg', 'jpeg', 'png', 'webp'}.contains(fileExtension);

  bool get isPdf => fileExtension == 'pdf';

  String get mimeType {
    return switch (fileExtension) {
      'pdf' => 'application/pdf',
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => 'application/octet-stream',
    };
  }

  DocumentExpiryStatus expiryStatus({DateTime? now}) {
    return evaluateDocumentExpiry(expiryDate, now: now);
  }

  int? daysUntilExpiry({DateTime? now}) {
    final targetDate = expiryDate;
    if (targetDate == null) return null;
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final expiry = DateTime(targetDate.year, targetDate.month, targetDate.day);
    return expiry.difference(today).inDays;
  }

  factory VehicleDocument.fromJson(Map<String, dynamic> json) {
    return VehicleDocument(
      id: (json['id'] as num).toInt(),
      vehicleId: (json['vehicleId'] as num).toInt(),
      documentType: DocumentType.fromString(json['documentType'] as String?),
      fileName: json['fileName'] as String? ?? '',
      issueDate: json['issueDate'] != null
          ? DateTime.tryParse(json['issueDate'] as String)
          : null,
      expiryDate: json['expiryDate'] != null
          ? DateTime.tryParse(json['expiryDate'] as String)
          : null,
      uploadedAt: json['uploadedAt'] != null
          ? DateTime.tryParse(json['uploadedAt'] as String)
          : null,
    );
  }
}
