
import 'package:equatable/equatable.dart';

class ActivitySchedule extends Equatable {
  const ActivitySchedule({
    required this.activityId,
    required this.weekdayMask,
    required this.effectiveFrom,
    this.effectiveUntil,
  });

  final int activityId;
  final int? weekdayMask;
  final DateTime effectiveFrom;
  final DateTime? effectiveUntil;

  @override
  List<Object?> get props => [
    activityId,
    weekdayMask,
    effectiveFrom,
    effectiveUntil,
  ];
}
