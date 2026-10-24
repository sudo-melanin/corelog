import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';

import 'package:corelog/core/error/error.dart';
import 'package:corelog/features/activities/domain/entities/activity.dart';
import 'package:corelog/features/activities/domain/repositories/activity_repository.dart';

import 'activity_providers.dart';

final activityNotifierProvider =
    AsyncNotifierProvider<ActivityNotifier, List<Activity>>(
      ActivityNotifier.new,
    );

class ActivityNotifier extends AsyncNotifier<List<Activity>> {
  ActivityRepository get _repository => ref.read(activityRepositoryProvider);

  @override
  Future<List<Activity>> build() async {
    final result = await _repository.getActivities();

    return result.fold((failure) => throw failure, (activities) => activities);
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(() async {
      final result = await _repository.getActivities();

      return result.fold(
        (failure) => throw failure,
        (activities) => activities,
      );
    });
  }

  Future<bool> createActivity(Activity activity) {
    return _runMutation(() => _repository.createActivity(activity));
  }

  Future<bool> updateActivity(Activity activity) {
    return _runMutation(() => _repository.updateActivity(activity));
  }

  Future<bool> deleteActivity(int id) {
    return _runMutation(() => _repository.deleteActivity(id));
  }

  Future<bool> _runMutation<T>(
    Future<Either<Failure, T>> Function() action,
  ) async {
    final result = await action();

    final failure = result.fold<Failure?>((failure) => failure, (_) => null);

    if (failure != null) {
      state = AsyncError(failure, StackTrace.current);
      return false;
    }

    await refresh();
    return !state.hasError;
  }
}
