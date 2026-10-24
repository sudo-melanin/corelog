import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:corelog/core/theme/theme.dart';
import 'package:corelog/features/activities/presentation/providers/providers.dart';
import 'package:corelog/features/activities/presentation/widgets/activity_list_card.dart';
import 'package:corelog/features/activities/presentation/widgets/create_activity_sheet.dart';

class AllActivitiesScreen extends ConsumerWidget {
  const AllActivitiesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activitiesAsync = ref.watch(activityNotifierProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Your Routines')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: activitiesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Could not load your routines.'),
                  TextButton(
                    onPressed: () =>
                        ref.read(activityNotifierProvider.notifier).refresh(),
                    child: const Text('Try again'),
                  ),
                ],
              ),
            ),
            data: (activities) {
              final sortedActivities = [...activities]
                ..sort((a, b) {
                  if (a.isActive != b.isActive) {
                    return a.isActive ? -1 : 1;
                  }
                  return a.name.toLowerCase().compareTo(b.name.toLowerCase());
                });

              if (sortedActivities.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.repeat, size: 40),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'No routines yet',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      const Text(
                        'Create a routine to start building your daily rhythm.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      FilledButton.icon(
                        onPressed: () => showCreateActivitySheet(context),
                        icon: const Icon(Icons.add),
                        label: const Text('Create routine'),
                      ),
                    ],
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: () =>
                    ref.read(activityNotifierProvider.notifier).refresh(),
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: sortedActivities.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final activity = sortedActivities[index];

                    return ActivityListCard(
                      activity: activity,
                      onTap: () => context.push('/routines/${activity.id}'),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showCreateActivitySheet(context),
        tooltip: 'Create routine',
        child: const Icon(Icons.add),
      ),
    );
  }
}
