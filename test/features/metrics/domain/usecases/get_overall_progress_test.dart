
import 'package:corelog/core/error/failures.dart';
import 'package:corelog/features/activities/domain/entities/activity.dart';
import 'package:corelog/features/activities/domain/entities/activity_occurrence.dart';
import 'package:corelog/features/activities/domain/entities/activity_schedule.dart';
import 'package:corelog/features/activities/domain/repositories/activity_occurrence_repository.dart';
import 'package:corelog/features/activities/domain/repositories/activity_repository.dart';
import 'package:corelog/features/metrics/domain/entities/overall_progress.dart';
import 'package:corelog/features/metrics/domain/entities/productivity_metrics.dart';
import 'package:corelog/features/metrics/domain/usecases/get_overall_progress.dart';
import 'package:corelog/features/metrics/domain/usecases/get_productivity_metrics.dart';
import 'package:corelog/features/tasks/domain/entities/task.dart';
import 'package:corelog/features/tasks/domain/entities/task_status.dart';
import 'package:corelog/features/tasks/domain/repositories/task_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart' hide Task;
import 'package:mocktail/mocktail.dart';

class MockActivityRepository extends Mock implements ActivityRepository {}

class MockActivityOccurrenceRepository extends Mock
    implements ActivityOccurrenceRepository {}

class MockTaskRepository extends Mock implements TaskRepository {}

class MockGetProductivityMetrics extends Mock
    implements GetProductivityMetrics {}

