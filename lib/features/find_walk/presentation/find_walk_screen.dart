import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../data/models/user_profile.dart';
import '../../../data/models/walk.dart';
import '../../../data/repositories/local_walk_repository.dart';
import '../../../shared/widgets/design_shell.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/walk_card.dart';
import '../../profile/presentation/profile_form_controls.dart';
import '../../walk_details/presentation/walk_details_screen.dart';

class FindWalkScreen extends StatefulWidget {
  final bool showMyProposals;

  const FindWalkScreen({
    super.key,
    this.showMyProposals = false,
  });

  @override
  State<FindWalkScreen> createState() => _FindWalkScreenState();
}

class _FindWalkScreenState extends State<FindWalkScreen> {
  DateTime? _date;
  TimeOfDay? _startTime;
  TimeOfDay? _finishTime;
  int? _duration;
  String? _goal;
  final Set<String> _interests = {};
  String? _gender;
  String? _ageInterval;
  String? _language;
  String? _pace;
  String? _meetingPoint;

  List<String> _filterLabels(
    BuildContext context, {
    required bool canFilterGoals,
    required bool canFilterInterests,
    required bool canFilterGender,
    required bool canFilterAge,
    required bool canFilterLanguage,
  }) {
    return [
      if (_date != null) DateFormat.MMMd().format(_date!),
      if (_startTime != null) 'Starts after ${_startTime!.format(context)}',
      if (_finishTime != null) 'Finishes after ${_finishTime!.format(context)}',
      if (_duration != null) '$_duration min',
      if (canFilterGoals && _goal != null) _goal!,
      if (canFilterInterests) ..._interests,
      if (canFilterGender && _gender != null) _gender!,
      if (canFilterAge && _ageInterval != null) _ageInterval!,
      if (canFilterLanguage && _language != null) _language!,
      if (_pace != null) _pace!,
      if (_meetingPoint != null) _meetingPoint!,
    ];
  }

  void _clearFilters() {
    setState(() {
      _date = null;
      _startTime = null;
      _finishTime = null;
      _duration = null;
      _goal = null;
      _interests.clear();
      _gender = null;
      _ageInterval = null;
      _language = null;
      _pace = null;
      _meetingPoint = null;
    });
  }

  bool _matchesInterest(
    LocalWalkRepository repository,
    Walk walk,
    String interest,
  ) {
    if (walk.interests.contains(interest)) return true;
    final creator = repository.profileById(walk.creatorUserId);
    return creator?.interestsVisible == true &&
        creator!.interests.contains(interest);
  }

  List<Walk> _applyClientFilters(
    LocalWalkRepository repository,
    List<Walk> walks,
  ) {
    final currentProfile = repository.currentProfile;
    final canFilterGender = currentProfile?.canUseGenderFilter ?? false;
    final canFilterAge = currentProfile?.canUseAgeFilter ?? false;
    final canFilterLanguage = currentProfile?.languagesVisible == true &&
        (currentProfile?.languages.isNotEmpty ?? false);
    final canFilterGoals = currentProfile?.walkingGoalsVisible == true &&
        (currentProfile?.walkingGoals.isNotEmpty ?? false);
    final canFilterInterests = currentProfile?.interestsVisible == true &&
        (currentProfile?.interests.isNotEmpty ?? false);
    final result = walks.where((walk) {
      if (_date != null) {
        final sameDate = walk.startTime.year == _date!.year &&
            walk.startTime.month == _date!.month &&
            walk.startTime.day == _date!.day;
        if (!sameDate) return false;
      }
      if (_startTime != null) {
        final selected = _startTime!.hour * 60 + _startTime!.minute;
        final walkStart = walk.startTime.hour * 60 + walk.startTime.minute;
        if (walkStart < selected) return false;
      }
      if (_finishTime != null) {
        final selected = _finishTime!.hour * 60 + _finishTime!.minute;
        final walkFinish = walk.endTime.hour * 60 + walk.endTime.minute;
        if (walkFinish < selected) return false;
      }
      if (_duration != null &&
          (_duration! < walk.acceptableDurationMin ||
              _duration! > walk.acceptableDurationMax)) {
        return false;
      }
      if (canFilterGoals && _goal != null) {
        final creator = repository.profileById(walk.creatorUserId);
        final matchesGoal = creator?.walkingGoalsVisible == true &&
            creator!.walkingGoals.contains(_goal);
        if (!matchesGoal) return false;
      }
      if (canFilterInterests &&
          _interests.isNotEmpty &&
          !_interests.any((interest) {
            return _matchesInterest(repository, walk, interest);
          })) {
        return false;
      }
      final creator = repository.profileById(walk.creatorUserId);
      if (canFilterGender && _gender != null) {
        final matchesGender = creator?.genderVisible == true &&
            creator!.gender == _gender;
        if (!matchesGender) return false;
      }
      if (canFilterAge && _ageInterval != null) {
        final matchesAge = creator?.dateOfBirthVisible == true &&
            creator!.ageVisibility != AgeVisibility.hidden &&
            creator.displayAge == _ageInterval;
        if (!matchesAge) return false;
      }
      if (canFilterLanguage && _language != null) {
        final matchesLanguage = creator?.languagesVisible == true &&
            creator!.languages.contains(_language);
        if (!matchesLanguage) return false;
      }
      if (_pace != null && walk.pace != _pace) return false;
      if (_meetingPoint != null && walk.meetingPoint != _meetingPoint) {
        return false;
      }
      return true;
    }).toList();
    result.sort((a, b) => a.startTime.compareTo(b.startTime));
    return result;
  }

