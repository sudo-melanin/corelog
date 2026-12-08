import 'package:equatable/equatable.dart';
import 'productivity_metrics.dart';

class OverallProgress extends Equatable {
  const OverallProgress({
    required this.startDate,
    required this.endDate,
    required this.scheduledRoutineCount,
    required this.completedRoutineCount,
    required this.missedRoutineCount,
    required this.skippedRoutineCount,
    required this.pendingRoutineCount,
    required this.unknownRoutineCount,
    required this.pendingTaskCount,
    required this.inProgressTaskCount,
    required this.pausedTaskCount,
    required this.overdueTaskCount,
    required this.productivityMetrics,
  });

  final DateTime startDate;
  final DateTime endDate;

  // Routine consistency.
  final int scheduledRoutineCount;
  final int completedRoutineCount;
  final int missedRoutineCount;
  final int skippedRoutineCount;
  final int pendingRoutineCount;
  final int unknownRoutineCount;

  // Current open-task state within the selected period.
  final int pendingTaskCount;
  final int inProgressTaskCount;
  final int pausedTaskCount;
  final int overdueTaskCount;

  // Existing task history and time metrics.
  final ProductivityMetrics productivityMetrics;

  int get terminalRoutineCount =>
      completedRoutineCount + missedRoutineCount + skippedRoutineCount;

  double get routineCompletionRate {
    if (terminalRoutineCount == 0) return 0;
    return completedRoutineCount / terminalRoutineCount;
  }

  int get totalOpenTaskCount =>
      pendingTaskCount + inProgressTaskCount + pausedTaskCount;

  int get completedTaskCount => productivityMetrics.completedTaskCount;

  int get skippedTaskCount => productivityMetrics.skippedTaskCount;

  int get totalTaskCount =>
      totalOpenTaskCount + completedTaskCount + skippedTaskCount;

  double get taskCompletionRate => productivityMetrics.completionRate;

  Duration get plannedDuration => productivityMetrics.plannedDuration;

  Duration get actualDuration => productivityMetrics.actualDuration;

  @override
  List<Object?> get props => [
    startDate,
    endDate,
    scheduledRoutineCount,
    completedRoutineCount,
    missedRoutineCount,
    skippedRoutineCount,
    pendingRoutineCount,
    unknownRoutineCount,
    pendingTaskCount,
    inProgressTaskCount,
    pausedTaskCount,
    overdueTaskCount,
    productivityMetrics,
  ];
}
