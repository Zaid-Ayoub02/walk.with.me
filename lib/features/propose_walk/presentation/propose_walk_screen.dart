import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../data/repositories/local_walk_repository.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/design_shell.dart';
import '../../../shared/widgets/track_map_preview.dart';
import '../../../shared/widgets/walk_card.dart';

class ProposeWalkScreen extends StatefulWidget {
  final VoidCallback? onOpenMyProposals;

  const ProposeWalkScreen({
    super.key,
    this.onOpenMyProposals,
  });

  @override
  State<ProposeWalkScreen> createState() => _ProposeWalkScreenState();
}

class _ProposeWalkScreenState extends State<ProposeWalkScreen> {
  DateTime _date = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _earliestStart = const TimeOfDay(hour: 10, minute: 0);
  TimeOfDay _latestFinish = const TimeOfDay(hour: 11, minute: 0);
  int _preferredDuration = 30;
  int _acceptableMin = 15;
  int _acceptableMax = 45;
  String _meetingPoint = AppConstants.meetingPoints.first;
  String _groupType = AppConstants.groupTypes.first;
  int _groupLimit = AppConstants.groupParticipantOptions.first;
  String _pace = AppConstants.paces[1];
  String _visibilityAudience = AppConstants.walkVisibilityAudiences.first;
  bool _showVisibilityLimit = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final repository = context.read<LocalWalkRepository>();
    _meetingPoint = repository.config.meetingPoints.first;
    _pace = repository.config.paces[1];
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDate: _date,
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickEarliestStart() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _earliestStart,
    );
    if (picked != null) {
      setState(() {
        _earliestStart = picked;

        final now = DateTime.now();
        final startDateTime =
            DateTime(now.year, now.month, now.day, picked.hour, picked.minute);
        final finishDateTime = startDateTime.add(const Duration(minutes: 30));
        _latestFinish = TimeOfDay.fromDateTime(finishDateTime);
      });
    }
  }

  Future<void> _pickLatestFinish() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _latestFinish,
    );
    if (picked != null) setState(() => _latestFinish = picked);
  }

  DateTime get _earliestStartTime => DateTime(
        _date.year,
        _date.month,
        _date.day,
        _earliestStart.hour,
        _earliestStart.minute,
      );

  DateTime get _latestFinishTime => DateTime(
        _date.year,
        _date.month,
        _date.day,
        _latestFinish.hour,
        _latestFinish.minute,
      );

  String _dateLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selected = DateTime(date.year, date.month, date.day);
    if (selected == today) return 'Today, ${DateFormat.MMMd().format(date)}';
    if (selected == today.add(const Duration(days: 1))) {
      return 'Tomorrow, ${DateFormat.MMMd().format(date)}';
    }
    return DateFormat.EEEE().add_MMMd().format(date);
  }

  List<int> get _maxDurationOptions {
    return AppConstants.durationOptions
        .where((value) => value >= _acceptableMin)
        .toList();
  }

  int get _maxParticipants => _groupType == 'Group' ? _groupLimit : 2;

  Future<void> _save() async {
    final earliest = _earliestStartTime;
    final latest = _latestFinishTime;
    if (!latest.isAfter(earliest)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Latest finish time must be after earliest start time.'),
        ),
      );
      return;
    }
    if (_acceptableMin > _acceptableMax) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Acceptable duration range is not valid.'),
        ),
      );
      return;
    }
    if (latest.difference(earliest) >
        const Duration(minutes: AppConstants.walkMaxDurationMinutes)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Walk time can be at most 2 hours.'),
        ),
      );
      return;
    }

    final confirmed = await _reviewWalk(earliest: earliest, latest: latest);
    if (confirmed != true) return;

    setState(() => _saving = true);
    try {
      await context.read<LocalWalkRepository>().proposeWalk(
            earliestStartTime: earliest,
            latestFinishTime: latest,
            preferredDurationMinutes: _preferredDuration,
            acceptableDurationMin: _acceptableMin,
            acceptableDurationMax: _acceptableMax,
            meetingPoint: _meetingPoint,
            groupType: _groupType,
            pace: _pace,
            visibilityAudience: _visibilityAudience,
            maxParticipants: _maxParticipants,
          );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Walk proposal published')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
    if (mounted) setState(() => _saving = false);
  }

  Future<bool?> _reviewWalk({
    required DateTime earliest,
    required DateTime latest,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Review Walk Proposal'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ReviewLine(
                label: 'Availability',
                value:
                    '${_dateLabel(earliest)}  ${DateFormat.jm().format(earliest)}-${DateFormat.jm().format(latest)}',
              ),
              _ReviewLine(
                label: 'Preferred duration',
                value: '$_preferredDuration minutes',
              ),
              _ReviewLine(
                label: 'Duration range',
                value: '$_acceptableMin-$_acceptableMax minutes',
              ),
              _ReviewLine(label: 'Meeting point', value: _meetingPoint),
              _ReviewLine(label: 'Walk type', value: _groupType),
              _ReviewLine(
                label: 'Participant limit',
                value: '$_maxParticipants people',
              ),
              _ReviewLine(label: 'Pace', value: _pace),
              _ReviewLine(label: 'Audience', value: _visibilityAudience),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Back'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Publish Proposal'),
          ),
        ],
      ),
    );
  }

  void _showMap(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => TrackMapDialog(
        meetingPoint: _meetingPoint,
        mapAssetPath: AppConstants.mapAssetForMeetingPoint(_meetingPoint),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repository = context.watch<LocalWalkRepository>();
    final proposedWalks = repository.proposedByCurrentUser();

    return Scaffold(
      body: DesignShell(
        padding: EdgeInsets.zero,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const ModernHeader(
              title: 'Propose a Walk',
              subtitle: 'Share availability and review before publishing.',
              showNotificationAction: true,
            ),
            Transform.translate(
              offset: const Offset(0, -24),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 132),
                child: Column(
                  children: [
                    SectionCard(
                      title: 'Availability',
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _pickDate,
                            icon: const Icon(Icons.calendar_month_outlined),
                            label: Text(_dateLabel(_date)),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _pickEarliestStart,
                            icon: const Icon(Icons.schedule),
                            label: Text(
                              'Earliest Start Time: ${_earliestStart.format(context)}',
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _pickLatestFinish,
                            icon: const Icon(Icons.schedule_outlined),
                            label: Text(
                              'Latest Finish Time: ${_latestFinish.format(context)}',
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<int>(
                          isExpanded: true,
                          value: _preferredDuration,
                          decoration: const InputDecoration(
                            labelText: 'Preferred Duration',
                            prefixIcon: Icon(Icons.timer_outlined),
                          ),
                          items: AppConstants.durationOptions
                              .map(
                                (value) => DropdownMenuItem(
                                  value: value,
                                  child: Text('$value minutes'),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _preferredDuration = value);
                            }
                          },
                        ),
                        const SizedBox(height: 10),
                        Padding(
                          padding: const EdgeInsets.only(left: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Acceptable range',
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: DropdownButtonFormField<int>(
                                      isExpanded: true,
                                      value: _acceptableMin,
                                      decoration: const InputDecoration(
                                        labelText: 'Min',
                                        prefixIcon:
                                            Icon(Icons.timelapse_outlined),
                                      ),
                                      items: AppConstants.durationOptions
                                          .map(
                                            (value) => DropdownMenuItem(
                                              value: value,
                                              child: Text('$value min'),
                                            ),
                                          )
                                          .toList(),
                                      onChanged: (value) {
                                        if (value != null) {
                                          setState(() {
                                            _acceptableMin = value;
                                            if (_acceptableMax < value) {
                                              _acceptableMax = value;
                                            }
                                          });
                                        }
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: DropdownButtonFormField<int>(
                                      isExpanded: true,
                                      value: _acceptableMax,
                                      decoration: const InputDecoration(
                                        labelText: 'Max',
                                        prefixIcon: Icon(Icons.timelapse),
                                      ),
                                      items: _maxDurationOptions
                                          .map(
                                            (value) => DropdownMenuItem(
                                              value: value,
                                              child: Text('$value min'),
                                            ),
                                          )
                                          .toList(),
                                      onChanged: (value) {
                                        if (value != null) {
                                          setState(() => _acceptableMax = value);
                                        }
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SectionCard(
                      title: 'Walk Details',
                      children: [
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          value: _meetingPoint,
                          decoration: const InputDecoration(
                            labelText: 'Meeting Point',
                            prefixIcon: Icon(Icons.location_on_outlined),
                          ),
                          items: repository.config.meetingPoints
                              .map(
                                (item) => DropdownMenuItem(
                                  value: item,
                                  child: Text(
                                    item,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _meetingPoint = value);
                            }
                          },
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => _showMap(context),
                            icon: const Icon(Icons.map_outlined),
                            label: const Text('View Map'),
                          ),
                        ),
                        const SizedBox(height: 14),
                        SegmentedButton<String>(
                          segments: AppConstants.groupTypes
                              .map(
                                (item) => ButtonSegment(
                                  value: item,
                                  label: Text(
                                    item,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  icon: Icon(
                                    item == 'Group'
                                        ? Icons.groups_outlined
                                        : Icons.person_outline,
                                  ),
                                ),
                              )
                              .toList(),
                          selected: {_groupType},
                          onSelectionChanged: (value) {
                            setState(() => _groupType = value.first);
                          },
                        ),
                        if (_groupType == 'Group') ...[
                          const SizedBox(height: 14),
                          DropdownButtonFormField<int>(
                            isExpanded: true,
                            value: _groupLimit,
                            decoration: const InputDecoration(
                              labelText: 'Group participant limit',
                              prefixIcon: Icon(Icons.group_add_outlined),
                            ),
                            items: AppConstants.groupParticipantOptions
                                .map(
                                  (value) => DropdownMenuItem(
                                    value: value,
                                    child: Text('$value people'),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _groupLimit = value);
                              }
                            },
                          ),
                        ],
                        const SizedBox(height: 14),
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          value: _pace,
                          decoration: const InputDecoration(
                            labelText: 'Pace',
                            prefixIcon: Icon(Icons.speed_outlined),
                          ),
                          items: repository.config.paces
                              .map(
                                (item) => DropdownMenuItem(
                                  value: item,
                                  child: Text(item),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value != null) setState(() => _pace = value);
                          },
                        ),
                      ],
                    ),
                    SectionCard(
                      title: 'Who Can See This Walk?',
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => setState(
                              () => _showVisibilityLimit = !_showVisibilityLimit,
                            ),
                            icon: const Icon(Icons.visibility_outlined),
                            label: Text(
                              _showVisibilityLimit
                                  ? 'Hide audience options'
                                  : 'Change audience',
                            ),
                          ),
                        ),
                        if (_showVisibilityLimit) ...[
                          const SizedBox(height: 14),
                          DropdownButtonFormField<String>(
                            isExpanded: true,
                            value: _visibilityAudience,
                            decoration: const InputDecoration(
                              labelText: 'Who can see this walk?',
                              prefixIcon: Icon(Icons.groups_outlined),
                            ),
                            items: AppConstants.walkVisibilityAudiences
                                .map(
                                  (item) => DropdownMenuItem(
                                    value: item,
                                    child: Text(item),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _visibilityAudience = value);
                              }
                            },
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    AppButton(
                      text: 'Review Proposal',
                      icon: Icons.add_location_alt_outlined,
                      loading: _saving,
                      onPressed: _save,
                    ),
                    const SizedBox(height: 18),
                    SectionCard(
                      title: 'My Proposed Walks',
                      children: proposedWalks.isEmpty
                          ? const [
                              Text('No open proposals yet.'),
                            ]
                          : proposedWalks
                              .map(
                                (walk) => Padding(
                                  padding: const EdgeInsets.only(bottom: 14),
                                  child: WalkCard(
                                    walk: walk,
                                    actionLabel: 'Manage Proposal',
                                    onTap: widget.onOpenMyProposals,
                                  ),
                                ),
                              )
                              .toList(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReviewLine extends StatelessWidget {
  final String label;
  final String value;

  const _ReviewLine({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 132,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
