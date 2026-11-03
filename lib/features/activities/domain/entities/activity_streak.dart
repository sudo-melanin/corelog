import 'package:equatable/equatable.dart';

class ActivityStreak extends Equatable {
  const ActivityStreak({
    required this.currentStreak,
    required this.longestStreak,
  });

  final int currentStreak;
  final int longestStreak;

  @override
  List<Object?> get props => [currentStreak, longestStreak];
}
