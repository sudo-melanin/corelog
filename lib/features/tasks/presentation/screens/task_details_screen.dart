import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:corelog/core/theme/theme.dart';
import 'package:corelog/features/tasks/domain/entities/task.dart';
import 'package:corelog/features/tasks/domain/entities/task_execution_session.dart';
import 'package:corelog/features/tasks/domain/entities/task_status.dart';
import 'package:corelog/features/tasks/presentation/helpers/task_time_formatter.dart';
import 'package:corelog/features/tasks/presentation/helpers/task_timing.dart';
import 'package:corelog/features/tasks/presentation/providers/providers.dart';
import 'package:corelog/features/tasks/presentation/widgets/task_status_chip.dart';
import 'package:corelog/features/tasks/presentation/widgets/task_card_action_handlers.dart';

class TaskDetailsScreen extends ConsumerWidget {
  const TaskDetailsScreen({required this.task, super.key});

  final Task task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasksAsync = ref.watch(taskNotifierProvider);

    final currentTask =
        tasksAsync.valueOrNull
            ?.where((item) => item.id == task.id)
            .firstOrNull ??
        task;
    final sessionsAsync = ref.watch(
      taskExecutionSessionsProvider(currentTask.id),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Task Details')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            _buildHeader(context, currentTask),
            const SizedBox(height: AppSpacing.lg),
            const SizedBox(height: AppSpacing.md),
            _buildActions(context, ref, currentTask),
            const SizedBox(height: AppSpacing.lg),
            _buildSchedule(context),
            const SizedBox(height: AppSpacing.lg),
            sessionsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) =>
                  const Text('Execution details could not be loaded.'),
              data: (sessions) => _buildExecution(context, sessions),
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildOutcome(context, currentTask),
            if (currentTask.description != null &&
                currentTask.description!.trim().isNotEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              _buildDescription(context, currentTask),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, Task currentTask) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          currentTask.title,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: AppSpacing.sm),
        TaskStatusChip(status: currentTask.status),
      ],
    );
  }

  Widget _buildActions(BuildContext context, WidgetRef ref, Task currentTask) {
    final isScheduled =
        currentTask.plannedStart != null && currentTask.plannedEnd != null;

    Widget actionButton({
      required String label,
      required VoidCallback onPressed,
      IconData? icon,
    }) {
      return FilledButton.icon(
        onPressed: onPressed,
        icon: Icon(icon ?? Icons.check),
        label: Text(label),
      );
    }

    Widget secondaryActions(List<PopupMenuEntry<String>> items) {
      return PopupMenuButton<String>(
        tooltip: 'More task actions',
        onSelected: (value) {
          if (value == 'skip') {
            TaskCardActionHandlers.skip(
              context: context,
              ref: ref,
              task: currentTask,
            );
          }
        },
        itemBuilder: (_) => items,
        child: const Padding(
          padding: EdgeInsets.all(AppSpacing.sm),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.more_horiz),
              SizedBox(width: AppSpacing.xs),
              Text('More'),
            ],
          ),
        ),
      );
    }

    switch (currentTask.status) {
      case TaskStatus.pending:
        if (isScheduled) {
          return Row(
            children: [
              Expanded(
                child: actionButton(
                  label: 'Start task',
                  icon: Icons.play_arrow,
                  onPressed: () => TaskCardActionHandlers.start(
                    context: context,
                    ref: ref,
                    task: currentTask,
                  ),
                ),
              ),
              secondaryActions([
                const PopupMenuItem(value: 'skip', child: Text('Skip task')),
              ]),
            ],
          );
        }

        return Row(
          children: [
            Expanded(
              child: actionButton(
                label: 'Complete task',
                onPressed: () => TaskCardActionHandlers.complete(
                  context: context,
                  ref: ref,
                  task: currentTask,
                ),
              ),
            ),
            secondaryActions([
              const PopupMenuItem(value: 'skip', child: Text('Skip task')),
            ]),
          ],
        );

      case TaskStatus.inProgress:
        return Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => TaskCardActionHandlers.pause(
                  context: context,
                  ref: ref,
                  task: currentTask,
                ),
                icon: const Icon(Icons.pause),
                label: const Text('Pause'),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: actionButton(
                label: 'Complete',
                onPressed: () => TaskCardActionHandlers.complete(
                  context: context,
                  ref: ref,
                  task: currentTask,
                ),
              ),
            ),
          ],
        );

      case TaskStatus.paused:
        return Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => TaskCardActionHandlers.resume(
                  context: context,
                  ref: ref,
                  task: currentTask,
                ),
                icon: const Icon(Icons.play_arrow),
                label: const Text('Resume'),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: actionButton(
                label: 'Complete',
                onPressed: () => TaskCardActionHandlers.complete(
                  context: context,
                  ref: ref,
                  task: currentTask,
                ),
              ),
            ),
          ],
        );

      case TaskStatus.completed:
      case TaskStatus.skipped:
        return const SizedBox.shrink();
    }
  }

  Widget _buildSchedule(BuildContext context) {
    final plannedStart = task.plannedStart;
    final plannedEnd = task.plannedEnd;

    if (plannedStart == null || plannedEnd == null) {
      return Text('Unscheduled', style: Theme.of(context).textTheme.bodyMedium);
    }

    final plannedDuration = plannedEnd.difference(plannedStart);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Schedule', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        Text(
          '${TaskTimeFormatter.time(plannedStart)} - '
          '${TaskTimeFormatter.time(plannedEnd)}',
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          '${TaskTimeFormatter.duration(plannedDuration)} planned',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _buildExecution(
    BuildContext context,
    List<TaskExecutionSession> sessions,
  ) {
    final actualStart = TaskTiming.actualStart(sessions);

    var actualDuration = Duration.zero;

    for (final session in sessions) {
      if (session.endedAt != null) {
        actualDuration += session.endedAt!.difference(session.startedAt);
      }
    }

    final plannedStart = task.plannedStart;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Execution', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        if (actualStart != null) ...[
          Text('Started ${TaskTimeFormatter.time(actualStart)}'),
          if (plannedStart != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              TaskTimeFormatter.startDeviation(plannedStart, actualStart),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: AppSpacing.xs),
        ],
        Text('${TaskTimeFormatter.duration(actualDuration)} active'),
        if (sessions.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Text('Sessions', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: AppSpacing.sm),
          ...sessions.map((session) => _buildSession(context, session)),
        ],
      ],
    );
  }

  Widget _buildSession(BuildContext context, TaskExecutionSession session) {
    final endedAt = session.endedAt;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(
        endedAt == null
            ? '${TaskTimeFormatter.time(session.startedAt)} - Active'
            : '${TaskTimeFormatter.time(session.startedAt)} - '
                  '${TaskTimeFormatter.time(endedAt)}',
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
  }

  Widget _buildOutcome(BuildContext context, Task currentTask) {
    if (currentTask.status == TaskStatus.completed) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Outcome', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          if (currentTask.completedAt != null)
            Text(
              'Completed ${TaskTimeFormatter.time(currentTask.completedAt!)}',
            ),
        ],
      );
    }

    if (currentTask.status == TaskStatus.skipped) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Outcome', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          if (currentTask.skippedAt != null)
            Text('Skipped ${TaskTimeFormatter.time(currentTask.skippedAt!)}'),
          if (currentTask.skipReason != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text('Reason: ${currentTask.skipReason}'),
          ],
          if (currentTask.skipNote != null &&
              currentTask.skipNote!.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(currentTask.skipNote!),
          ],
        ],
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildDescription(BuildContext context, Task currentTask) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Description', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        Text(currentTask.description!),
      ],
    );
  }
}
