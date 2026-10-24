import 'package:flutter/material.dart';

import 'package:corelog/core/theme/theme.dart';
import 'package:corelog/features/activities/domain/entities/activity.dart';

class ActivityListCard extends StatelessWidget {
  const ActivityListCard({
    required this.activity,
    required this.onTap,
    super.key,
  });

  final Activity activity;
  final VoidCallback onTap;

  String _scheduleSummary(BuildContext context) {
    if (activity.weekdayMask == null) return 'Unscheduled routine';

    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final selectedDays = List.generate(7, (index) => index)
        .where((index) => (activity.weekdayMask! & (1 << index)) != 0)
        .map((index) => weekdays[index])
        .join(', ');

    final time = activity.targetTime;
    final duration = activity.targetDurationMinutes;

    return [
      selectedDays,
      if (time != null) TimeOfDay.fromDateTime(time).format(context),
      if (duration != null) '$duration min',
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        title: Text(activity.name),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: AppSpacing.xs),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_scheduleSummary(context)),
              if (!activity.isActive) ...[
                const SizedBox(height: AppSpacing.xs),
                const Text('Inactive'),
              ],
            ],
          ),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
