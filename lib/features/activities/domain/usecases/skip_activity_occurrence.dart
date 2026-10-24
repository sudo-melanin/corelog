import 'package:fpdart/fpdart.dart';

import 'package:corelog/core/core.dart' hide ActivityOccurrence;
import 'package:corelog/features/activities/domain/entities/activity_occurrence.dart';
import 'package:corelog/features/activities/domain/repositories/activity_occurrence_repository.dart';

class SkipActivityOccurrence {
  const SkipActivityOccurrence(this._repository);

  final ActivityOccurrenceRepository _repository;

  Future<Either<Failure, ActivityOccurrence>> call(
    ActivityOccurrence occurrence,
  ) {
    if (occurrence.status != ActivityOccurrenceStatus.pending) {
      return Future.value(
        const Left(
          UnexpectedFailure('Only pending occurrences can be skipped.'),
        ),
      );
    }

    return _repository.updateOccurrence(
      ActivityOccurrence(
        id: occurrence.id,
        activityId: occurrence.activityId,
        scheduledDate: occurrence.scheduledDate,
        status: ActivityOccurrenceStatus.skipped,
        createdAt: occurrence.createdAt,
      ),
    );
  }
}
