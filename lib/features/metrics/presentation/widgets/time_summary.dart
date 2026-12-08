import 'package:flutter/material.dart';

import 'package:corelog/core/theme/theme.dart';
import 'package:corelog/features/metrics/presentation/utils/format_duration.dart';

class TimeSummary extends StatelessWidget {
  const TimeSummary({
    required this.plannedDuration,
    required this.actualDuration,
    super.key,
  });

  final Duration plannedDuration;
  final Duration actualDuration;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _TimeCard(label: 'Planned', duration: plannedDuration),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _TimeCard(
            label: 'Actual',
            duration: actualDuration,
            accentColor: AppColors.primary,
          ),
        ),
      ],
    );
  }
}

class _TimeCard extends StatelessWidget {
  const _TimeCard({
    required this.label,
    required this.duration,
    this.accentColor,
  });

  final String label;
  final Duration duration;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: AppSpacing.xs),
          Text(
            formatDuration(duration),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: accentColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
