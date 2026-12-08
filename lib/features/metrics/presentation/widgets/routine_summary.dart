import 'package:flutter/material.dart';

import 'package:corelog/core/theme/theme.dart';
import 'package:corelog/features/metrics/domain/entities/overall_progress.dart';
import 'package:corelog/features/metrics/presentation/widgets/metrics_shared_widgets.dart';

class RoutineSummary extends StatelessWidget {
  const RoutineSummary({required this.progress, super.key});

  final OverallProgress progress;

  @override
  Widget build(BuildContext context) {
    final percentage = (progress.routineCompletionRate * 100).round();

    return MetricsSection(
      children: [
        ListTile(
          title: const Text('Completion rate'),
          trailing: Text(
            '$percentage%',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        ProgressCountRow(
          label: 'Completed',
          count: progress.completedRoutineCount,
          color: AppColors.success,
        ),
        ProgressCountRow(
          label: 'Missed',
          count: progress.missedRoutineCount,
          color: AppColors.error,
        ),
        ProgressCountRow(
          label: 'Skipped',
          count: progress.skippedRoutineCount,
          color: AppColors.warning,
        ),
        ProgressCountRow(label: 'Pending', count: progress.pendingRoutineCount),
        ProgressCountRow(label: 'Unknown', count: progress.unknownRoutineCount),
      ],
    );
  }
}
