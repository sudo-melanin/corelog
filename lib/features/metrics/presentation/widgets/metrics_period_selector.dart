import 'package:flutter/material.dart';

import 'package:corelog/features/metrics/presentation/utils/metrics_period.dart';

class MetricsPeriodSelector extends StatelessWidget {
  const MetricsPeriodSelector({
    required this.selectedPeriod,
    required this.onChanged,
    required this.periodLabel,
    required this.canGoForward,
    required this.onPrevious,
    required this.onNext,
    super.key,
  });

  final MetricsPeriod selectedPeriod;
  final ValueChanged<MetricsPeriod> onChanged;
  final String periodLabel;
  final bool canGoForward;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<MetricsPeriod>(
            segments: const [
              ButtonSegment(value: MetricsPeriod.daily, label: Text('Day')),
              ButtonSegment(value: MetricsPeriod.weekly, label: Text('Week')),
              ButtonSegment(value: MetricsPeriod.monthly, label: Text('Month')),
            ],
            selected: {selectedPeriod},
            onSelectionChanged: (selection) {
              onChanged(selection.first);
            },
            showSelectedIcon: false,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            IconButton(
              onPressed: onPrevious,
              icon: const Icon(Icons.chevron_left),
              tooltip: 'Previous period',
            ),
            Expanded(
              child: Text(
                periodLabel,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            IconButton(
              onPressed: canGoForward ? onNext : null,
              icon: const Icon(Icons.chevron_right),
              tooltip: 'Next period',
            ),
          ],
        ),
      ],
    );
  }
}
