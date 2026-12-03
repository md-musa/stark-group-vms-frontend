enum DocumentType {
  registration('REGISTRATION', 'Registration'),
  taxToken('TAX_TOKEN', 'Tax Token'),
  insurance('INSURANCE', 'Insurance'),
  fitnessCertificate('FITNESS_CERTIFICATE', 'Fitness Certificate'),
  other('OTHER', 'Other');

  final String value;
  final String label;

  const DocumentType(this.value, this.label);

  static DocumentType fromString(String? value) {
    if (value == null) return DocumentType.other;
    final normalized = value.trim().toUpperCase();
    return DocumentType.values.firstWhere(
      (e) => e.value == normalized,
      orElse: () => DocumentType.other,
    );
  }
}
