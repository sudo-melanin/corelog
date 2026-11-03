import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:corelog/core/database/database.dart';
import 'package:corelog/features/activities/data/repositories/activity_repository_impl.dart';
import 'package:corelog/features/activities/domain/repositories/activity_repository.dart';
import 'package:corelog/features/activities/data/repositories/activity_occurrence_repository_impl.dart';
import 'package:corelog/features/activities/domain/repositories/activity_occurrence_repository.dart';
import 'package:corelog/features/activities/domain/usecases/usecases.dart';

final activityRepositoryProvider = Provider<ActivityRepository>((ref) {
  final database = ref.watch(databaseProvider);

  return ActivityRepositoryImpl(database);
});

final activityOccurrenceRepositoryProvider =
    Provider<ActivityOccurrenceRepository>((ref) {
      final database = ref.watch(databaseProvider);
      return ActivityOccurrenceRepositoryImpl(database);
    });

final generateActivityOccurrencesProvider =
    Provider<GenerateActivityOccurrences>((ref) {
      return GenerateActivityOccurrences(
        activityRepository: ref.watch(activityRepositoryProvider),
        occurrenceRepository: ref.watch(activityOccurrenceRepositoryProvider),
      );
    });

final completeActivityOccurrenceProvider = Provider<CompleteActivityOccurrence>(
  (ref) {
    return CompleteActivityOccurrence(
      ref.watch(activityOccurrenceRepositoryProvider),
    );
  },
);

final skipActivityOccurrenceProvider = Provider<SkipActivityOccurrence>((ref) {
  return SkipActivityOccurrence(
    ref.watch(activityOccurrenceRepositoryProvider),
  );
});

final getActivityStreakProvider = Provider<GetActivityStreak>((ref) {
  return GetActivityStreak(
    activityRepository: ref.watch(activityRepositoryProvider),
    occurrenceRepository: ref.watch(activityOccurrenceRepositoryProvider),
  );
});

final activityStreakProvider = FutureProvider.autoDispose.family<int, int>((
  ref,
  activityId,
) async {
  final result = await ref
      .watch(getActivityStreakProvider)
      .call(activityId: activityId);

  return result.fold((_) => 0, (streak) => streak.currentStreak);
});
