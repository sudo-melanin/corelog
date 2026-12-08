import 'package:corelog/features/metrics/presentation/utils/metrics_period.dart';

String formatMetricsPeriodLabel({
  required MetricsPeriod period,
  required DateTime start,
  required DateTime end,
  required DateTime today,
}) {
  String formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return '${months[date.month - 1]} ${date.day}';
  }

  switch (period) {
    case MetricsPeriod.daily:
      if (start.year == today.year &&
          start.month == today.month &&
          start.day == today.day) {
        return 'TODAY · ${formatDate(today)}';
      }

      return formatDate(start);
    case MetricsPeriod.weekly:
    case MetricsPeriod.monthly:
      return '${formatDate(start)} – ${formatDate(end.subtract(const Duration(days: 1)))}';
  }
}
