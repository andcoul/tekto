import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../recovery/data/local_training_history.dart';
import '../../subscription/domain/entitlement_provider.dart';
import '../data/progress_repository.dart';
import 'monthly_report.dart';

final progressRepositoryProvider = Provider<ProgressRepository>((ref) => ProgressRepository(
      db: ref.watch(appDatabaseProvider),
      syncQueue: ref.watch(syncQueueProvider),
      clock: ref.watch(clockProvider),
    ));

/// Progress for the signed-in user from the device DB (FR-039–FR-041). Free users get the last
/// 4 weeks; Pro users the full history and muscle balance (FR-040).
final progressDataProvider = FutureProvider.autoDispose<ProgressData?>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return null;
  final isPro = (await ref.watch(entitlementProvider.future)).isPro;
  return ref.watch(progressRepositoryProvider).load(userId, isPro: isPro);
});

/// Workouts a week the user plans, or null before the profile is on the device.
final weeklyGoalProvider = FutureProvider.autoDispose<int?>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return null;
  return (await ref.watch(localTrainingHistoryProvider).user(userId))?.daysPerWeek;
});

/// Months that have a report, newest first (FR-059).
final reportMonthsProvider = FutureProvider.autoDispose<List<DateTime>>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return const [];
  return ref.watch(progressRepositoryProvider).reportMonths(userId);
});

final monthlyReportProvider = FutureProvider.autoDispose.family<MonthlyReport?, DateTime>((ref, month) async {
  final userId = ref.watch(currentUserIdProvider);
  return userId == null ? null : ref.watch(progressRepositoryProvider).loadReport(userId, month);
});
