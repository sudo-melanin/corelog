enum MetricsPeriod { daily, weekly, monthly }

extension MetricsPeriodExtension on MetricsPeriod {
  String get label {
    switch (this) {
      case MetricsPeriod.daily:
        return 'Day';
      case MetricsPeriod.weekly:
        return 'Week';
      case MetricsPeriod.monthly:
        return 'Month';
    }
  }

  ({DateTime start, DateTime end}) dateRange(DateTime date, {int offset = 0}) {
    final day = DateTime(date.year, date.month, date.day);

    switch (this) {
      case MetricsPeriod.daily:
        final start = day.add(Duration(days: offset));

        return (start: start, end: start.add(const Duration(days: 1)));

      case MetricsPeriod.weekly:
        final shiftedDay = day.add(Duration(days: offset * 7));
        final start = shiftedDay.subtract(
          Duration(days: shiftedDay.weekday - 1),
        );

        return (start: start, end: start.add(const Duration(days: 7)));

      case MetricsPeriod.monthly:
        final start = DateTime(day.year, day.month + offset);

        return (start: start, end: DateTime(start.year, start.month + 1));
    }
  }
}
