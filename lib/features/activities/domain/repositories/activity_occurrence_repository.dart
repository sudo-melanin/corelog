import 'package:fpdart/fpdart.dart';
import 'package:corelog/core/core.dart' hide ActivityOccurrence;
import 'package:corelog/features/activities/domain/entities/activity_occurrence.dart';

abstract class ActivityOccurrenceRepository {
  Future<Either<Failure, ActivityOccurrence>> createOccurrence(
    ActivityOccurrence occurrence,
  );

  Future<Either<Failure, ActivityOccurrence>> updateOccurrence(
    ActivityOccurrence occurrence,
  );

  Future<Either<Failure, void>> deleteOccurrence(int id);

  Future<Either<Failure, ActivityOccurrence?>> getOccurrenceById(int id);

  Future<Either<Failure, ActivityOccurrence?>> getOccurrenceByActivityAndDate(
    int activityId,
    DateTime date,
  );

  Future<Either<Failure, List<ActivityOccurrence>>> getOccurrencesByActivity(
    int activityId,
  );

  Future<Either<Failure, List<ActivityOccurrence>>> getUpcomingOccurrences(
    DateTime startDate,
    DateTime endDate,
  );
}
