import 'package:flutter_test/flutter_test.dart';
import 'package:corelog/features/metrics/presentation/utils/metrics_period.dart';

void main() {
  group('MetricsPeriodExtension.dateRange', () {
    group('daily', () {
      test('returns the selected day and the following day', () {
        final range = MetricsPeriod.daily.dateRange(
          DateTime(2026, 11, 8, 15, 30),
        );

        expect(range.start, DateTime(2026, 11, 8));
        expect(range.end, DateTime(2026, 11, 9));
      });

      test('returns the previous day when offset is -1', () {
        final range = MetricsPeriod.daily.dateRange(
          DateTime(2026, 11, 8),
          offset: -1,
        );

        expect(range.start, DateTime(2026, 11, 7));
        expect(range.end, DateTime(2026, 11, 8));
      });
    });

    group('weekly', () {
      test('starts on Monday and ends the following Monday', () {
        final range = MetricsPeriod.weekly.dateRange(
          DateTime(2026, 11, 8), // Sunday
        );

        expect(range.start, DateTime(2026, 11, 2));
        expect(range.end, DateTime(2026, 11, 9));
      });

      test('returns the same week when the selected date is Monday', () {
        final range = MetricsPeriod.weekly.dateRange(DateTime(2026, 11, 2));

        expect(range.start, DateTime(2026, 11, 2));
        expect(range.end, DateTime(2026, 11, 9));
      });

      test('returns the previous week when offset is -1', () {
        final range = MetricsPeriod.weekly.dateRange(
          DateTime(2026, 11, 8),
          offset: -1,
        );

        expect(range.start, DateTime(2026, 10, 26));
        expect(range.end, DateTime(2026, 11, 2));
      });
    });

    group('monthly', () {
      test(
        'starts on the first day and ends on the first day of next month',
        () {
          final range = MetricsPeriod.monthly.dateRange(DateTime(2026, 11, 8));

          expect(range.start, DateTime(2026, 11, 1));
          expect(range.end, DateTime(2026, 12, 1));
        },
      );

      test('handles December and rolls over to January', () {
        final range = MetricsPeriod.monthly.dateRange(DateTime(2026, 12, 15));

        expect(range.start, DateTime(2026, 12, 1));
        expect(range.end, DateTime(2027, 1, 1));
      });

      test('handles previous month across a year boundary', () {
        final range = MetricsPeriod.monthly.dateRange(
          DateTime(2027, 1, 15),
          offset: -1,
        );

        expect(range.start, DateTime(2026, 12, 1));
        expect(range.end, DateTime(2027, 1, 1));
      });
    });
  });
}
