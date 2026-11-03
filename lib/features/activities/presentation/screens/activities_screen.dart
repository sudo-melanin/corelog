import 'package:corelog/features/activities/domain/entities/activity_occurrence.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:corelog/features/tasks/presentation/providers/task_notifier.dart';

import 'package:corelog/core/theme/theme.dart';
import 'package:corelog/features/activities/presentation/providers/providers.dart';
import 'package:corelog/features/activities/presentation/widgets/create_activity_sheet.dart';
import 'package:corelog/features/activities/presentation/widgets/daily_activity_summary.dart';
import 'package:corelog/features/activities/presentation/widgets/today_activity_card.dart';
import 'package:corelog/features/tasks/presentation/widgets/create_task_dialog.dart';

class ActivitiesScreen extends ConsumerWidget {
  const ActivitiesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final occurrencesAsync = ref.watch(activityOccurrenceNotifierProvider);
    final tasksAsync = ref.watch(taskNotifierProvider);
    final today = DateTime.now();

    return Scaffold(
      appBar: AppBar(title: const Text('Activities')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: occurrencesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Could not load today’s activities.'),
                  const SizedBox(height: AppSpacing.sm),
                  TextButton(
                    onPressed: () => ref
                        .read(activityOccurrenceNotifierProvider.notifier)
                        .refresh(),
                    child: const Text('Try again'),
                  ),
                ],
              ),
            ),
            data: (_) {
              final items = ref
                  .read(activityOccurrenceNotifierProvider.notifier)
                  .todayOccurrences;
              final completedCount = items
                  .where(
                    (item) =>
                        item.occurrence.status ==
                        ActivityOccurrenceStatus.completed,
                  )
                  .length;
              final tasks = tasksAsync.valueOrNull;
              return RefreshIndicator(
                onRefresh: () async {
                  await ref
                      .read(activityOccurrenceNotifierProvider.notifier)
                      .refresh();
                  await ref.read(activityNotifierProvider.notifier).refresh();
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    Text(
                      'Today’s activities',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      MaterialLocalizations.of(context).formatMediumDate(today),
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    DailyActivitySummary(
                      scheduledCount: items.length,
                      completedCount: completedCount,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    if (items.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.xl,
                        ),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.event_available_outlined,
                              size: 40,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              'Nothing scheduled for today',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'Create a routine to give your day some structure.',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      )
                    else
                      ...items.map((item) {
                        final linkedTask = tasks
                            ?.where(
                              (task) => task.occurrenceId == item.occurrence.id,
                            )
                            .firstOrNull;

                        return Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.md),
                          child: TodayActivityCard(
                            activity: item.activity,
                            occurrence: item.occurrence,
                            streak:
                                ref
                                    .watch(
                                      activityStreakProvider(item.activity.id),
                                    )
                                    .value ??
                                0,
                            linkedTask: linkedTask,
                            onScheduleTask: tasks == null
                                ? null
                                : () => showCreateTaskDialog(
                                    context,
                                    ref,
                                    initialActivity: item.activity,
                                    initialOccurrence: item.occurrence,
                                  ),
                            onViewTask: linkedTask == null
                                ? null
                                : () => context.push(
                                    '/tasks/details',
                                    extra: linkedTask,
                                  ),
                            onComplete: () async {
                              final success = await ref
                                  .read(
                                    activityOccurrenceNotifierProvider.notifier,
                                  )
                                  .completeOccurrence(item.occurrence);

                              if (!context.mounted || success) return;

                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Could not mark this activity complete.',
                                  ),
                                ),
                              );
                            },
                          ),
                        );
                      }),
                    const SizedBox(height: AppSpacing.md),
                    Align(
                      alignment: Alignment.center,
                      child: TextButton(
                        onPressed: () => context.push('/routines'),
                        child: const Text('View your routines'),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showCreateActivitySheet(context),
        tooltip: 'Create activity',
        child: const Icon(Icons.add),
      ),
    );
  }
}
