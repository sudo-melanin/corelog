import 'package:flutter/material.dart';

import 'package:corelog/core/theme/theme.dart';

class DailyActivitySummary extends StatelessWidget {
  const DailyActivitySummary({
    required this.scheduledCount,
    required this.completedCount,
    super.key,
  });

  final int scheduledCount;
  final int completedCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SummaryItem(label: 'Scheduled', value: scheduledCount),
          ),
          Container(width: 1, height: 40, color: AppColors.divider),
          Expanded(
            child: _SummaryItem(label: 'Completed', value: completedCount),
          ),
        ],
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  const _SummaryItem({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text('$value', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: AppSpacing.xs),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
