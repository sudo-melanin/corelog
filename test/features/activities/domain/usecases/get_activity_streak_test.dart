import 'package:corelog/core/error/failures.dart';
import 'package:corelog/features/activities/domain/entities/activity.dart';
import 'package:corelog/features/activities/domain/entities/activity_occurrence.dart';
import 'package:corelog/features/activities/domain/entities/activity_schedule.dart';
import 'package:corelog/features/activities/domain/entities/activity_streak.dart';
import 'package:corelog/features/activities/domain/repositories/activity_occurrence_repository.dart';
import 'package:corelog/features/activities/domain/repositories/activity_repository.dart';
import 'package:corelog/features/activities/domain/usecases/get_activity_streak.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class MockActivityRepository extends Mock implements ActivityRepository {}

class MockActivityOccurrenceRepository extends Mock
    implements ActivityOccurrenceRepository {}

void main() {
  late MockActivityRepository activityRepository;
  late MockActivityOccurrenceRepository occurrenceRepository;
  late GetActivityStreak getActivityStreak;

  const activityId = 10;

  final createdAt = DateTime(2026, 10, 1);

  final activity = Activity(
    id: activityId,
    name: 'Morning routine',
    isActive: true,
    createdAt: createdAt,
    updatedAt: createdAt,
  );

  setUp(() {
    activityRepository = MockActivityRepository();
    occurrenceRepository = MockActivityOccurrenceRepository();

    getActivityStreak = GetActivityStreak(
      activityRepository: activityRepository,
      occurrenceRepository: occurrenceRepository,
    );

    when(
      () => activityRepository.getActivityById(activityId),
    ).thenAnswer((_) async => Right(activity));

    when(() => activityRepository.getScheduleHistory(activityId)).thenAnswer(
      (_) async => Right([
        ActivitySchedule(
          activityId: activityId,
          weekdayMask: 127,
          effectiveFrom: DateTime(2026, 10, 1),
        ),
      ]),
    );

    when(
      () => occurrenceRepository.getOccurrencesByActivity(activityId),
    ).thenAnswer((_) async => const Right([]));
  });

  ActivityOccurrence completedOccurrence(DateTime date, {int id = 1}) {
    return ActivityOccurrence(
      id: id,
      activityId: activityId,
      scheduledDate: date,
      status: ActivityOccurrenceStatus.completed,
      completedAt: date.add(const Duration(hours: 10)),
      createdAt: date,
    );
  }

  ActivityOccurrence skippedOccurrence(DateTime date, {int id = 1}) {
    return ActivityOccurrence(
      id: id,
      activityId: activityId,
      scheduledDate: date,
      status: ActivityOccurrenceStatus.skipped,
      createdAt: date,
    );
  }

  ActivityOccurrence pendingOccurrence(DateTime date, {int id = 1}) {
    return ActivityOccurrence(
      id: id,
      activityId: activityId,
      scheduledDate: date,
      status: ActivityOccurrenceStatus.pending,
      createdAt: date,
    );
  }

  Future<ActivityStreak> calculate({
    required DateTime asOf,
    required List<ActivityOccurrence> occurrences,
  }) async {
    when(
      () => occurrenceRepository.getOccurrencesByActivity(activityId),
    ).thenAnswer((_) async => Right(occurrences));

    final result = await getActivityStreak(activityId: activityId, asOf: asOf);

    return result.getOrElse(
      (_) => throw StateError('Expected streak calculation to succeed.'),
    );
  }

  test('counts consecutive completed scheduled days', () async {
    final streak = await calculate(
      asOf: DateTime(2026, 10, 3, 18),
      occurrences: [
        completedOccurrence(DateTime(2026, 10, 1)),
        completedOccurrence(DateTime(2026, 10, 2), id: 2),
        completedOccurrence(DateTime(2026, 10, 3), id: 3),
      ],
    );

    expect(streak.currentStreak, 3);
    expect(streak.longestStreak, 3);
  });

  test('does not break streak on unscheduled days', () async {
    when(() => activityRepository.getScheduleHistory(activityId)).thenAnswer(
      (_) async => Right([
        ActivitySchedule(
          activityId: activityId,
          weekdayMask: 5, // Monday and Wednesday.
          effectiveFrom: DateTime(2026, 10, 5),
        ),
      ]),
    );

    final streak = await calculate(
      asOf: DateTime(2026, 10, 7, 18),
      occurrences: [
        completedOccurrence(DateTime(2026, 10, 5)),
        completedOccurrence(DateTime(2026, 10, 7), id: 2),
      ],
    );

    expect(streak.currentStreak, 2);
    expect(streak.longestStreak, 2);
  });

  test('does not break streak before noon grace-period deadline', () async {
    final streak = await calculate(
      asOf: DateTime(2026, 10, 2, 11, 59),
      occurrences: [completedOccurrence(DateTime(2026, 10, 1))],
    );

    expect(streak.currentStreak, 1);
    expect(streak.longestStreak, 1);
  });

  test(
    "preserves previous streak while today's occurrence is incomplete",
    () async {
      final streak = await calculate(
        asOf: DateTime(2026, 10, 2, 12),
        occurrences: [completedOccurrence(DateTime(2026, 10, 1))],
      );

      expect(streak.currentStreak, 1);
      expect(streak.longestStreak, 1);
    },
  );

  test(
    'breaks streak when a previous scheduled occurrence is pending',
    () async {
      final result = await calculate(
        asOf: DateTime(2026, 10, 3, 10),
        occurrences: [
          completedOccurrence(DateTime(2026, 10, 1)),
          pendingOccurrence(DateTime(2026, 10, 2)),
        ],
      );

      expect(result.currentStreak, 0);
    },
  );

  test('explicitly skipped occurrence breaks streak immediately', () async {
    final streak = await calculate(
      asOf: DateTime(2026, 10, 2, 9),
      occurrences: [
        completedOccurrence(DateTime(2026, 10, 1)),
        skippedOccurrence(DateTime(2026, 10, 2), id: 2),
      ],
    );

    expect(streak.currentStreak, 0);
    expect(streak.longestStreak, 1);
  });

  test(
    'inactive activity retains longest streak but has no current streak',
    () async {
      when(() => activityRepository.getActivityById(activityId)).thenAnswer(
        (_) async => Right(
          Activity(
            id: activityId,
            name: 'Morning routine',
            isActive: false,
            createdAt: createdAt,
            updatedAt: createdAt,
          ),
        ),
      );

      final streak = await calculate(
        asOf: DateTime(2026, 10, 3, 18),
        occurrences: [
          completedOccurrence(DateTime(2026, 10, 1)),
          completedOccurrence(DateTime(2026, 10, 2), id: 2),
          completedOccurrence(DateTime(2026, 10, 3), id: 3),
        ],
      );

      expect(streak.currentStreak, 0);
      expect(streak.longestStreak, 3);
    },
  );

  test('returns zero streak when there is no schedule history', () async {
    when(
      () => activityRepository.getScheduleHistory(activityId),
    ).thenAnswer((_) async => const Right([]));

    final streak = await calculate(
      asOf: DateTime(2026, 10, 3),
      occurrences: [],
    );

    expect(streak.currentStreak, 0);
    expect(streak.longestStreak, 0);
  });

  test('propagates activity repository failure', () async {
    const failure = DatabaseFailure('Failed to load activity.');

    when(
      () => activityRepository.getActivityById(activityId),
    ).thenAnswer((_) async => const Left(failure));

    final result = await getActivityStreak(
      activityId: activityId,
      asOf: DateTime(2026, 10, 3),
    );

    expect(result, const Left<Failure, ActivityStreak>(failure));
  });

  test('propagates schedule history repository failure', () async {
    const failure = DatabaseFailure('Failed to load schedule history.');

    when(
      () => activityRepository.getScheduleHistory(activityId),
    ).thenAnswer((_) async => const Left(failure));

    final result = await getActivityStreak(
      activityId: activityId,
      asOf: DateTime(2026, 10, 3),
    );

    expect(result, const Left<Failure, ActivityStreak>(failure));
  });

  test('propagates occurrence repository failure', () async {
    const failure = DatabaseFailure('Failed to load occurrences.');

    when(
      () => occurrenceRepository.getOccurrencesByActivity(activityId),
    ).thenAnswer((_) async => const Left(failure));

    final result = await getActivityStreak(
      activityId: activityId,
      asOf: DateTime(2026, 10, 3),
    );

    expect(result, const Left<Failure, ActivityStreak>(failure));
  });

  test(
    'does not join longest streaks across an unknown historical date',
    () async {
      final result = await calculate(
        asOf: DateTime(2026, 10, 4, 10),
        occurrences: [
          completedOccurrence(DateTime(2026, 10, 1)),
          completedOccurrence(DateTime(2026, 10, 3)),
        ],
      );

      expect(result.longestStreak, 1);
      expect(result.currentStreak, 1);
    },
  );

  test('breaks current streak when today is explicitly skipped', () async {
    final result = await calculate(
      asOf: DateTime(2026, 10, 2, 10),
      occurrences: [
        completedOccurrence(DateTime(2026, 10, 1)),
        skippedOccurrence(DateTime(2026, 10, 2)),
      ],
    );

    expect(result.currentStreak, 0);
  });
}
