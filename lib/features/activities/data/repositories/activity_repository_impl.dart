import 'package:drift/drift.dart';
import 'package:fpdart/fpdart.dart';

import 'package:corelog/core/database/database.dart' as db;
import 'package:corelog/core/database/app_database.dart'
    show ActivityScheduleHistoryCompanion;
import 'package:corelog/core/error/error.dart';
import 'package:corelog/features/activities/data/models/activity_model.dart';
import 'package:corelog/features/activities/domain/entities/activity.dart';
import 'package:corelog/features/activities/domain/repositories/activity_repository.dart';
import 'package:corelog/features/activities/domain/entities/activity_schedule.dart';

class ActivityRepositoryImpl implements ActivityRepository {
  ActivityRepositoryImpl(this._database);

  final db.AppDatabase _database;

  @override
  Future<Either<Failure, Activity>> createActivity(Activity activity) async {
    try {
      final model = ActivityModel.fromEntity(activity);

      final created = await _database.transaction(() async {
        final id = await _database
            .into(_database.activities)
            .insert(model.toCreateCompanion());

        final saved = await (_database.select(
          _database.activities,
        )..where((table) => table.id.equals(id))).getSingle();

        await _database
            .into(_database.activityScheduleHistory)
            .insert(
              ActivityScheduleHistoryCompanion.insert(
                activityId: id,
                weekdayMask: Value(saved.weekdayMask),
                effectiveFrom: _startOfDay(saved.createdAt),
              ),
            );

        return ActivityModel.fromData(saved);
      });

      return Right(created);
    } on DriftWrappedException catch (error) {
      return Left(DatabaseFailure(error.toString()));
    } catch (error) {
      return Left(UnexpectedFailure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, Activity?>> getActivityById(int id) async {
    try {
      final activity = await (_database.select(
        _database.activities,
      )..where((table) => table.id.equals(id))).getSingleOrNull();

      if (activity == null) {
        return const Right(null);
      }

      return Right(ActivityModel.fromData(activity));
    } on DriftWrappedException catch (error) {
      return Left(DatabaseFailure(error.toString()));
    } catch (error) {
      return Left(UnexpectedFailure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, List<Activity>>> getActivities() async {
    try {
      final activities = await _database.select(_database.activities).get();

      return Right(activities.map(ActivityModel.fromData).toList());
    } on DriftWrappedException catch (error) {
      return Left(DatabaseFailure(error.toString()));
    } catch (error) {
      return Left(UnexpectedFailure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, Activity>> updateActivity(Activity activity) async {
    try {
      final model = ActivityModel.fromEntity(activity);

      final updatedActivity = await _database.transaction(() async {
        final existing = await (_database.select(
          _database.activities,
        )..where((table) => table.id.equals(activity.id))).getSingleOrNull();

        if (existing == null) {
          throw StateError('Activity could not be updated.');
        }

        final previousMask = existing.weekdayMask;
        final nextMask = activity.weekdayMask;
        final scheduleChanged = previousMask != nextMask;

        if (scheduleChanged) {
          final effectiveFrom = _startOfDay(
            activity.updatedAt,
          ).add(const Duration(days: 1));

          final currentHistory =
              await (_database.select(_database.activityScheduleHistory)..where(
                    (table) =>
                        table.activityId.equals(activity.id) &
                        table.effectiveUntil.isNull(),
                  ))
                  .getSingleOrNull();

          if (currentHistory != null &&
              !_startOfDay(
                currentHistory.effectiveFrom,
              ).isBefore(effectiveFrom)) {
            // A schedule change is already pending for this date.
            // Update it rather than creating an invalid history period.
            await (_database.update(
              _database.activityScheduleHistory,
            )..where((table) => table.id.equals(currentHistory.id))).write(
              ActivityScheduleHistoryCompanion(weekdayMask: Value(nextMask)),
            );
          } else {
            if (currentHistory != null) {
              await (_database.update(
                _database.activityScheduleHistory,
              )..where((table) => table.id.equals(currentHistory.id))).write(
                ActivityScheduleHistoryCompanion(
                  effectiveUntil: Value(
                    effectiveFrom.subtract(const Duration(days: 1)),
                  ),
                ),
              );
            }

            await _database
                .into(_database.activityScheduleHistory)
                .insert(
                  ActivityScheduleHistoryCompanion.insert(
                    activityId: activity.id,
                    weekdayMask: Value(nextMask),
                    effectiveFrom: effectiveFrom,
                  ),
                );
          }
        }

        final updated = await _database
            .update(_database.activities)
            .replace(model.toCompanion());

        if (!updated) {
          throw StateError('Activity could not be updated.');
        }

        return activity;
      });

      return Right(updatedActivity);
    } on DriftWrappedException catch (error) {
      return Left(DatabaseFailure(error.toString()));
    } catch (error) {
      return Left(UnexpectedFailure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, List<ActivitySchedule>>> getScheduleHistory(
    int activityId,
  ) async {
    try {
      final history =
          await (_database.select(_database.activityScheduleHistory)
                ..where((table) => table.activityId.equals(activityId))
                ..orderBy([(table) => OrderingTerm.asc(table.effectiveFrom)]))
              .get();

      return Right(
        history
            .map(
              (row) => ActivitySchedule(
                activityId: row.activityId,
                weekdayMask: row.weekdayMask,
                effectiveFrom: row.effectiveFrom,
                effectiveUntil: row.effectiveUntil,
              ),
            )
            .toList(),
      );
    } on DriftWrappedException catch (error) {
      return Left(DatabaseFailure(error.toString()));
    } catch (error) {
      return Left(UnexpectedFailure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteActivity(int id) async {
    try {
      final deleted = await (_database.delete(
        _database.activities,
      )..where((table) => table.id.equals(id))).go();

      if (deleted == 0) {
        return const Left(DatabaseFailure('Activity could not be deleted.'));
      }

      return const Right(unit);
    } on DriftWrappedException catch (error) {
      return Left(DatabaseFailure(error.toString()));
    } catch (error) {
      return Left(UnexpectedFailure(error.toString()));
    }
  }

  DateTime _startOfDay(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }
}
