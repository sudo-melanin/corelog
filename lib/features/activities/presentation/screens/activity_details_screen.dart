import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:corelog/core/theme/theme.dart';
import 'package:corelog/features/activities/domain/entities/activity.dart';
import 'package:corelog/features/activities/presentation/providers/providers.dart';
import 'package:corelog/features/activities/presentation/widgets/create_activity_sheet.dart';

class ActivityDetailsScreen extends ConsumerWidget {
  const ActivityDetailsScreen({required this.activityId, super.key});

  final int activityId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activitiesAsync = ref.watch(activityNotifierProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Routine details'),
        actions: [
          activitiesAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
            data: (activities) {
              final exists = activities.any(
                (activity) => activity.id == activityId,
              );

              if (!exists) return const SizedBox.shrink();

              return IconButton(
                tooltip: 'Edit routine',
                onPressed: () {
                  final activity = activities.firstWhere(
                    (item) => item.id == activityId,
                  );
                  showEditActivitySheet(context, activity);
                },
                icon: const Icon(Icons.edit_outlined),
              );
            },
          ),
          IconButton(
            tooltip: 'Delete routine',
            onPressed: () async {
              final activities =
                  ref.read(activityNotifierProvider).valueOrNull ?? [];

              Activity? activity;
              for (final item in activities) {
                if (item.id == activityId) {
                  activity = item;
                  break;
                }
              }
              final selectedActivity = activity;
              if (selectedActivity == null) return;

              final shouldDelete = await showDialog<bool>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  title: const Text('Delete routine?'),
                  content: Text(
                    '“${selectedActivity.name}” will be deleted. '
                    'This action cannot be undone.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext, false),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(dialogContext, true),
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              );

              if (shouldDelete != true || !context.mounted) return;

              final messenger = ScaffoldMessenger.of(context);
              final success = await ref
                  .read(activityNotifierProvider.notifier)
                  .deleteActivity(activityId);

              if (!context.mounted) return;

              if (!success) {
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Could not delete this routine. Please try again.',
                    ),
                  ),
                );
                return;
              }

              await ref
                  .read(activityOccurrenceNotifierProvider.notifier)
                  .refresh();

              if (!context.mounted) return;

              context.pop();
              messenger.showSnackBar(
                const SnackBar(content: Text('Routine deleted.')),
              );
            },
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: activitiesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) =>
                const Center(child: Text('Could not load routine details.')),
            data: (activities) {
              final matches = activities.where(
                (activity) => activity.id == activityId,
              );

              if (matches.isEmpty) {
                return const Center(
                  child: Text('This routine could not be found.'),
                );
              }

              return _RoutineDetails(activity: matches.first);
            },
          ),
        ),
      ),
    );
  }
}

class _RoutineDetails extends StatelessWidget {
  const _RoutineDetails({required this.activity});

  final Activity activity;

  @override
  Widget build(BuildContext context) {
    final time = activity.targetTime;
    final duration = activity.targetDurationMinutes;
    final weekdayMask = activity.weekdayMask;

    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    final repeatDays = weekdayMask == null
        ? null
        : List.generate(7, (index) => index)
              .where((index) => (weekdayMask & (1 << index)) != 0)
              .map((index) => weekdays[index])
              .join(', ');

    return ListView(
      children: [
        Text(activity.name, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: AppSpacing.sm),
        Text(
          activity.isActive ? 'Active routine' : 'Inactive routine',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        if (activity.description != null &&
            activity.description!.trim().isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          Text(
            'About this routine',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(activity.description!),
        ],
        const SizedBox(height: AppSpacing.xl),
        Text('Schedule', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        _DetailRow(
          icon: Icons.repeat,
          label: 'Repeat',
          value: repeatDays ?? 'Not scheduled',
        ),
        if (time != null)
          _DetailRow(
            icon: Icons.schedule,
            label: 'Target time',
            value: TimeOfDay.fromDateTime(time).format(context),
          ),
        if (duration != null)
          _DetailRow(
            icon: Icons.timelapse,
            label: 'Target duration',
            value: '$duration minutes',
          ),
        const SizedBox(height: AppSpacing.xl),
        Text(
          'Created ${MaterialLocalizations.of(context).formatMediumDate(activity.createdAt)}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: AppSpacing.md),
          SizedBox(
            width: 112,
            child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
