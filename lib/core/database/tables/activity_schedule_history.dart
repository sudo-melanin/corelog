import 'package:corelog/core/database/tables/activities.dart';
import 'package:drift/drift.dart';

class ActivityScheduleHistory extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get activityId =>
      integer().references(Activities, #id, onDelete: KeyAction.cascade)();

  IntColumn get weekdayMask => integer().nullable()();

  DateTimeColumn get effectiveFrom => dateTime()();

  DateTimeColumn get effectiveUntil => dateTime().nullable()();
}
