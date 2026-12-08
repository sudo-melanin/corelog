import 'package:flutter/material.dart';

import 'package:corelog/core/theme/theme.dart';
import 'package:corelog/features/tasks/domain/entities/task_skip_reason.dart';

class SkipReasonTile extends StatelessWidget {
  const SkipReasonTile({required this.reason, required this.count, super.key});

  final TaskSkipReason reason;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              _formatSkipReason(reason),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Text(
            '$count',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.warning,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

String _formatSkipReason(TaskSkipReason reason) {
  switch (reason) {
    case TaskSkipReason.notEnoughTime:
      return 'Not enough time';
    case TaskSkipReason.higherPriorityCameUp:
      return 'Higher priority came up';
    case TaskSkipReason.lostFocus:
      return 'Lost focus';
    case TaskSkipReason.notFeelingWell:
      return 'Not feeling well';
    case TaskSkipReason.noLongerRelevant:
      return 'No longer relevant';
    case TaskSkipReason.other:
      return 'Other';
  }
}
