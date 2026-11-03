import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';

import 'package:corelog/core/error/error.dart';
import 'package:corelog/features/activities/domain/entities/activity.dart';
import 'package:corelog/features/activities/domain/entities/activity_occurrence.dart';
import 'package:corelog/features/activities/domain/repositories/activity_occurrence_repository.dart';
import 'package:corelog/features/activities/domain/repositories/activity_repository.dart';
import 'package:corelog/features/activities/presentation/utils/upcoming_activity_occurrence.dart';
import 'package:corelog/features/activities/domain/usecases/usecases.dart';

import 'activity_providers.dart';

final activityOccurrenceNotifierProvider =
    AsyncNotifierProvider<ActivityOccurrenceNotifier, List<ActivityOccurrence>>(
      ActivityOccurrenceNotifier.new,
    );

class ActivityOccurrenceNotifier
    extends AsyncNotifier<List<ActivityOccurrence>> {
  ActivityOccurrenceRepository get _occurrenceRepository =>
      ref.read(activityOccurrenceRepositoryProvider);

  ActivityRepository get _activityRepository =>
      ref.read(activityRepositoryProvider);

  GenerateActivityOccurrences get _generateOccurrences =>
      ref.read(generateActivityOccurrencesProvider);

  CompleteActivityOccurrence get _completeOccurrence =>
      ref.read(completeActivityOccurrenceProvider);

  SkipActivityOccurrence get _skipOccurrence =>
      ref.read(skipActivityOccurrenceProvider);

  List<UpcomingActivityOccurrence> get todayOccurrences {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final activitiesById = {
      for (final activity in _activities) activity.id: activity,
    };

    final occurrences = state.valueOrNull ?? [];

    final todayItems = occurrences.where((occurrence) {
      final date = occurrence.scheduledDate;
      return date.year == today.year &&
          date.month == today.month &&
          date.day == today.day &&
          activitiesById.containsKey(occurrence.activityId);
    }).toList();

    todayItems.sort((a, b) {
      final aTime = activitiesById[a.activityId]!.targetTime;
      final bTime = activitiesById[b.activityId]!.targetTime;

      if (aTime == null && bTime == null) return 0;
      if (aTime == null) return 1;
      if (bTime == null) return -1;

      final aMinutes = aTime.hour * 60 + aTime.minute;
      final bMinutes = bTime.hour * 60 + bTime.minute;
      return aMinutes.compareTo(bMinutes);
    });

    return todayItems
        .map(
          (occurrence) => UpcomingActivityOccurrence(
            occurrence: occurrence,
            activity: activitiesById[occurrence.activityId]!,
          ),
        )
        .toList();
  }

  List<Activity> _activities = [];

  @override
  Future<List<ActivityOccurrence>> build() async {
    final generationResult = await _generateOccurrences();

    final generationFailure = generationResult.fold(
      (failure) => failure,
      (_) => null,
    );

    if (generationFailure != null) {
      throw generationFailure;
    }

    final activitiesResult = await _activityRepository.getActivities();

    _activities = activitiesResult.fold(
      (failure) => throw failure,
      (activities) => activities,
    );

    final now = DateTime.now();
    final startDate = DateTime(now.year, now.month, now.day);
    final endDate = startDate.add(const Duration(days: 7));

    final occurrencesResult = await _occurrenceRepository
        .getUpcomingOccurrences(startDate, endDate);

    return occurrencesResult.fold(
      (failure) => throw failure,
      (occurrences) => occurrences,
    );
  }

  List<UpcomingActivityOccurrence> get upcomingOccurrences {
    final activitiesById = {
      for (final activity in _activities) activity.id: activity,
    };

    final upcoming =
        state.valueOrNull
            ?.where(
              (occurrence) =>
                  occurrence.status == ActivityOccurrenceStatus.pending,
            )
            .map((occurrence) {
              final activity = activitiesById[occurrence.activityId];

              if (activity == null) {
                return null;
              }

              return UpcomingActivityOccurrence(
                occurrence: occurrence,
                activity: activity,
              );
            })
            .whereType<UpcomingActivityOccurrence>()
            .toList() ??
        <UpcomingActivityOccurrence>[];

    upcoming.sort(
      (a, b) =>
          a.occurrence.scheduledDate.compareTo(b.occurrence.scheduledDate),
    );

    return upcoming.take(5).toList();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(build);
  }

  Future<bool> createOccurrence(ActivityOccurrence occurrence) {
    return _runMutation(
      () => _occurrenceRepository.createOccurrence(occurrence),
    );
  }

  Future<bool> updateOccurrence(ActivityOccurrence occurrence) {
    if (occurrence.status != ActivityOccurrenceStatus.pending) {
      return Future.value(false);
    }

    return _runMutation(
      () => _occurrenceRepository.updateOccurrence(occurrence),
    );
  }

  Future<bool> deleteOccurrence(int id) {
    return _runMutation(() => _occurrenceRepository.deleteOccurrence(id));
  }

  Future<bool> completeOccurrence(ActivityOccurrence occurrence) {
    return _runMutation(() => _completeOccurrence(occurrence));
  }

  Future<bool> skipOccurrence(ActivityOccurrence occurrence) async {
    final success = await _runMutation(() => _skipOccurrence(occurrence));

    if (success) {
      ref.invalidate(activityStreakProvider(occurrence.activityId));
    }

    return success;
  }

  Future<bool> _runMutation<T>(
    Future<Either<Failure, T>> Function() action,
  ) async {
    state = const AsyncLoading();

    try {
      final result = await action();

      return result.fold(
        (failure) {
          state = AsyncError(failure, StackTrace.current);
          return false;
        },
        (_) async {
          await refresh();
          return true;
        },
      );
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      return false;
    }
  }
}
