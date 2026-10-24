import 'package:fpdart/fpdart.dart' hide Task;

import 'package:corelog/core/error/error.dart';
import 'package:corelog/features/tasks/domain/entities/task.dart';
import 'package:corelog/features/activities/domain/entities/activity_occurrence.dart';

abstract interface class TaskRepository {
  Future<Either<Failure, Task>> createTask(Task task);

  Future<Either<Failure, Task?>> getTaskById(int id);

  Future<Either<Failure, List<Task>>> getTasks();

  Future<Either<Failure, List<Task>>> getTasksByActivity(int activityId);

  Future<Either<Failure, Task>> updateTask(Task task);

  Future<Either<Failure, Unit>> deleteTask(int id);

  Future<Either<Failure, Task>> updateTaskAndOccurrence(
    Task task, {
    required ActivityOccurrenceStatus occurrenceStatus,
  });
}