  Future<void> _showFilters() async {
    final currentProfile = context.read<LocalWalkRepository>().currentProfile;
    final canFilterGender = currentProfile?.canUseGenderFilter ?? false;
    final canFilterAge = currentProfile?.canUseAgeFilter ?? false;
    final canFilterGoals = currentProfile?.walkingGoalsVisible == true &&
        (currentProfile?.walkingGoals.isNotEmpty ?? false);
    final canFilterInterests = currentProfile?.interestsVisible == true &&
        (currentProfile?.interests.isNotEmpty ?? false);
    final canFilterLanguage = currentProfile?.languagesVisible == true &&
        (currentProfile?.languages.isNotEmpty ?? false);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return _FilterSheet(
          date: _date,
          startTime: _startTime,
          finishTime: _finishTime,
          duration: _duration,
          goal: canFilterGoals ? _goal : null,
          interests: canFilterInterests ? _interests : const <String>{},
          gender: canFilterGender ? _gender : null,
          ageInterval: canFilterAge ? _ageInterval : null,
          language: canFilterLanguage ? _language : null,
          pace: _pace,
          meetingPoint: _meetingPoint,
          onClear: _clearFilters,
          onApply: ({
            required date,
            required startTime,
            required finishTime,
            required duration,
            required goal,
            required interests,
            required gender,
            required ageInterval,
            required language,
            required pace,
            required meetingPoint,
          }) {
            setState(() {
              _date = date;
              _startTime = startTime;
              _finishTime = finishTime;
              _duration = duration;
              _goal = canFilterGoals ? goal : null;
              _interests
                ..clear()
                ..addAll(canFilterInterests ? interests : const <String>{});
              _gender = canFilterGender ? gender : null;
              _ageInterval = canFilterAge ? ageInterval : null;
              _language = canFilterLanguage ? language : null;
              _pace = pace;
              _meetingPoint = meetingPoint;
            });
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final repository = context.watch<LocalWalkRepository>();
    final currentProfile = repository.currentProfile;
    final canFilterGoals = currentProfile?.walkingGoalsVisible == true &&
        (currentProfile?.walkingGoals.isNotEmpty ?? false);
    final canFilterInterests = currentProfile?.interestsVisible == true &&
        (currentProfile?.interests.isNotEmpty ?? false);
    final canFilterGender = currentProfile?.canUseGenderFilter ?? false;
    final canFilterAge = currentProfile?.canUseAgeFilter ?? false;
    final canFilterLanguage = currentProfile?.languagesVisible == true &&
        (currentProfile?.languages.isNotEmpty ?? false);
    final baseWalks = widget.showMyProposals
        ? repository.proposedByCurrentUser()
        : repository.openWalks(
            date: _date,
            earliestHour: _startTime?.hour,
            earliestMinute: _startTime?.minute,
            earliestFinishHour: _finishTime?.hour,
            earliestFinishMinute: _finishTime?.minute,
            durationMinutes: _duration,
            meetingPoint: _meetingPoint,
            pace: _pace,
            goal: canFilterGoals ? _goal : null,
          );
    final walks = _applyClientFilters(repository, baseWalks);
    final filterLabels = _filterLabels(
      context,
      canFilterGoals: canFilterGoals,
      canFilterInterests: canFilterInterests,
      canFilterGender: canFilterGender,
      canFilterAge: canFilterAge,
      canFilterLanguage: canFilterLanguage,
    );
    final filtersActive = filterLabels.isNotEmpty;

    return Scaffold(
      body: DesignShell(
        padding: EdgeInsets.zero,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            ModernHeader(
              title: 'Find a Walk',
              subtitle: widget.showMyProposals
                  ? 'Filtered to your open proposals.'
                  : 'Match with open walk opportunities and request to join.',
              showNotificationAction: true,
              trailing: IconButton(
                onPressed: _showFilters,
                tooltip: 'Filters',
                icon: _HeaderFilterIcon(active: filtersActive),
              ),
              child: _FindHeroSummary(
                count: walks.length,
                filtersActive: filtersActive,
                myProposals: widget.showMyProposals,
              ),
            ),
            Transform.translate(
              offset: const Offset(0, -8),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 132),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (filterLabels.isNotEmpty) ...[
                      _ActiveFilterBar(
                        labels: filterLabels,
                        onClear: _clearFilters,
                      ),
                      const SizedBox(height: 14),
                    ],
                    SectionHeader(
                      icon: Icons.directions_walk,
                      title: widget.showMyProposals
                          ? 'My Proposed Walks'
                          : 'Matching Walk Opportunities',
                      subtitle: '${walks.length} available',
                    ),
                    const SizedBox(height: 12),
                    if (walks.isEmpty)
                      EmptyState(
                        icon: widget.showMyProposals
                            ? Icons.add_location_alt_outlined
                            : Icons.search_off,
                        title: widget.showMyProposals
                            ? 'No open proposals'
                            : 'No matching walks',
                        message: widget.showMyProposals
                            ? 'Propose a new walk to see it here.'
                            : 'Change filters or propose a new walk.',
                      ),
                    ...walks.map(
                      (walk) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: WalkCard(
                          walk: walk,
                          actionLabel: widget.showMyProposals
                              ? 'Manage Proposal'
                              : 'Request to Join',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    WalkDetailsScreen(walkId: walk.id),
                              ),
                            );
                          },
                        ),
                      ),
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

class _HeaderFilterIcon extends StatelessWidget {
  final bool active;

  const _HeaderFilterIcon({required this.active});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: active ? AppColors.secondary : Colors.white.withValues(alpha: .14),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: active
                  ? AppColors.secondary
                  : Colors.white.withValues(alpha: .28),
            ),
          ),
          child: Icon(
            Icons.tune,
            color: active ? AppColors.text : Colors.white,
            size: 21,
          ),
        ),
        if (active)
          Positioned(
            right: -2,
            top: -2,
            child: Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primary, width: 2),
              ),
            ),
          ),
      ],
    );
  }
}

