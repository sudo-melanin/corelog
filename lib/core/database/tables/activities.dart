import 'package:drift/drift.dart';

class Activities extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get name => text()();

  TextColumn get description => text().nullable()();

  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  IntColumn get weekdayMask => integer().nullable()();

  DateTimeColumn get targetTime => dateTime().nullable()();

  IntColumn get targetDurationMinutes => integer().nullable()();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();
}
