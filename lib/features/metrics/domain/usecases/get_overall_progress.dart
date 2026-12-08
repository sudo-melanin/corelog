import 'package:fpdart/fpdart.dart' hide Task;

import 'package:corelog/core/error/error.dart';
import 'package:corelog/features/activities/domain/entities/activity.dart';
import 'package:corelog/features/activities/domain/entities/activity_occurrence.dart';
import 'package:corelog/features/activities/domain/entities/activity_schedule.dart';
import 'package:corelog/features/activities/domain/repositories/activity_occurrence_repository.dart';
import 'package:corelog/features/activities/domain/repositories/activity_repository.dart';
import 'package:corelog/features/metrics/domain/entities/overall_progress.dart';
import 'package:corelog/features/metrics/domain/usecases/get_productivity_metrics.dart';
import 'package:corelog/features/tasks/domain/entities/task.dart';
import 'package:corelog/features/tasks/domain/entities/task_status.dart';
import 'package:corelog/features/tasks/domain/repositories/task_repository.dart';

class GetOverallProgress {
  const GetOverallProgress({
    required this.activityRepository,
    required this.occurrenceRepository,
    required this.taskRepository,
    required this.getProductivityMetrics,
  });

  final ActivityRepository activityRepository;
  final ActivityOccurrenceRepository occurrenceRepository;
  final TaskRepository taskRepository;
  final GetProductivityMetrics getProductivityMetrics;

  Future<Either<Failure, OverallProgress>> call({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final start = _dateOnly(startDate);
    final end = _dateOnly(endDate);

    if (!start.isBefore(end)) {
      return left(
        const UnexpectedFailure('The end date must be after the start date.'),
      );
    }

    final today = _dateOnly(DateTime.now());
    final effectiveEnd = end.isAfter(today.add(const Duration(days: 1)))
        ? today.add(const Duration(days: 1))
        : end;

    final activitiesResult = await activityRepository.getActivities();

    Failure? failure;

    final activities = activitiesResult.fold((error) {
      failure = error;
      return <Activity>[];
    }, (value) => value);

    if (failure != null) return left(failure!);

    final occurrencesResult = await occurrenceRepository.getUpcomingOccurrences(
      start,
      effectiveEnd,
    );

    final occurrences = occurrencesResult.fold((error) {
      failure = error;
      return <ActivityOccurrence>[];
    }, (value) => value);

    if (failure != null) return left(failure!);

    final tasksResult = await taskRepository.getTasks();

    final tasks = tasksResult.fold((error) {
      failure = error;
      return <Task>[];
    }, (value) => value);

    if (failure != null) return left(failure!);

    final productivityResult = await getProductivityMetrics(
      startDate: start,
      endDate: end,
    );

    final productivity = productivityResult.fold((error) {
      failure = error;
      return null;
    }, (value) => value);

    if (failure != null) return left(failure!);
    if (productivity == null) {
      return left(
        const UnexpectedFailure('The end date must be after the start date.'),
      );
    }

    var scheduled = 0;
    var completed = 0;
    var missed = 0;
    var skipped = 0;
    var pending = 0;
    var unknown = 0;

    final occurrenceMap = {
      for (final occurrence in occurrences)
        '${occurrence.activityId}_${_dateOnly(occurrence.scheduledDate)}':
            occurrence,
    };

    for (final activity in activities) {
      final scheduleResult = await activityRepository.getScheduleHistory(
        activity.id,
      );

      final schedules = scheduleResult.fold((error) {
        failure = error;
        return <ActivitySchedule>[];
      }, (value) => value);

      if (failure != null) return left(failure!);

      for (final schedule in schedules) {
        final scheduleStart = _dateOnly(schedule.effectiveFrom);
        final scheduleEnd = schedule.effectiveUntil == null
            ? effectiveEnd
            : _dateOnly(schedule.effectiveUntil!).add(const Duration(days: 1));

        var date = scheduleStart.isAfter(start) ? scheduleStart : start;
        final lastDate = scheduleEnd.isBefore(effectiveEnd)
            ? scheduleEnd
            : effectiveEnd;

        while (date.isBefore(lastDate)) {
          if (_isScheduled(schedule.weekdayMask, date)) {
            scheduled++;

            final occurrence = occurrenceMap['${activity.id}_$date'];

            if (occurrence == null) {
              unknown++;
            } else {
              switch (occurrence.status) {
                case ActivityOccurrenceStatus.completed:
                  completed++;

                case ActivityOccurrenceStatus.skipped:
                  skipped++;

                case ActivityOccurrenceStatus.pending:
                  if (date.isBefore(today)) {
                    missed++;
                  } else {
                    pending++;
                  }
              }
            }
          }

          date = date.add(const Duration(days: 1));
        }
      }
    }

    var pendingTasks = 0;
    var inProgressTasks = 0;
    var pausedTasks = 0;
    var overdueTasks = 0;

    for (final task in tasks) {
      final relevantDate = _dateOnly(task.dueDate ?? task.createdAt);

      if (relevantDate.isBefore(start) || !relevantDate.isBefore(end)) {
        continue;
      }

      switch (task.status) {
        case TaskStatus.pending:
          pendingTasks++;
        case TaskStatus.inProgress:
          inProgressTasks++;
        case TaskStatus.paused:
          pausedTasks++;
        case TaskStatus.completed:
        case TaskStatus.skipped:
          // Terminal outcomes are counted from task history.
          break;
      }

      if (task.status != TaskStatus.completed &&
          task.status != TaskStatus.skipped &&
          task.dueDate != null &&
          _dateOnly(task.dueDate!).isBefore(today)) {
        overdueTasks++;
      }
    }

    return right(
      OverallProgress(
        startDate: start,
        endDate: end,
        scheduledRoutineCount: scheduled,
        completedRoutineCount: completed,
        missedRoutineCount: missed,
        skippedRoutineCount: skipped,
        pendingRoutineCount: pending,
        unknownRoutineCount: unknown,
        pendingTaskCount: pendingTasks,
        inProgressTaskCount: inProgressTasks,
        pausedTaskCount: pausedTasks,
        overdueTaskCount: overdueTasks,
        productivityMetrics: productivity,
      ),
    );
  }

  bool _isScheduled(int? weekdayMask, DateTime date) {
    if (weekdayMask == null || weekdayMask == 0) return false;

    final dayBit = 1 << (date.weekday - 1);
    return (weekdayMask & dayBit) != 0;
  }

  DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);
}