class _FindHeroSummary extends StatelessWidget {
  final int count;
  final bool filtersActive;
  final bool myProposals;

  const _FindHeroSummary({
    required this.count,
    required this.filtersActive,
    required this.myProposals,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _HeroMetric(
            label: myProposals ? 'MY PROPOSALS' : 'AVAILABLE',
            value: '$count',
            icon: myProposals
                ? Icons.add_location_alt_outlined
                : Icons.directions_walk,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _HeroMetric(
            label: 'FILTERS',
            value: filtersActive ? 'ON' : 'OFF',
            icon: Icons.tune,
            highlighted: filtersActive,
          ),
        ),
      ],
    );
  }
}

class _HeroMetric extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final bool highlighted;

  const _HeroMetric({
    required this.label,
    required this.value,
    required this.icon,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: highlighted
            ? AppColors.secondary
            : Colors.white.withValues(alpha: .14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: highlighted
              ? AppColors.secondary
              : Colors.white.withValues(alpha: .24),
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: highlighted ? AppColors.text : Colors.white,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: highlighted
                        ? AppColors.text.withValues(alpha: .70)
                        : Colors.white.withValues(alpha: .78),
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: highlighted ? AppColors.text : Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveFilterBar extends StatelessWidget {
  final List<String> labels;
  final VoidCallback onClear;

  const _ActiveFilterBar({
    required this.labels,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return DesignCard(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.filter_alt_outlined, color: AppColors.primary),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Active Filters',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
              TextButton(
                onPressed: onClear,
                child: const Text('Clear'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: labels.map((label) {
              return Chip(
                label: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                ),
                avatar: const Icon(Icons.check, size: 16),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _FilterSheet extends StatefulWidget {
  final DateTime? date;
  final TimeOfDay? startTime;
  final TimeOfDay? finishTime;
  final int? duration;
  final String? goal;
  final Set<String> interests;
  final String? gender;
  final String? ageInterval;
  final String? language;
  final String? pace;
  final String? meetingPoint;
  final VoidCallback onClear;
  final void Function({
    required DateTime? date,
    required TimeOfDay? startTime,
    required TimeOfDay? finishTime,
    required int? duration,
    required String? goal,
    required Set<String> interests,
    required String? gender,
    required String? ageInterval,
    required String? language,
    required String? pace,
    required String? meetingPoint,
  }) onApply;

  const _FilterSheet({
    required this.date,
    required this.startTime,
    required this.finishTime,
    required this.duration,
    required this.goal,
    required this.interests,
    required this.gender,
    required this.ageInterval,
    required this.language,
    required this.pace,
    required this.meetingPoint,
    required this.onClear,
    required this.onApply,
  });

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  DateTime? _date;
  TimeOfDay? _startTime;
  TimeOfDay? _finishTime;
  int? _duration;
  String? _goal;
  final Set<String> _interests = {};
  String? _gender;
  String? _ageInterval;
  String? _language;
  String? _pace;
  String? _meetingPoint;
  String _interestQuery = '';

  @override
  void initState() {
    super.initState();
    _date = widget.date;
    _startTime = widget.startTime;
    _finishTime = widget.finishTime;
    _duration = widget.duration;
    _goal = widget.goal;
    _interests.addAll(widget.interests);
    _gender = widget.gender;
    _ageInterval = widget.ageInterval;
    _language = widget.language;
    _pace = widget.pace;
    _meetingPoint = widget.meetingPoint;
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
      initialDate: _date ?? DateTime(now.year, now.month, now.day),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickStartTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _startTime ?? TimeOfDay.now(),
    );
    if (picked != null) setState(() => _startTime = picked);
  }

  Future<void> _pickFinishTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _finishTime ?? TimeOfDay.now(),
    );
    if (picked != null) setState(() => _finishTime = picked);
  }

  void _clear() {
    setState(() {
      _date = null;
      _startTime = null;
      _finishTime = null;
      _duration = null;
      _goal = null;
      _interests.clear();
      _gender = null;
      _ageInterval = null;
      _language = null;
      _pace = null;
      _meetingPoint = null;
      _interestQuery = '';
    });
    widget.onClear();
  }

  void _apply() {
    widget.onApply(
      date: _date,
      startTime: _startTime,
      finishTime: _finishTime,
      duration: _duration,
      goal: _goal,
      interests: _interests,
      gender: _gender,
      ageInterval: _ageInterval,
      language: _language,
      pace: _pace,
      meetingPoint: _meetingPoint,
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final repository = context.watch<LocalWalkRepository>();
    final currentProfile = repository.currentProfile;
    final canFilterGender = currentProfile?.canUseGenderFilter ?? false;
    final canFilterAge = currentProfile?.canUseAgeFilter ?? false;
    final canFilterGoals = currentProfile?.walkingGoalsVisible == true &&
        (currentProfile?.walkingGoals.isNotEmpty ?? false);
    final canFilterInterests = currentProfile?.interestsVisible == true &&
        (currentProfile?.interests.isNotEmpty ?? false);
    final canFilterLanguage = currentProfile?.languagesVisible == true &&
        (currentProfile?.languages.isNotEmpty ?? false);
    final languageOptions = {
      ...AppConstants.languages.where((item) => item != 'Other...'),
      ...repository.profiles
          .where((profile) => profile.languagesVisible)
          .expand((profile) => profile.languages)
          .where((item) => item != 'Other...'),
    }.toList()
      ..sort();
    final ageIntervalOptions = repository.profiles
        .where(
          (profile) =>
              profile.dateOfBirthVisible &&
              profile.ageVisibility != AgeVisibility.hidden,
        )
        .map((profile) => profile.displayAge)
        .where((item) => item != 'Hidden')
        .toSet()
        .toList()
      ..sort();
    final selectedAgeInterval =
        ageIntervalOptions.contains(_ageInterval) ? _ageInterval : null;
    final selectedLanguage =
        languageOptions.contains(_language) ? _language : null;

    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: 16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: ListView(
        shrinkWrap: true,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Filters',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_month_outlined),
              label: Text(
                _date == null ? 'Date' : DateFormat.yMMMd().format(_date!),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _pickStartTime,
              icon: const Icon(Icons.schedule),
              label: Text(
                _startTime == null
                    ? 'Earliest Start Time'
                    : _startTime!.format(context),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _pickFinishTime,
              icon: const Icon(Icons.schedule_outlined),
              label: Text(
                _finishTime == null
                    ? 'Earliest Finish Time'
                    : _finishTime!.format(context),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            isExpanded: true,
            value: _duration,
            decoration: const InputDecoration(
              labelText: 'Duration',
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
            onChanged: (value) => setState(() => _duration = value),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            value: canFilterGoals ? _goal : null,
            decoration: const InputDecoration(
              labelText: 'Walking Goal',
              prefixIcon: Icon(Icons.flag_outlined),
            ),
            hint: Text(
              canFilterGoals
                  ? 'All walking goals'
                  : 'Walking goal filter unavailable',
            ),
            items: AppConstants.goals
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
            onChanged: canFilterGoals
                ? (value) => setState(() => _goal = value)
                : null,
          ),
          if (!canFilterGoals) ...[
            const SizedBox(height: 6),
            const Text(
              'Share your walking goals first to use this filter.',
              style: TextStyle(color: AppColors.mutedText, fontSize: 12),
            ),
          ],
          const SizedBox(height: 12),
          if (canFilterInterests)
            InterestCategorySelector(
              selected: _interests,
              query: _interestQuery,
              onQueryChanged: (value) => setState(() => _interestQuery = value),
              onChanged: (interest, selected) {
                setState(() {
                  if (selected) {
                    _interests.add(interest);
                  } else {
                    _interests.remove(interest);
                  }
                });
              },
            )
          else ...[
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: null,
                icon: const Icon(Icons.favorite_border),
                label: const Text('Interest filter unavailable'),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Share your interests first to use this filter.',
              style: TextStyle(color: AppColors.mutedText, fontSize: 12),
            ),
          ],
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            value: canFilterGender ? _gender : null,
            decoration: const InputDecoration(
              labelText: 'Gender',
              prefixIcon: Icon(Icons.wc_outlined),
            ),
            hint: Text(
              canFilterGender
                  ? 'All genders'
                  : 'Gender filter unavailable',
            ),
            items: [
              const DropdownMenuItem<String>(
                value: null,
                child: Text('All genders'),
              ),
              if (canFilterGender)
                ...AppConstants.genders
                    .where((item) => item != 'Prefer not to say')
                    .map(
                      (item) => DropdownMenuItem(
                        value: item,
                        child: Text(item),
                      ),
                    ),
            ],
            onChanged: canFilterGender
                ? (value) => setState(() => _gender = value)
                : null,
          ),
          if (!canFilterGender) ...[
            const SizedBox(height: 6),
            const Text(
              'Share your own gender first to use this filter.',
              style: TextStyle(color: AppColors.mutedText, fontSize: 12),
            ),
          ],
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            value: canFilterAge ? selectedAgeInterval : null,
            decoration: const InputDecoration(
              labelText: 'Age interval',
              prefixIcon: Icon(Icons.timeline_outlined),
            ),
            items: [
              const DropdownMenuItem<String>(
                value: null,
                child: Text('All age intervals'),
              ),
              if (canFilterAge)
                ...ageIntervalOptions.map(
                  (item) => DropdownMenuItem(
                    value: item,
                    child: Text(item),
                  ),
                ),
            ],
            onChanged: canFilterAge
                ? (value) => setState(() => _ageInterval = value)
                : null,
          ),
          if (!canFilterAge) ...[
            const SizedBox(height: 6),
            const Text(
              'Share your own age display first to use this filter.',
              style: TextStyle(color: AppColors.mutedText, fontSize: 12),
            ),
          ],
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            value: canFilterLanguage ? selectedLanguage : null,
            decoration: const InputDecoration(
              labelText: 'Language',
              prefixIcon: Icon(Icons.language_outlined),
            ),
            items: [
              const DropdownMenuItem<String>(
                value: null,
                child: Text('All languages'),
              ),
              ...languageOptions.map(
                (item) => DropdownMenuItem(
                  value: item,
                  child: Text(item),
                ),
              ),
            ],
            onChanged: canFilterLanguage
                ? (value) => setState(() => _language = value)
                : null,
          ),
          if (!canFilterLanguage) ...[
            const SizedBox(height: 6),
            const Text(
              'Share your languages first to use this filter.',
              style: TextStyle(color: AppColors.mutedText, fontSize: 12),
            ),
          ],
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            value: _pace,
            decoration: const InputDecoration(
              labelText: 'Pace',
              prefixIcon: Icon(Icons.speed_outlined),
            ),
            items: AppConstants.paces
                .map(
                  (item) => DropdownMenuItem(
                    value: item,
                    child: Text(item),
                  ),
                )
                .toList(),
            onChanged: (value) => setState(() => _pace = value),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            value: _meetingPoint,
            decoration: const InputDecoration(
              labelText: 'Meeting Point',
              prefixIcon: Icon(Icons.location_on_outlined),
            ),
            items: AppConstants.meetingPoints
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
            onChanged: (value) => setState(() => _meetingPoint = value),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _clear,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Clear'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _apply,
                  icon: const Icon(Icons.check),
                  label: const Text('Apply'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
