class DocumentExpirySummary {
  final int expiredDocuments;
  final int expiringSoonDocuments;
  final int validDocuments;
  final int totalDocumentsWithExpiry;
  final int expiringWindowDays;
  final DateTime? windowStartDate;
  final DateTime? windowEndDate;

  const DocumentExpirySummary({
    required this.expiredDocuments,
    required this.expiringSoonDocuments,
    required this.validDocuments,
    required this.totalDocumentsWithExpiry,
    required this.expiringWindowDays,
    this.windowStartDate,
    this.windowEndDate,
  });

  factory DocumentExpirySummary.fromJson(Map<String, dynamic> json) {
    return DocumentExpirySummary(
      expiredDocuments: (json['expiredDocuments'] as num?)?.toInt() ?? 0,
      expiringSoonDocuments:
          (json['expiringSoonDocuments'] as num?)?.toInt() ?? 0,
      validDocuments: (json['validDocuments'] as num?)?.toInt() ?? 0,
      totalDocumentsWithExpiry:
          (json['totalDocumentsWithExpiry'] as num?)?.toInt() ?? 0,
      expiringWindowDays: (json['expiringWindowDays'] as num?)?.toInt() ?? 30,
      windowStartDate: json['windowStartDate'] != null
          ? DateTime.tryParse(json['windowStartDate'] as String)
          : null,
      windowEndDate: json['windowEndDate'] != null
          ? DateTime.tryParse(json['windowEndDate'] as String)
          : null,
    );
  }
}
