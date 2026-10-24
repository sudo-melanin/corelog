import 'package:drift/drift.dart';

import 'activities.dart';

class ActivityOccurrences extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get activityId => integer().references(Activities, #id)();

  DateTimeColumn get scheduledDate => dateTime()();

  DateTimeColumn get completedAt => dateTime().nullable()();

  TextColumn get status => text()();

  DateTimeColumn get createdAt => dateTime()();
}
