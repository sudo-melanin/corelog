import 'package:corelog/features/activities/domain/entities/activity_schedule.dart';
import 'package:fpdart/fpdart.dart';
import 'package:corelog/core/core.dart' hide Activity, ActivityOccurrence;
import 'package:corelog/features/activities/domain/entities/activity.dart';
import 'package:corelog/features/activities/domain/entities/activity_occurrence.dart';
import 'package:corelog/features/activities/domain/repositories/activity_occurrence_repository.dart';
import 'package:corelog/features/activities/domain/repositories/activity_repository.dart';

class GenerateActivityOccurrences {
  const GenerateActivityOccurrences({
    required this._activityRepository,
    required this._occurrenceRepository,
  });

  final ActivityRepository _activityRepository;
  final ActivityOccurrenceRepository _occurrenceRepository;

  Future<Either<Failure, int>> call({DateTime? fromDate, int days = 7}) async {
    if (days <= 0) {
      return const Right(0);
    }

    final activitiesResult = await _activityRepository.getActivities();
    final activitiesFailure = activitiesResult.getLeft().toNullable();

    if (activitiesFailure != null) {
      return Left(activitiesFailure);
    }

    final activities = activitiesResult.getRight().toNullable() ?? <Activity>[];

    final startDate = fromDate ?? DateTime.now();
    final firstDay = DateTime(startDate.year, startDate.month, startDate.day);
    var createdCount = 0;

    for (final activity in activities) {
      if (!activity.isActive) {
        continue;
      }

      final historyResult = await _activityRepository.getScheduleHistory(
        activity.id,
      );
      final historyFailure = historyResult.getLeft().toNullable();

      if (historyFailure != null) {
        return Left(historyFailure);
      }

      final history = historyResult.getRight().toNullable() ?? [];

      for (var offset = 0; offset < days; offset++) {
        final date = firstDay.add(Duration(days: offset));

        // Find the schedule that was effective on this calendar date.
        ActivitySchedule? applicableSchedule;

        for (final entry in history) {
          final effectiveFrom = DateTime(
            entry.effectiveFrom.year,
            entry.effectiveFrom.month,
            entry.effectiveFrom.day,
          );

          final effectiveUntil = entry.effectiveUntil == null
              ? null
              : DateTime(
                  entry.effectiveUntil!.year,
                  entry.effectiveUntil!.month,
                  entry.effectiveUntil!.day,
                );

          if (!date.isBefore(effectiveFrom) &&
              (effectiveUntil == null || !date.isAfter(effectiveUntil))) {
            applicableSchedule = entry;
            break;
          }
        }

        // No recorded schedule means we must not infer one.
        final weekdayMask = applicableSchedule?.weekdayMask;

        if (weekdayMask == null || weekdayMask == 0) {
          continue;
        }

        final weekdayBit = 1 << (date.weekday - 1);

        if ((weekdayMask & weekdayBit) == 0) {
          continue;
        }

        final existingResult = await _occurrenceRepository
            .getOccurrenceByActivityAndDate(activity.id, date);

        final existingFailure = existingResult.getLeft().toNullable();

        if (existingFailure != null) {
          return Left(existingFailure);
        }

        final existingOccurrence = existingResult.getRight().toNullable();

        if (existingOccurrence != null) {
          continue;
        }

        final targetTime = activity.targetTime;
        final scheduledDate = DateTime(
          date.year,
          date.month,
          date.day,
          targetTime?.hour ?? 0,
          targetTime?.minute ?? 0,
          targetTime?.second ?? 0,
        );

        final occurrence = ActivityOccurrence(
          id: 0,
          activityId: activity.id,
          scheduledDate: scheduledDate,
          status: ActivityOccurrenceStatus.pending,
          createdAt: DateTime.now(),
        );

        final createResult = await _occurrenceRepository.createOccurrence(
          occurrence,
        );

        final createFailure = createResult.getLeft().toNullable();

        if (createFailure != null) {
          return Left(createFailure);
        }

        createdCount++;
      }
    }

    return Right(createdCount);
  }
}
