enum DocumentExpiryStatus {
  expired('Expired'),
  expiringSoon('Expiring Soon'),
  valid('Valid'),
  noExpiry('No Expiry');

  final String label;

  const DocumentExpiryStatus(this.label);
}

const int documentExpiringWindowDays = 30;

DocumentExpiryStatus evaluateDocumentExpiry(
  DateTime? expiryDate, {
  DateTime? now,
}) {
  if (expiryDate == null) return DocumentExpiryStatus.noExpiry;

  final ref = now ?? DateTime.now();
  final today = DateTime(ref.year, ref.month, ref.day);
  final expiry = DateTime(expiryDate.year, expiryDate.month, expiryDate.day);

  if (expiry.isBefore(today)) {
    return DocumentExpiryStatus.expired;
  }

  final soonEnd = today.add(const Duration(days: documentExpiringWindowDays));
  if (!expiry.isAfter(soonEnd)) {
    return DocumentExpiryStatus.expiringSoon;
  }

  return DocumentExpiryStatus.valid;
}
