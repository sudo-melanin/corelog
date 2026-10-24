import 'package:corelog/features/tasks/domain/entities/task_status.dart';
import 'package:flutter/material.dart';

import 'package:corelog/core/theme/theme.dart';
import 'package:corelog/features/activities/domain/entities/activity.dart';
import 'package:corelog/features/activities/domain/entities/activity_occurrence.dart';
import 'package:corelog/features/tasks/domain/entities/task.dart';
import 'activity_streak_badge.dart';

class TodayActivityCard extends StatelessWidget {
  const TodayActivityCard({
    required this.activity,
    required this.occurrence,
    required this.streak,
    required this.onComplete,
    this.onScheduleTask,
    this.linkedTask,
    this.onViewTask,
    super.key,
  });

  final Activity activity;
  final ActivityOccurrence occurrence;
  final int streak;
  final VoidCallback? onScheduleTask;
  final VoidCallback? onViewTask;
  final VoidCallback onComplete;
  final Task? linkedTask;

  @override
  Widget build(BuildContext context) {
    final isCompleted = occurrence.status == ActivityOccurrenceStatus.completed;

    final targetTime = activity.targetTime;
    final duration = activity.targetDurationMinutes;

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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activity.name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (targetTime != null || duration != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        [
                          if (targetTime != null)
                            TimeOfDay.fromDateTime(targetTime).format(context),
                          if (duration != null) '$duration min',
                        ].join(' · '),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
              ActivityStreakBadge(streak: streak),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (isCompleted)
            Row(
              children: [
                const Icon(Icons.check_circle_outline, size: 18),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  'Completed',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ],
            )
          else if (linkedTask != null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _taskStatusLabel(linkedTask!.status),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (linkedTask!.status == TaskStatus.skipped) ...[
                  if (linkedTask!.skipReason != null)
                    Text(
                      'Reason: ${linkedTask!.skipReason!.name}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  if (linkedTask!.skipNote?.trim().isNotEmpty ?? false)
                    Text(
                      linkedTask!.skipNote!,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ] else ...[
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: onViewTask,
                      icon: const Icon(Icons.open_in_new),
                      label: const Text('View task'),
                    ),
                  ),
                ],
              ],
            )
          else
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onScheduleTask,
                    icon: const Icon(Icons.add_task),
                    label: const Text('Add task'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: FilledButton(
                    onPressed: onComplete,
                    child: const Text('Mark complete'),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  String _taskStatusLabel(TaskStatus status) {
    switch (status) {
      case TaskStatus.pending:
        return 'Task pending';
      case TaskStatus.inProgress:
        return 'Task in progress';
      case TaskStatus.paused:
        return 'Task paused';
      case TaskStatus.completed:
        return 'Task completed';
      case TaskStatus.skipped:
        return 'Task skipped';
    }
  }
}
