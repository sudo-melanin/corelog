import 'package:corelog/features/activities/domain/entities/activity.dart';
import 'package:corelog/features/activities/domain/entities/activity_occurrence.dart';

class UpcomingActivityOccurrence {
  const UpcomingActivityOccurrence({
    required this.occurrence,
    required this.activity,
  });

  final ActivityOccurrence occurrence;
  final Activity activity;
}
