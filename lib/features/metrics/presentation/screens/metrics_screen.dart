import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:corelog/core/theme/theme.dart';
import 'package:corelog/features/metrics/presentation/providers/providers.dart';
import 'package:corelog/features/metrics/presentation/utils/metrics_period.dart';
import 'package:corelog/features/metrics/presentation/widgets/widgets.dart';
import 'package:corelog/features/metrics/presentation/utils/format_metrics_period_label.dart';

class MetricsScreen extends ConsumerStatefulWidget {
  const MetricsScreen({super.key});

  @override
  ConsumerState<MetricsScreen> createState() => _MetricsScreenState();
}

class _MetricsScreenState extends ConsumerState<MetricsScreen> {
  MetricsPeriod _selectedPeriod = MetricsPeriod.daily;
  int _periodOffset = 0;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));

    final range = _selectedPeriod.dateRange(today, offset: _periodOffset);

    // Exclude future dates from the current reporting period.
    final end = _periodOffset == 0 && range.end.isAfter(tomorrow)
        ? tomorrow
        : range.end;

    final periodLabel = formatMetricsPeriodLabel(
      period: _selectedPeriod,
      start: range.start,
      end: end,
      today: today,
    );

    final progressAsync = ref.watch(
      overallProgressProvider((start: range.start, end: end)),
    );

    final activitiesAsync = ref.watch(metricsActivitiesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Productivity')),
      body: progressAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Text(
              'Unable to load productivity metrics.',
              style: Theme.of(context).textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
          ),
        ),
        data: (progress) {
          final metrics = progress.productivityMetrics;
          final activities = activitiesAsync.valueOrNull ?? [];

          final activityNames = {
            for (final activity in activities) activity.id: activity.name,
          };

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xl,
            ),
            children: [
              MetricsPeriodSelector(
                selectedPeriod: _selectedPeriod,
                periodLabel: periodLabel,
                canGoForward: _periodOffset < 0,
                onChanged: (period) {
                  setState(() {
                    _selectedPeriod = period;
                    _periodOffset = 0;
                  });
                },
                onPrevious: () {
                  setState(() => _periodOffset--);
                },
                onNext: () {
                  if (_periodOffset < 0) {
                    setState(() => _periodOffset++);
                  }
                },
              ),
              const SizedBox(height: AppSpacing.lg),

              const MetricsSectionTitle(title: 'Routine Consistency'),
              const SizedBox(height: AppSpacing.sm),
              RoutineSummary(progress: progress),

              const SizedBox(height: AppSpacing.lg),
              const MetricsSectionTitle(title: 'Task Completion'),
              const SizedBox(height: AppSpacing.sm),
              CompletionSummary(
                periodLabel: periodLabel,
                completionRate: progress.taskCompletionRate,
                completedCount: progress.completedTaskCount,
                skippedCount: progress.skippedTaskCount,
              ),

              const SizedBox(height: AppSpacing.lg),
              const MetricsSectionTitle(title: 'Open Tasks'),
              const SizedBox(height: AppSpacing.sm),
              OpenTaskSummary(progress: progress),

              const SizedBox(height: AppSpacing.lg),
              const MetricsSectionTitle(title: 'Time'),
              const SizedBox(height: AppSpacing.sm),
              TimeSummary(
                plannedDuration: metrics.plannedDuration,
                actualDuration: metrics.actualDuration,
              ),

              if (metrics.activityBreakdown.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                const MetricsSectionTitle(title: 'Activity Time'),
                const SizedBox(height: AppSpacing.sm),
                MetricsSection(
                  children: metrics.activityBreakdown.entries
                      .map(
                        (entry) => ActivityMetricTile(
                          name: activityNames[entry.key] ?? 'Unknown activity',
                          duration: entry.value,
                        ),
                      )
                      .toList(),
                ),
              ],

              if (metrics.skipReasonBreakdown.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                const MetricsSectionTitle(title: 'Skip Reasons'),
                const SizedBox(height: AppSpacing.sm),
                MetricsSection(
                  children: metrics.skipReasonBreakdown.entries
                      .map(
                        (entry) => SkipReasonTile(
                          reason: entry.key,
                          count: entry.value,
                        ),
                      )
                      .toList(),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