void main() {
  late MockActivityRepository activityRepository;
  late MockActivityOccurrenceRepository occurrenceRepository;
  late MockTaskRepository taskRepository;
  late MockGetProductivityMetrics productivityMetrics;
  late GetOverallProgress getOverallProgress;

  late DateTime today;
  late DateTime startDate;
  late DateTime endDate;

  const activityId = 10;

  final activity = Activity(
    id: activityId,
    name: 'Morning routine',
    isActive: true,
    createdAt: DateTime(2026, 10, 1),
    updatedAt: DateTime(2026, 10, 1),
  );

  ProductivityMetrics emptyMetrics() {
    return ProductivityMetrics(
      startDate: startDate,
      endDate: endDate,
      completedTaskCount: 0,
      skippedTaskCount: 0,
      plannedDuration: Duration.zero,
      actualDuration: Duration.zero,
      activityBreakdown: const {},
      skipReasonBreakdown: const {},
    );
  }

  ActivityOccurrence occurrence(
    DateTime date,
    ActivityOccurrenceStatus status, {
    int id = 1,
  }) {
    return ActivityOccurrence(
      id: id,
      activityId: activityId,
      scheduledDate: date,
      status: status,
      createdAt: date,
      completedAt: status == ActivityOccurrenceStatus.completed
          ? date.add(const Duration(hours: 10))
          : null,
    );
  }

  Task task({
    required int id,
    required TaskStatus status,
    DateTime? dueDate,
    DateTime? createdAt,
  }) {
    final created = createdAt ?? startDate;

    return Task(
      id: id,
      title: 'Task $id',
      status: status,
      createdAt: created,
      updatedAt: created,
      dueDate: dueDate,
    );
  }

  setUp(() {
    today = DateTime.now();
    today = DateTime(today.year, today.month, today.day);

    startDate = today.subtract(const Duration(days: 4));
    endDate = today.add(const Duration(days: 1));

    activityRepository = MockActivityRepository();
    occurrenceRepository = MockActivityOccurrenceRepository();
    taskRepository = MockTaskRepository();
    productivityMetrics = MockGetProductivityMetrics();

    getOverallProgress = GetOverallProgress(
      activityRepository: activityRepository,
      occurrenceRepository: occurrenceRepository,
      taskRepository: taskRepository,
      getProductivityMetrics: productivityMetrics,
    );

    when(
      () => activityRepository.getActivities(),
    ).thenAnswer((_) async => Right([activity]));

    when(
      () => activityRepository.getScheduleHistory(activityId),
    ).thenAnswer(
      (_) async => Right([
        ActivitySchedule(
          activityId: activityId,
          weekdayMask: 127,
          effectiveFrom: startDate,
        ),
      ]),
    );

    when(
      () => occurrenceRepository.getUpcomingOccurrences(
        startDate,
        endDate,
      ),
    ).thenAnswer((_) async => const Right([]));

    when(
      () => taskRepository.getTasks(),
    ).thenAnswer((_) async => const Right([]));

    when(
      () => productivityMetrics(
        startDate: startDate,
        endDate: endDate,
      ),
    ).thenAnswer((_) async => Right(emptyMetrics()));
  });

  test('rejects an invalid date range', () async {
    final result = await getOverallProgress(
      startDate: today,
      endDate: today,
    );

    expect(result.isLeft(), isTrue);

    verifyNever(() => activityRepository.getActivities());
    verifyNever(() => taskRepository.getTasks());
  });

  test('calculates routine occurrence outcomes correctly', () async {
    when(
      () => occurrenceRepository.getUpcomingOccurrences(
        startDate,
        endDate,
      ),
    ).thenAnswer(
      (_) async => Right([
        occurrence(
          startDate,
          ActivityOccurrenceStatus.completed,
        ),
        occurrence(
          startDate.add(const Duration(days: 1)),
          ActivityOccurrenceStatus.skipped,
          id: 2,
        ),
        occurrence(
          startDate.add(const Duration(days: 2)),
          ActivityOccurrenceStatus.pending,
          id: 3,
        ),
        // The next date has no occurrence and is therefore unknown.
        occurrence(
          today,
          ActivityOccurrenceStatus.pending,
          id: 4,
        ),
      ]),
    );

    final result = await getOverallProgress(
      startDate: startDate,
      endDate: endDate,
    );

    final progress = result.getOrElse(
      (_) => throw StateError('Expected progress calculation to succeed.'),
    );

    expect(progress.scheduledRoutineCount, 5);
    expect(progress.completedRoutineCount, 1);
    expect(progress.skippedRoutineCount, 1);
    expect(progress.missedRoutineCount, 1);
    expect(progress.pendingRoutineCount, 1);
    expect(progress.unknownRoutineCount, 1);
    expect(progress.terminalRoutineCount, 3);
    expect(progress.routineCompletionRate, closeTo(1 / 3, 0.001));
  });

  test('respects schedule history effective dates', () async {
    final changeDate = today.subtract(const Duration(days: 2));

    when(
      () => activityRepository.getScheduleHistory(activityId),
    ).thenAnswer(
      (_) async => Right([
        ActivitySchedule(
          activityId: activityId,
          weekdayMask: 127,
          effectiveFrom: startDate,
          effectiveUntil: changeDate.subtract(const Duration(days: 1)),
        ),
        ActivitySchedule(
          activityId: activityId,
          weekdayMask: 0,
          effectiveFrom: changeDate,
        ),
      ]),
    );

    final result = await getOverallProgress(
      startDate: startDate,
      endDate: endDate,
    );

    final progress = result.getOrElse(
      (_) => throw StateError('Expected progress calculation to succeed.'),
    );

    expect(progress.scheduledRoutineCount, 2);
    expect(progress.unknownRoutineCount, 2);
  });

  test('counts open tasks and overdue tasks', () async {
    when(
      () => taskRepository.getTasks(),
    ).thenAnswer(
      (_) async => Right([
        task(id: 1, status: TaskStatus.pending),
        task(id: 2, status: TaskStatus.inProgress),
        task(id: 3, status: TaskStatus.paused),
        task(
          id: 4,
          status: TaskStatus.pending,
          dueDate: today.subtract(const Duration(days: 1)),
        ),
        task(
          id: 5,
          status: TaskStatus.completed,
        ),
        task(
          id: 6,
          status: TaskStatus.skipped,
        ),
        // Outside the selected period.
        task(
          id: 7,
          status: TaskStatus.pending,
          dueDate: endDate,
        ),
      ]),
    );

    final result = await getOverallProgress(
      startDate: startDate,
      endDate: endDate,
    );

    final progress = result.getOrElse(
      (_) => throw StateError('Expected progress calculation to succeed.'),
    );

    expect(progress.pendingTaskCount, 2);
    expect(progress.inProgressTaskCount, 1);
    expect(progress.pausedTaskCount, 1);
    expect(progress.totalOpenTaskCount, 4);
    expect(progress.overdueTaskCount, 1);
  });

  test('uses existing productivity metrics for terminal task outcomes', () async {
    final metrics = ProductivityMetrics(
      startDate: startDate,
      endDate: endDate,
      completedTaskCount: 3,
      skippedTaskCount: 2,
      plannedDuration: const Duration(hours: 4),
      actualDuration: const Duration(hours: 3),
      activityBreakdown: const {},
      skipReasonBreakdown: const {},
    );

    when(
      () => productivityMetrics(
        startDate: startDate,
        endDate: endDate,
      ),
    ).thenAnswer((_) async => Right(metrics));

    final result = await getOverallProgress(
      startDate: startDate,
      endDate: endDate,
    );

    final progress = result.getOrElse(
      (_) => throw StateError('Expected progress calculation to succeed.'),
    );

    expect(progress.completedTaskCount, 3);
    expect(progress.skippedTaskCount, 2);
    expect(progress.totalTaskCount, 5);
    expect(progress.taskCompletionRate, 0.6);
    expect(progress.plannedDuration, const Duration(hours: 4));
    expect(progress.actualDuration, const Duration(hours: 3));
  });

  test('excludes future routine dates from scheduled counts', () async {
  final futureEnd = today.add(const Duration(days: 5));

  when(
    () => occurrenceRepository.getUpcomingOccurrences(
      today,
      today.add(const Duration(days: 1)),
    ),
  ).thenAnswer((_) async => const Right([]));

  when(
    () => productivityMetrics(
      startDate: today,
      endDate: futureEnd,
    ),
  ).thenAnswer((_) async => Right(emptyMetrics()));

  final result = await getOverallProgress(
    startDate: today,
    endDate: futureEnd,
  );

  final progress = result.getOrElse(
    (_) => throw StateError('Expected progress calculation to succeed.'),
  );

  expect(progress.scheduledRoutineCount, 1);
  expect(progress.pendingRoutineCount, 0);
  expect(progress.unknownRoutineCount, 1);

  verify(
    () => occurrenceRepository.getUpcomingOccurrences(
      today,
      today.add(const Duration(days: 1)),
    ),
  ).called(1);
});

  test('propagates activity repository failure', () async {
    const failure = DatabaseFailure('Failed to load activities.');

    when(
      () => activityRepository.getActivities(),
    ).thenAnswer((_) async => const Left(failure));

    final result = await getOverallProgress(
      startDate: startDate,
      endDate: endDate,
    );

    expect(result, const Left<Failure, OverallProgress>(failure));
  });

  test('propagates occurrence repository failure', () async {
    const failure = DatabaseFailure('Failed to load occurrences.');

    when(
      () => occurrenceRepository.getUpcomingOccurrences(
        startDate,
        endDate,
      ),
    ).thenAnswer((_) async => const Left(failure));

    final result = await getOverallProgress(
      startDate: startDate,
      endDate: endDate,
    );

    expect(result, const Left<Failure, OverallProgress>(failure));
  });

  test('propagates task repository failure', () async {
    const failure = DatabaseFailure('Failed to load tasks.');

    when(
      () => taskRepository.getTasks(),
    ).thenAnswer((_) async => const Left(failure));

    final result = await getOverallProgress(
      startDate: startDate,
      endDate: endDate,
    );

    expect(result, const Left<Failure, OverallProgress>(failure));
  });

  test('propagates productivity metrics failure', () async {
    const failure = DatabaseFailure('Failed to load productivity metrics.');

    when(
      () => productivityMetrics(
        startDate: startDate,
        endDate: endDate,
      ),
    ).thenAnswer((_) async => const Left(failure));

    final result = await getOverallProgress(
      startDate: startDate,
      endDate: endDate,
    );

    expect(result, const Left<Failure, OverallProgress>(failure));
  });

  test('propagates schedule history failure', () async {
    const failure = DatabaseFailure('Failed to load schedule history.');

    when(
      () => activityRepository.getScheduleHistory(activityId),
    ).thenAnswer((_) async => const Left(failure));

    final result = await getOverallProgress(
      startDate: startDate,
      endDate: endDate,
    );

    expect(result, const Left<Failure, OverallProgress>(failure));
  });
}
