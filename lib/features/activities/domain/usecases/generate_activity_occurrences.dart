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
      final weekdayMask = activity.weekdayMask;

      if (!activity.isActive || weekdayMask == null || weekdayMask == 0) {
        continue;
      }

      for (var offset = 0; offset < days; offset++) {
        final date = firstDay.add(Duration(days: offset));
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
