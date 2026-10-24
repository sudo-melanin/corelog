import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:corelog/core/theme/theme.dart';
import 'package:corelog/features/activities/domain/entities/activity.dart';
import 'package:corelog/features/activities/presentation/providers/providers.dart';

Future<void> showCreateActivitySheet(BuildContext context) async {
  await _showActivitySheet(context);
}

Future<void> showEditActivitySheet(
  BuildContext context,
  Activity activity,
) async {
  await _showActivitySheet(context, activity: activity);
}

Future<void> _showActivitySheet(
  BuildContext context, {
  Activity? activity,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    builder: (_) => _ActivityFormSheet(activity: activity),
  );
}

class _ActivityFormSheet extends ConsumerStatefulWidget {
  const _ActivityFormSheet({this.activity});

  final Activity? activity;

  @override
  ConsumerState<_ActivityFormSheet> createState() => _ActivityFormSheetState();
}

class _ActivityFormSheetState extends ConsumerState<_ActivityFormSheet> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _durationController;

  bool _isScheduled = false;
  bool _isSaving = false;
  int _weekdayMask = 0;
  bool _isDailySchedule = true;
  TimeOfDay _targetTime = const TimeOfDay(hour: 7, minute: 0);

  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  bool get _isEditing => widget.activity != null;

  @override
  void initState() {
    super.initState();

    final activity = widget.activity;
    _nameController = TextEditingController(text: activity?.name ?? '');
    _descriptionController = TextEditingController(
      text: activity?.description ?? '',
    );
    _durationController = TextEditingController(
      text: activity?.targetDurationMinutes?.toString() ?? '30',
    );

    _isScheduled = activity?.weekdayMask != null;
    _weekdayMask = activity?.weekdayMask ?? 0;
    _isDailySchedule = activity?.weekdayMask == 127;

    final targetTime = activity?.targetTime;
    if (targetTime != null) {
      _targetTime = TimeOfDay.fromDateTime(targetTime);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  Future<void> _selectTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: _targetTime,
    );

    if (selected != null && mounted) {
      setState(() => _targetTime = selected);
    }
  }

  void _toggleWeekday(int index, bool selected) {
    final bit = 1 << index;

    setState(() {
      _weekdayMask = selected ? _weekdayMask | bit : _weekdayMask & ~bit;
    });
  }

  Future<void> _saveActivity() async {
    if (!_formKey.currentState!.validate()) return;

    if (_isScheduled && _weekdayMask == 0) {
      _showMessage('Select at least one day.');
      return;
    }

    final duration = int.tryParse(_durationController.text.trim());

    if (_isScheduled && (duration == null || duration <= 0)) {
      _showMessage('Enter a valid duration in minutes.');
      return;
    }

    final now = DateTime.now();
    final existing = widget.activity;

    final activity = Activity(
      id: existing?.id ?? 0,
      name: _nameController.text.trim(),
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      isActive: existing?.isActive ?? true,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
      weekdayMask: _isScheduled ? _weekdayMask : null,
      targetTime: _isScheduled
          ? DateTime(
              now.year,
              now.month,
              now.day,
              _targetTime.hour,
              _targetTime.minute,
            )
          : null,
      targetDurationMinutes: _isScheduled ? duration : null,
    );

    setState(() => _isSaving = true);

    final notifier = ref.read(activityNotifierProvider.notifier);
    final success = _isEditing
        ? await notifier.updateActivity(activity)
        : await notifier.createActivity(activity);

    if (!mounted) return;

    if (!success) {
      setState(() => _isSaving = false);
      _showMessage(
        'Could not ${_isEditing ? 'update' : 'create'} routine. Please try again.',
      );
      return;
    }

    // Refresh occurrence data after any edit because its schedule may have
    // changed. Pending occurrences from the old schedule still need to be
    // reconciled before schedule editing is considered complete.
    await ref.read(activityOccurrenceNotifierProvider.notifier).refresh();

    if (!mounted) return;

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_isEditing ? 'Routine updated.' : 'Routine created.'),
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.lg + bottomInset,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.divider,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  _isEditing ? 'Edit routine' : 'New routine',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.lg),
                TextFormField(
                  controller: _nameController,
                  autofocus: true,
                  enabled: !_isSaving,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Name',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter a routine name.'
                      : null,
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _descriptionController,
                  enabled: !_isSaving,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Description (optional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Schedule this routine'),
                  subtitle: const Text(
                    'Repeat on selected days with a target time and duration.',
                  ),
                  value: _isScheduled,
                  onChanged: _isSaving
                      ? null
                      : (value) => setState(() => _isScheduled = value),
                ),
                if (_isScheduled) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Schedule type',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(
                        value: true,
                        label: Text('Daily'),
                        icon: Icon(Icons.calendar_view_day),
                      ),
                      ButtonSegment(
                        value: false,
                        label: Text('Custom'),
                        icon: Icon(Icons.tune),
                      ),
                    ],
                    selected: {_isDailySchedule},
                    onSelectionChanged: _isSaving
                        ? null
                        : (selection) {
                            final isDaily = selection.first;
                            setState(() {
                              _isDailySchedule = isDaily;
                              _weekdayMask = isDaily ? 127 : 0;
                            });
                          },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Repeat on',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: List.generate(7, (index) {
                      final selected = (_weekdayMask & (1 << index)) != 0;

                      return FilterChip(
                        label: Text(_weekdays[index]),
                        selected: selected,
                        onSelected: _isSaving
                            ? null
                            : (value) => _toggleWeekday(index, value),
                      );
                    }),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Target time'),
                    subtitle: Text(_targetTime.format(context)),
                    trailing: const Icon(Icons.schedule),
                    onTap: _isSaving ? null : _selectTime,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextFormField(
                    controller: _durationController,
                    enabled: !_isSaving,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Target duration (minutes)',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (!_isScheduled) return null;

                      final minutes = int.tryParse(value?.trim() ?? '');

                      return minutes == null || minutes <= 0
                          ? 'Enter a duration greater than zero.'
                          : null;
                    },
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isSaving
                            ? null
                            : () => Navigator.of(context).pop(),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: FilledButton(
                        onPressed: _isSaving ? null : _saveActivity,
                        child: _isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(_isEditing ? 'Save changes' : 'Create'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
