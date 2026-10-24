import 'package:equatable/equatable.dart';

enum ActivityOccurrenceStatus { pending, completed, skipped }

class ActivityOccurrence extends Equatable {
  const ActivityOccurrence({
    required this.id,
    required this.activityId,
    required this.scheduledDate,
    required this.status,
    required this.createdAt,
    this.completedAt,
  });

  final int id;
  final int activityId;
  final DateTime scheduledDate;
  final ActivityOccurrenceStatus status;
  final DateTime? completedAt;
  final DateTime createdAt;

  @override
  List<Object?> get props => [
    id,
    activityId,
    scheduledDate,
    status,
    completedAt,
    createdAt,
  ];
}
