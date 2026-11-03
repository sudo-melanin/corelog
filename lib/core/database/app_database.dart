import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables/activities.dart';
import 'tables/activity_history.dart';
import 'tables/activity_occurrences.dart';
import 'tables/habit_occurrences.dart';
import 'tables/habits.dart';
import 'tables/projects.dart';
import 'tables/task_execution_sessions.dart';
import 'tables/tasks.dart';
import 'tables/activity_schedule_history.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Projects,
    Tasks,
    Habits,
    HabitOccurrences,
    Activities,
    ActivityOccurrences,
    TaskExecutionSessions,
    ActivityHistory,
    ActivityScheduleHistory,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 16;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
    },
    onUpgrade: (Migrator m, int from, int to) async {
      if (from < 2) {
        await m.addColumn(projects, projects.status);
      }

      if (from < 3) {
        await m.addColumn(habits, habits.targetDurationMinutes);
      }

      if (from < 6) {
        await m.createTable(activities);
      }

      if (from < 7) {
        await m.addColumn(tasks, tasks.activityId);
      }

      if (from < 8) {
        await m.deleteTable('time_blocks');
      }

      if (from < 9) {
        await m.renameColumn(habits, 'project_id', habits.activityId);
      }

      if (from < 10) {
        await m.addColumn(tasks, tasks.plannedStart);
        await m.addColumn(tasks, tasks.plannedEnd);
      }

      if (from < 11) {
        await m.createTable(taskExecutionSessions);
      }

      if (from < 12) {
        await m.addColumn(tasks, tasks.skippedAt);
        await m.addColumn(tasks, tasks.skipReason);
        await m.addColumn(tasks, tasks.skipNote);
      }

      if (from < 13) {
        await m.createTable(activityHistory);
      }

      if (from < 14) {
        await customStatement('''
              CREATE TABLE activity_history_new (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                task_id INTEGER NOT NULL,
                activity_id INTEGER,
                task_title TEXT NOT NULL,
                planned_start INTEGER,
                planned_end INTEGER,
                outcome TEXT NOT NULL,
                occurred_at INTEGER NOT NULL,
                actual_duration_minutes INTEGER NOT NULL,
                skip_reason TEXT,
                skip_note TEXT
              )
            ''');

        await customStatement('''
              INSERT INTO activity_history_new (
                id,
                task_id,
                activity_id,
                task_title,
                planned_start,
                planned_end,
                outcome,
                occurred_at,
                actual_duration_minutes,
                skip_reason,
                skip_note
              )
              SELECT
                id,
                task_id,
                activity_id,
                task_title,
                planned_start,
                planned_end,
                'completed',
                completed_at,
                actual_duration_minutes,
                NULL,
                NULL
              FROM activity_history
            ''');

        await customStatement('DROP TABLE activity_history');

        await customStatement(
          'ALTER TABLE activity_history_new '
          'RENAME TO activity_history',
        );
      }

      if (from < 15) {
        // Add the nullable schedule fields to existing Activities.
        await m.addColumn(activities, activities.weekdayMask);
        await m.addColumn(activities, activities.targetTime);
        await m.addColumn(activities, activities.targetDurationMinutes);

        // Create the new occurrence table before adding its task link.
        await m.createTable(activityOccurrences);

        await m.addColumn(tasks, tasks.occurrenceId);

        // Enforce at most one task per occurrence.
        await customStatement('''
              CREATE UNIQUE INDEX tasks_occurrence_id_unique
              ON tasks (occurrence_id)
              WHERE occurrence_id IS NOT NULL
            ''');

        // Temporary mapping allows old occurrence records to retain
        // their IDs while each Habit becomes a separate Activity.
        await customStatement('''
              CREATE TEMP TABLE habit_activity_migration (
                habit_id INTEGER PRIMARY KEY,
                activity_id INTEGER NOT NULL
              )
            ''');

        final oldHabits = await customSelect(
          'SELECT id FROM habits ORDER BY id',
        ).get();

        for (final row in oldHabits) {
          final habitId = row.read<int>('id');

          await customStatement(
            '''
                INSERT INTO activities (
                  name,
                  description,
                  is_active,
                  created_at,
                  updated_at,
                  weekday_mask,
                  target_time,
                  target_duration_minutes
                )
                SELECT
                  name,
                  description,
                  is_active,
                  created_at,
                  updated_at,
                  weekday_mask,
                  target_time,
                  target_duration_minutes
                FROM habits
                WHERE id = ?
                ''',
            [Variable.withInt(habitId)],
          );

          final inserted = await customSelect(
            'SELECT last_insert_rowid() AS id',
          ).getSingle();

          final newActivityId = inserted.read<int>('id');

          await customStatement(
            '''
                INSERT INTO habit_activity_migration (
                  habit_id,
                  activity_id
                ) VALUES (?, ?)
                ''',
            [Variable.withInt(habitId), Variable.withInt(newActivityId)],
          );
        }

        // Copy occurrence IDs, dates, statuses and timestamps.
        await customStatement('''
              INSERT INTO activity_occurrences (
                id,
                activity_id,
                scheduled_date,
                completed_at,
                status,
                created_at
              )
              SELECT
                old_occurrences.id,
                mapping.activity_id,
                old_occurrences.scheduled_date,
                old_occurrences.completed_at,
                old_occurrences.status,
                old_occurrences.created_at
              FROM habit_occurrences AS old_occurrences
              INNER JOIN habit_activity_migration AS mapping
                ON mapping.habit_id = old_occurrences.habit_id
            ''');

        await customStatement('DROP TABLE habit_activity_migration');
      }
      if (from < 16) {
        await m.createTable(activityScheduleHistory);

        final now = DateTime.now();
        final effectiveFrom = DateTime(now.year, now.month, now.day);

        await customStatement(
          '''
    INSERT INTO activity_schedule_history (
      activity_id,
      weekday_mask,
      effective_from,
      effective_until
    )
    SELECT
      id,
      weekday_mask,
      ?,
      NULL
    FROM activities
    ''',
          [Variable.withDateTime(effectiveFrom)],
        );
      }
    },
  );
}

QueryExecutor _openConnection() {
  return driftDatabase(name: 'corelog');
}
