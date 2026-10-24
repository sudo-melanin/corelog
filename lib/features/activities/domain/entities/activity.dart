import 'package:equatable/equatable.dart';

class Activity extends Equatable {
  const Activity({
    required this.id,
    required this.name,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    this.description,
    this.weekdayMask,
    this.targetTime,
    this.targetDurationMinutes,
  });

  final int id;
  final String name;
  final String? description;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int? weekdayMask;
  final DateTime? targetTime;
  final int? targetDurationMinutes;

  @override
  List<Object?> get props => [
    id,
    name,
    description,
    isActive,
    createdAt,
    updatedAt,
    weekdayMask,
    targetTime,
    targetDurationMinutes,
  ];
}
