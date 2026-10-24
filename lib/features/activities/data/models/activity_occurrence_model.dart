import 'package:drift/drift.dart';
import 'package:corelog/core/database/app_database.dart' as db;
import 'package:corelog/features/activities/domain/entities/activity_occurrence.dart';

class ActivityOccurrenceModel extends ActivityOccurrence {
  const ActivityOccurrenceModel({
    required super.id,
    required super.activityId,
    required super.scheduledDate,
    required super.status,
    required super.createdAt,
    super.completedAt,
  });

  factory ActivityOccurrenceModel.fromData(db.ActivityOccurrence data) {
    return ActivityOccurrenceModel(
      id: data.id,
      activityId: data.activityId,
      scheduledDate: data.scheduledDate,
      status: ActivityOccurrenceStatus.values.byName(data.status),
      completedAt: data.completedAt,
      createdAt: data.createdAt,
    );
  }

  factory ActivityOccurrenceModel.fromEntity(ActivityOccurrence occurrence) {
    return ActivityOccurrenceModel(
      id: occurrence.id,
      activityId: occurrence.activityId,
      scheduledDate: occurrence.scheduledDate,
      status: occurrence.status,
      completedAt: occurrence.completedAt,
      createdAt: occurrence.createdAt,
    );
  }

  db.ActivityOccurrencesCompanion toCompanion() {
    return db.ActivityOccurrencesCompanion(
      id: Value(id),
      activityId: Value(activityId),
      scheduledDate: Value(scheduledDate),
      status: Value(status.name),
      completedAt: Value(completedAt),
      createdAt: Value(createdAt),
    );
  }

  db.ActivityOccurrencesCompanion toCreateCompanion() {
    return db.ActivityOccurrencesCompanion.insert(
      activityId: activityId,
      scheduledDate: scheduledDate,
      status: status.name,
      completedAt: Value(completedAt),
      createdAt: createdAt,
    );
  }
}
