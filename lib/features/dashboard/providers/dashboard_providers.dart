import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/features/dashboard/models/dashboard_summary.dart';
import 'package:frontend/features/dashboard/models/document_expiry_summary.dart';
import 'package:frontend/features/dashboard/models/maintenance_summary.dart';
import 'package:frontend/features/dashboard/repositories/dashboard_repository.dart';

final dashboardSummaryProvider = FutureProvider.autoDispose<DashboardSummary>(
  (ref) {
    final repository = ref.watch(dashboardRepositoryProvider);
    return repository.getSummary();
  },
);

final documentExpirySummaryProvider =
    FutureProvider.autoDispose<DocumentExpirySummary>((ref) {
      final repository = ref.watch(dashboardRepositoryProvider);
      return repository.getDocumentExpirySummary();
    });

final maintenanceSummaryProvider =
    FutureProvider.autoDispose<MaintenanceSummary>((ref) {
      final repository = ref.watch(dashboardRepositoryProvider);
      return repository.getMaintenanceSummary();
    });
