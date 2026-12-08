import 'package:corelog/features/activities/presentation/providers/activity_providers.dart';
import 'package:corelog/features/metrics/domain/entities/productivity_metrics.dart';
import 'package:corelog/features/tasks/presentation/providers/task_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:corelog/features/metrics/domain/usecases/usecases.dart';
import 'package:corelog/features/metrics/domain/entities/overall_progress.dart';

final getProductivityMetricsProvider = Provider<GetProductivityMetrics>((ref) {
  return GetProductivityMetrics(ref.watch(activityHistoryRepositoryProvider));
});

final getOverallProgressProvider = Provider<GetOverallProgress>((ref) {
  return GetOverallProgress(
    activityRepository: ref.watch(activityRepositoryProvider),
    occurrenceRepository: ref.watch(activityOccurrenceRepositoryProvider),
    taskRepository: ref.watch(taskRepositoryProvider),
    getProductivityMetrics: ref.watch(getProductivityMetricsProvider),
  );
});

final overallProgressProvider = FutureProvider.autoDispose
    .family<OverallProgress, ({DateTime start, DateTime end})>((
      ref,
      period,
    ) async {
      final getProgress = ref.watch(getOverallProgressProvider);

      final result = await getProgress(
        startDate: period.start,
        endDate: period.end,
      );

      return result.fold((failure) => throw failure, (progress) => progress);
    });

final productivityMetricsProvider = FutureProvider.autoDispose
    .family<ProductivityMetrics, ({DateTime start, DateTime end})>((
      ref,
      period,
    ) async {
      final getMetrics = ref.watch(getProductivityMetricsProvider);

      final result = await getMetrics(
        startDate: period.start,
        endDate: period.end,
      );

      return result.fold((failure) => throw failure, (metrics) => metrics);
    });

final metricsActivitiesProvider = FutureProvider.autoDispose((ref) async {
  final repository = ref.watch(activityRepositoryProvider);

  final result = await repository.getActivities();

  return result.fold((failure) => throw failure, (activities) => activities);
});
