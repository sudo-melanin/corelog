import 'package:flutter/material.dart';

import 'package:corelog/core/theme/theme.dart';
import 'package:corelog/features/metrics/domain/entities/overall_progress.dart';
import 'package:corelog/features/metrics/presentation/widgets/metrics_shared_widgets.dart';

class OpenTaskSummary extends StatelessWidget {
  const OpenTaskSummary({required this.progress, super.key});

  final OverallProgress progress;

  @override
  Widget build(BuildContext context) {
    return MetricsSection(
      children: [
        ProgressCountRow(label: 'Pending', count: progress.pendingTaskCount),
        ProgressCountRow(
          label: 'In progress',
          count: progress.inProgressTaskCount,
        ),
        ProgressCountRow(label: 'Paused', count: progress.pausedTaskCount),
        ProgressCountRow(
          label: 'Overdue',
          count: progress.overdueTaskCount,
          color: AppColors.error,
        ),
      ],
    );
  }
}
