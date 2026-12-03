import 'package:material_ui/material_ui.dart';
import 'package:frontend/features/documents/models/document_expiry_status.dart';

class DocumentExpiryBadge extends StatelessWidget {
  final DocumentExpiryStatus status;
  final int? daysRemaining;

  const DocumentExpiryBadge({
    super.key,
    required this.status,
    this.daysRemaining,
  });

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border, dotColor) = switch (status) {
      DocumentExpiryStatus.expired => (
        const Color(0xFFFEF2F2),
        const Color(0xFFDC2626),
        const Color(0xFFFCA5A5),
        const Color(0xFFEF4444),
      ),
      DocumentExpiryStatus.expiringSoon => (
        const Color(0xFFFFFBEB),
        const Color(0xFF92400E),
        const Color(0xFFFDE68A),
        const Color(0xFFF59E0B),
      ),
      DocumentExpiryStatus.valid => (
        const Color(0xFFF0FDF4),
        const Color(0xFF166534),
        const Color(0xFFBBF7D0),
        const Color(0xFF22C55E),
      ),
      DocumentExpiryStatus.noExpiry => (
        const Color(0xFFF4F4F5),
        const Color(0xFF52525B),
        const Color(0xFFE4E4E7),
        const Color(0xFF71717A),
      ),
    };

    final text =
        status == DocumentExpiryStatus.expiringSoon && daysRemaining != null
        ? (daysRemaining == 0
              ? 'Expires today'
              : 'Expiring in $daysRemaining d')
        : status.label;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              color: fg,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}
