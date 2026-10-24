import 'package:drift/drift.dart';
import 'package:fpdart/fpdart.dart';
import 'package:corelog/core/core.dart' hide ActivityOccurrence;
import 'package:corelog/core/database/app_database.dart' as db;
import 'package:corelog/features/activities/data/models/activity_occurrence_model.dart';
import 'package:corelog/features/activities/domain/entities/activity_occurrence.dart';
import 'package:corelog/features/activities/domain/repositories/activity_occurrence_repository.dart';

class ActivityOccurrenceRepositoryImpl implements ActivityOccurrenceRepository {
  ActivityOccurrenceRepositoryImpl(this._database);

  final db.AppDatabase _database;

  @override
  Future<Either<Failure, ActivityOccurrence>> createOccurrence(
    ActivityOccurrence occurrence,
  ) async {
    try {
      final row = await _database
          .into(_database.activityOccurrences)
          .insertReturning(
            ActivityOccurrenceModel.fromEntity(occurrence).toCreateCompanion(),
          );

      return Right(ActivityOccurrenceModel.fromData(row));
    } catch (error) {
      return Left(UnexpectedFailure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, ActivityOccurrence>> updateOccurrence(
    ActivityOccurrence occurrence,
  ) async {
    try {
      final updatedRows =
          await (_database.update(
            _database.activityOccurrences,
          )..where((row) => row.id.equals(occurrence.id))).write(
            ActivityOccurrenceModel.fromEntity(occurrence).toCompanion(),
          );

      if (updatedRows == 0) {
        return Left(
          UnexpectedFailure(
            'Activity occurrence ${occurrence.id} was not found.',
          ),
        );
      }

      return Right(occurrence);
    } catch (error) {
      return Left(UnexpectedFailure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteOccurrence(int id) async {
    try {
      await (_database.delete(
        _database.activityOccurrences,
      )..where((row) => row.id.equals(id))).go();

      return const Right(null);
    } catch (error) {
      return Left(UnexpectedFailure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, ActivityOccurrence?>> getOccurrenceById(int id) async {
    try {
      final row = await (_database.select(
        _database.activityOccurrences,
      )..where((item) => item.id.equals(id))).getSingleOrNull();

      return Right(row == null ? null : ActivityOccurrenceModel.fromData(row));
    } catch (error) {
      return Left(UnexpectedFailure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, ActivityOccurrence?>> getOccurrenceByActivityAndDate(
    int activityId,
    DateTime date,
  ) async {
    try {
      final start = DateTime(date.year, date.month, date.day);
      final end = start.add(const Duration(days: 1));

      final row =
          await (_database.select(_database.activityOccurrences)..where(
                (item) =>
                    item.activityId.equals(activityId) &
                    item.scheduledDate.isBiggerOrEqualValue(start) &
                    item.scheduledDate.isSmallerThanValue(end),
              ))
              .getSingleOrNull();

      return Right(row == null ? null : ActivityOccurrenceModel.fromData(row));
    } catch (error) {
      return Left(UnexpectedFailure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, List<ActivityOccurrence>>> getOccurrencesByActivity(
    int activityId,
  ) async {
    try {
      final rows =
          await (_database.select(_database.activityOccurrences)
                ..where((item) => item.activityId.equals(activityId))
                ..orderBy([(item) => OrderingTerm.asc(item.scheduledDate)]))
              .get();

      return Right(rows.map(ActivityOccurrenceModel.fromData).toList());
    } catch (error) {
      return Left(UnexpectedFailure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, List<ActivityOccurrence>>> getUpcomingOccurrences(
    DateTime startDate,
    DateTime endDate,
  ) async {
    try {
      final rows =
          await (_database.select(_database.activityOccurrences)
                ..where(
                  (item) =>
                      item.scheduledDate.isBiggerOrEqualValue(startDate) &
                      item.scheduledDate.isSmallerThanValue(endDate),
                )
                ..orderBy([(item) => OrderingTerm.asc(item.scheduledDate)]))
              .get();

      return Right(rows.map(ActivityOccurrenceModel.fromData).toList());
    } catch (error) {
      return Left(UnexpectedFailure(error.toString()));
    }
  }
}
