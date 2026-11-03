import 'package:fpdart/fpdart.dart';

import 'package:corelog/core/core.dart' hide Activity, ActivityOccurrence;
import 'package:corelog/features/activities/domain/entities/activity.dart';
import 'package:corelog/features/activities/domain/entities/activity_occurrence.dart';
import 'package:corelog/features/activities/domain/entities/activity_schedule.dart';
import 'package:corelog/features/activities/domain/entities/activity_streak.dart';
import 'package:corelog/features/activities/domain/repositories/activity_occurrence_repository.dart';
import 'package:corelog/features/activities/domain/repositories/activity_repository.dart';

class GetActivityStreak {
  const GetActivityStreak({
    required this._activityRepository,
    required this._occurrenceRepository,
  });

  final ActivityRepository _activityRepository;
  final ActivityOccurrenceRepository _occurrenceRepository;

  Future<Either<Failure, ActivityStreak>> call({
    required int activityId,
    DateTime? asOf,
  }) async {
    final now = asOf ?? DateTime.now();
    final today = _dateOnly(now);

    final activityResult = await _activityRepository.getActivityById(
      activityId,
    );

    final activityFailure = activityResult.getLeft().toNullable();
    if (activityFailure != null) {
      return Left(activityFailure);
    }

    final Activity? activity = activityResult.getRight().toNullable();

    if (activity == null) {
      return const Right(ActivityStreak(currentStreak: 0, longestStreak: 0));
    }

    final scheduleResult = await _activityRepository.getScheduleHistory(
      activityId,
    );

    final scheduleFailure = scheduleResult.getLeft().toNullable();
    if (scheduleFailure != null) {
      return Left(scheduleFailure);
    }

    final occurrenceResult = await _occurrenceRepository
        .getOccurrencesByActivity(activityId);

    final occurrenceFailure = occurrenceResult.getLeft().toNullable();
    if (occurrenceFailure != null) {
      return Left(occurrenceFailure);
    }

    final schedules = scheduleResult.getRight().toNullable() ?? [];
    final occurrences = occurrenceResult.getRight().toNullable() ?? [];

    if (schedules.isEmpty) {
      return const Right(ActivityStreak(currentStreak: 0, longestStreak: 0));
    }

    final occurrencesByDate = <DateTime, ActivityOccurrence>{
      for (final occurrence in occurrences)
        _dateOnly(occurrence.scheduledDate): occurrence,
    };

    final firstKnownDate = schedules
        .map((schedule) => _dateOnly(schedule.effectiveFrom))
        .reduce((a, b) => a.isBefore(b) ? a : b);

    final longestStreak = _calculateLongestStreak(
      schedules: schedules,
      occurrencesByDate: occurrencesByDate,
      firstKnownDate: firstKnownDate,
      today: today,
    );

    final currentStreak = activity.isActive
        ? _calculateCurrentStreak(
            schedules: schedules,
            occurrencesByDate: occurrencesByDate,
            firstKnownDate: firstKnownDate,
            today: today,
          )
        : 0;

    return Right(
      ActivityStreak(
        currentStreak: currentStreak,
        longestStreak: longestStreak,
      ),
    );
  }

  int _calculateCurrentStreak({
    required List<ActivitySchedule> schedules,
    required Map<DateTime, ActivityOccurrence> occurrencesByDate,
    required DateTime firstKnownDate,
    required DateTime today,
  }) {
    var streak = 0;

    for (
      var date = today;
      !date.isBefore(firstKnownDate);
      date = date.subtract(const Duration(days: 1))
    ) {
      final schedule = _scheduleForDate(schedules, date);

      // We cannot reliably calculate beyond an unknown schedule period.
      if (schedule == null) {
        break;
      }

      if (!_isScheduled(schedule, date)) {
        continue;
      }

      final occurrence = occurrencesByDate[date];

      // Today is still in progress. Preserve the previous streak
      // provisionally when today's occurrence is pending or missing.
      if (_isToday(date, today)) {
        if (occurrence == null ||
            occurrence.status == ActivityOccurrenceStatus.pending) {
          continue;
        }
      }

      if (occurrence?.status == ActivityOccurrenceStatus.completed) {
        streak++;
        continue;
      }

      // A past pending occurrence, skipped occurrence, or unknown
      // historical occurrence ends the current streak.
      break;
    }

    return streak;
  }

  int _calculateLongestStreak({
    required List<ActivitySchedule> schedules,
    required Map<DateTime, ActivityOccurrence> occurrencesByDate,
    required DateTime firstKnownDate,
    required DateTime today,
  }) {
    var longestStreak = 0;
    var completedRun = 0;

    for (
      var date = firstKnownDate;
      !date.isAfter(today);
      date = date.add(const Duration(days: 1))
    ) {
      final schedule = _scheduleForDate(schedules, date);

      // An unknown schedule period separates confirmed streaks.
      if (schedule == null) {
        completedRun = 0;
        continue;
      }

      if (!_isScheduled(schedule, date)) {
        continue;
      }

      final occurrence = occurrencesByDate[date];

      // Today's pending or missing occurrence is not a failure yet.
      // It also does not add to the completed run.
      if (_isToday(date, today) &&
          (occurrence == null ||
              occurrence.status == ActivityOccurrenceStatus.pending)) {
        continue;
      }

      if (occurrence?.status == ActivityOccurrenceStatus.completed) {
        completedRun++;

        if (completedRun > longestStreak) {
          longestStreak = completedRun;
        }
      } else {
        // Past pending, skipped, and unknown occurrences end the run.
        completedRun = 0;
      }
    }

    return longestStreak;
  }

  ActivitySchedule? _scheduleForDate(
    List<ActivitySchedule> schedules,
    DateTime date,
  ) {
    for (final schedule in schedules) {
      final start = _dateOnly(schedule.effectiveFrom);
      final end = schedule.effectiveUntil == null
          ? null
          : _dateOnly(schedule.effectiveUntil!);

      if (!date.isBefore(start) && (end == null || !date.isAfter(end))) {
        return schedule;
      }
    }

    return null;
  }

  bool _isScheduled(ActivitySchedule schedule, DateTime date) {
    final mask = schedule.weekdayMask;

    if (mask == null || mask == 0) {
      return false;
    }

    final weekdayBit = 1 << (date.weekday - 1);

    return (mask & weekdayBit) != 0;
  }

  bool _isToday(DateTime date, DateTime today) {
    return date.year == today.year &&
        date.month == today.month &&
        date.day == today.day;
  }

  DateTime _dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }
}
