import 'package:flutter/material.dart';
import 'dart:async';

import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/validators.dart';
import '../../../data/models/user_profile.dart';
import '../../../data/models/walk.dart';
import '../../../data/models/walk_message.dart';
import '../../../data/models/walk_status.dart';
import '../../../data/repositories/local_walk_repository.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/design_shell.dart';
import '../../../shared/widgets/track_map_preview.dart';
import '../../profile/presentation/public_profile_screen.dart';

class WalkDetailsScreen extends StatefulWidget {
  final String walkId;

  const WalkDetailsScreen({
    super.key,
    required this.walkId,
  });

  @override
  State<WalkDetailsScreen> createState() => _WalkDetailsScreenState();
}

class _WalkDetailsScreenState extends State<WalkDetailsScreen> {
  final _message = TextEditingController();
  bool _ratingPromptShown = false;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _sendMessage(LocalWalkRepository repository) async {
    final text = _message.text.trim();
    if (text.isEmpty) return;

    if (Validators.containsBadWords(text)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Message contains restricted language and will not be sent.',
          ),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    try {
      await repository.addMessage(widget.walkId, text);
      _message.clear();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final repository = context.watch<LocalWalkRepository>();
    final walk = repository.maybeWalkById(widget.walkId);
    if (walk == null) {
      return Scaffold(
        body: DesignShell(
          padding: EdgeInsets.zero,
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              ModernHeader(
                title: 'Walk Details',
                subtitle: 'This walk is no longer available.',
                showNotificationAction: true,
                trailing: IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                ),
              ),
              Transform.translate(
                offset: const Offset(0, -24),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 34),
                  child: SectionCard(
                    title: 'Unavailable',
                    children: [
                      Center(
                        child: IconBadge(
                          icon: Icons.event_busy_outlined,
                          color: AppColors.primary,
                          backgroundColor: AppColors.primarySoft,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Walk unavailable',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w900,
                            ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.arrow_back),
                          label: const Text('Back'),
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
    final creator = repository.profileById(walk.creatorUserId);
    final messages = repository.messagesForWalk(walk.id);
    final pendingRatingProfiles = _pendingRatingProfiles(walk, repository);

    if (walk.status != WalkStatus.completed) {
      _ratingPromptShown = false;
    }
    if (walk.status == WalkStatus.completed &&
        walk.includesUser(LocalWalkRepository.currentUserId) &&
        pendingRatingProfiles.isNotEmpty &&
        !_ratingPromptShown) {
      _ratingPromptShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _showRatingPrompt(
          context,
          repository,
          walk,
          pendingRatingProfiles,
        );
      });
    }

    return Scaffold(
      body: DesignShell(
        padding: EdgeInsets.zero,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            _Header(walk: walk),
            Transform.translate(
              offset: const Offset(0, -24),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 34),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _DetailsCard(walk: walk),
                    if (creator != null) ...[
                      DesignCard(
                        padding: EdgeInsets.zero,
                        child: ListTile(
                          leading: const Icon(Icons.person_outline),
                          title: const Text('Host'),
                          subtitle: Text(creator.publicDisplayName),
                          trailing: creator.profileHidden
                              ? null
                              : const Icon(Icons.chevron_right),
                          onTap: creator.profileHidden
                              ? null
                              : () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => PublicProfileScreen(
                                        userId: creator.id,
                                      ),
                                    ),
                                  );
                                },
                        ),
                      ),
                    ],
                    _ParticipantsCard(walk: walk, repository: repository),
                    if (walk.status == WalkStatus.active &&
                        walk.includesUser(LocalWalkRepository.currentUserId))
                      _ActiveWalkTimer(walk: walk, repository: repository),
                    _ActionPanel(walk: walk, repository: repository),
                    if ((walk.status == WalkStatus.scheduled ||
                            walk.status == WalkStatus.active) &&
                        walk.includesUser(LocalWalkRepository.currentUserId))
                      _CoordinationCard(
                        walk: walk,
                        messages: messages,
                        repository: repository,
                        controller: _message,
                        onSend: () => _sendMessage(repository),
                      ),
                    if (walk.status == WalkStatus.completed &&
                        walk.includesUser(LocalWalkRepository.currentUserId))
                      _CompletedMetrics(walk: walk, repository: repository),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<UserProfile> _pendingRatingProfiles(
    Walk walk,
    LocalWalkRepository repository,
  ) {
    if (walk.status != WalkStatus.completed) return const [];
    return walk.participantIds
        .where((id) => id != LocalWalkRepository.currentUserId)
        .where((id) => !repository.isBlocked(id))
        .where((id) => !repository.hasRated(walk.id, id))
        .map(repository.profileById)
        .whereType<UserProfile>()
        .toList();
  }

  Future<void> _showRatingPrompt(
    BuildContext context,
    LocalWalkRepository repository,
    Walk walk,
    List<UserProfile> profiles,
  ) async {
    final selections = {
      for (final profile in profiles) profile.id: <String>{},
    };
    final submitted = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('Rate Participants'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Choose positive notes for each participant.',
                    style: TextStyle(color: AppColors.mutedText),
                  ),
                  const SizedBox(height: 12),
                  ...profiles.map((profile) {
                    final selected = selections[profile.id]!;
                    return Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.publicDisplayName,
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children:
                                AppConstants.positiveRatingTags.map((tag) {
                              return FilterChip(
                                label: Text(tag),
                                selected: selected.contains(tag),
                                onSelected: (value) {
                                  setDialogState(() {
                                    if (value) {
                                      selected.add(tag);
                                    } else {
                                      selected.remove(tag);
                                    }
                                  });
                                },
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Later'),
              ),
              FilledButton(
                onPressed: selections.values.every((tags) => tags.isEmpty)
                    ? null
                    : () => Navigator.pop(context, true),
                child: const Text('Save Ratings'),
              ),
            ],
          ),
        );
      },
    );
    if (submitted != true) {
      return;
    }
    try {
      var savedCount = 0;
      for (final profile in profiles) {
        final selected = selections[profile.id]!;
        if (selected.isEmpty) continue;
        await repository.rateParticipant(
          walkId: walk.id,
          ratedUserId: profile.id,
          tags: selected.toList(),
        );
        savedCount++;
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            savedCount == 1
                ? '1 positive rating saved'
                : '$savedCount positive ratings saved',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }
}

class _Header extends StatelessWidget {
  final Walk walk;

  const _Header({required this.walk});

  @override
  Widget build(BuildContext context) {
    return ModernHeader(
      title: walk.displayTitle,
      subtitle: walk.status.label,
      showNotificationAction: true,
      trailing: IconButton(
        onPressed: () => Navigator.pop(context),
        icon: const Icon(Icons.arrow_back, color: Colors.white),
      ),
    );
  }
}

class _DetailsCard extends StatelessWidget {
  final Walk walk;

  const _DetailsCard({required this.walk});

  void _showMap(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => TrackMapDialog(
        meetingPoint: walk.meetingPoint,
        mapAssetPath: AppConstants.mapAssetForMeetingPoint(walk.meetingPoint),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Proposal Details',
      children: [
        _InfoTile(
          icon: Icons.schedule,
          label: 'Availability',
          value: walk.availabilityLabel,
        ),
        _InfoTile(
          icon: Icons.timer_outlined,
          label: 'Duration',
          value: walk.durationLabel,
        ),
        _InfoTile(
          icon: Icons.location_on_outlined,
          label: 'Meeting Point',
          value: walk.meetingPoint,
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => _showMap(context),
            icon: const Icon(Icons.map_outlined),
            label: const Text('View Map'),
          ),
        ),
        _InfoTile(
          icon: Icons.speed_outlined,
          label: 'Pace',
          value: walk.pace,
        ),
        _InfoTile(
          icon: walk.groupType == 'Group'
              ? Icons.groups_outlined
              : Icons.person_outline,
          label: 'Walk Type',
          value: walk.groupType,
        ),
        _InfoTile(
          icon: Icons.group_add_outlined,
          label: 'Participants',
          value: '${walk.participantIds.length}/${walk.maxParticipants}',
        ),
      ],
    );
  }
}

class _ParticipantsCard extends StatelessWidget {
  final Walk walk;
  final LocalWalkRepository repository;

  const _ParticipantsCard({
    required this.walk,
    required this.repository,
  });

  Future<void> _block(BuildContext context, UserProfile profile) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Block participant'),
        content: Text(
          '${profile.publicDisplayName} will disappear from your walks. They will not be notified.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Block'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await repository.blockParticipant(profile.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Participant blocked privately')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  Future<void> _report(BuildContext context, UserProfile profile) async {
    var reason = AppConstants.reportReasons.first;
    final otherController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final submitted = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('Report concern'),
            content: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    value: reason,
                    decoration: const InputDecoration(
                      labelText: 'Reason',
                      prefixIcon: Icon(Icons.flag_outlined),
                    ),
                    items: AppConstants.reportReasons
                        .map(
                          (item) => DropdownMenuItem(
                            value: item,
                            child: Text(item),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => reason = value);
                      }
                    },
                  ),
                  if (reason == 'Other concern') ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: otherController,
                      decoration: const InputDecoration(
                        labelText: 'Describe the concern',
                        prefixIcon: Icon(Icons.edit_note_outlined),
                      ),
                      validator: (value) {
                        if (reason == 'Other concern' &&
                            (value == null || value.trim().isEmpty)) {
                          return 'Please write the other concern.';
                        }
                        return null;
                      },
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  if (!formKey.currentState!.validate()) return;
                  Navigator.pop(context, true);
                },
                child: const Text('Send'),
              ),
            ],
          ),
        );
      },
    );
    if (submitted != true) {
      otherController.dispose();
      return;
    }
    final reportReason = reason == 'Other concern'
        ? 'Other concern: ${otherController.text.trim()}'
        : reason;
    otherController.dispose();
    try {
      await repository.reportParticipant(
        walkId: walk.id,
        userId: profile.id,
        reason: reportReason,
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Report submitted')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  Future<void> _approveJoinRequest(
    BuildContext context,
    UserProfile profile,
  ) async {
    try {
      await repository.approveJoinRequestFor(walk.id, profile.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${profile.publicDisplayName} approved for this walk'),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  Future<void> _rejectJoinRequest(
    BuildContext context,
    UserProfile profile,
  ) async {
    try {
      await repository.rejectJoinRequestFor(walk.id, profile.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${profile.publicDisplayName} request rejected'),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final canSeeParticipants =
        walk.includesUser(LocalWalkRepository.currentUserId) ||
        walk.status == WalkStatus.completed ||
        walk.status == WalkStatus.cancelled;
    if (!canSeeParticipants) {
      return const SectionCard(
        title: 'Participants',
        children: [
          Text(
            'Participant information appears after participation is confirmed and according to privacy settings.',
            style: TextStyle(color: AppColors.mutedText),
          ),
        ],
      );
    }

    final participants = walk.participantIds
        .map(repository.profileById)
        .whereType<UserProfile>()
        .where((profile) =>
            profile.id == LocalWalkRepository.currentUserId ||
            !repository.isBlocked(profile.id))
        .toList();
    final requests = walk.joinRequestIds
        .map(repository.profileById)
        .whereType<UserProfile>()
        .where((profile) => !repository.isBlocked(profile.id))
        .toList();
    final isHost = walk.creatorUserId == LocalWalkRepository.currentUserId;
    final canManageRequests = isHost &&
        (walk.status == WalkStatus.open || walk.status == WalkStatus.scheduled);

    return SectionCard(
      title: 'Participants',
      children: [
        if (participants.isEmpty)
          const Text(
            'No participants yet.',
            style: TextStyle(color: AppColors.mutedText),
          ),
        ...participants.map(
          (profile) => ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const CircleAvatar(child: Icon(Icons.person_outline)),
            title: Text(profile.publicDisplayName),
            subtitle: Text(
              profile.id == walk.creatorUserId ? 'Host' : 'Walker',
            ),
            trailing: profile.id == LocalWalkRepository.currentUserId
                ? null
                : PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'view' && !profile.profileHidden) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                PublicProfileScreen(userId: profile.id),
                          ),
                        );
                      }
                      if (value == 'report') _report(context, profile);
                      if (value == 'block') _block(context, profile);
                    },
                    itemBuilder: (context) => [
                      if (!profile.profileHidden)
                        const PopupMenuItem(
                          value: 'view',
                          child: Text('View Profile'),
                        ),
                      const PopupMenuItem(
                        value: 'report',
                        child: Text('Report'),
                      ),
                      const PopupMenuItem(
                        value: 'block',
                        child: Text('Block'),
                      ),
                    ],
                  ),
          ),
        ),
        if (isHost && requests.isNotEmpty) ...[
          const Divider(),
          const Text(
            'Join Requests',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          ...requests.map(
            (profile) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(child: Icon(Icons.person_add)),
              title: Text(profile.publicDisplayName),
              subtitle: Text(
                canManageRequests
                    ? 'Waiting for your approval'
                    : 'Closed once the walk starts',
              ),
              trailing: canManageRequests
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Approve',
                          onPressed: () => _approveJoinRequest(context, profile),
                          icon: const Icon(Icons.check_circle_outline),
                        ),
                        IconButton(
                          tooltip: 'Reject',
                          onPressed: () => _rejectJoinRequest(context, profile),
                          icon: const Icon(Icons.cancel_outlined),
                        ),
                      ],
                    )
                  : null,
            ),
          ),
        ],
      ],
    );
  }
}

class _ActiveWalkTimer extends StatefulWidget {
  final Walk walk;
  final LocalWalkRepository repository;

  const _ActiveWalkTimer({
    required this.walk,
    required this.repository,
  });

  @override
  State<_ActiveWalkTimer> createState() => _ActiveWalkTimerState();
}

class _ActiveWalkTimerState extends State<_ActiveWalkTimer> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _format(Duration duration) {
    final safe = duration.isNegative ? Duration.zero : duration;
    final hours = safe.inHours;
    final minutes = safe.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = safe.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  Future<void> _approveExtension(BuildContext context) async {
    try {
      await widget.repository.approveWalkExtension(widget.walk.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Extension approval recorded')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final walk = widget.walk;
    final startedAt = walk.startedAt ?? walk.startTime;
    final now = DateTime.now();
    final elapsed = now.difference(startedAt);
    final remaining = walk.endTime.difference(now);
    final maxEnd = startedAt.add(
      const Duration(minutes: AppConstants.walkMaxDurationMinutes),
    );
    final atLimit = !walk.endTime.isBefore(maxEnd);
    final canExtend = remaining <= const Duration(minutes: 5);
    final currentUserId = LocalWalkRepository.currentUserId;
    final approved = walk.extensionApprovalIds.contains(currentUserId);
    final requiredApprovals =
        walk.participantIds.length < AppConstants.walkExtensionApprovalCount
            ? walk.participantIds.length
            : AppConstants.walkExtensionApprovalCount;
    final approvalCount = walk.extensionApprovalIds.length;

    return SectionCard(
      title: 'Active Timer',
      children: [
        Row(
          children: [
            Expanded(
              child: _TimerTile(
                label: 'Elapsed',
                value: _format(elapsed),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _TimerTile(
                label: 'Remaining',
                value: _format(remaining),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (!atLimit && !canExtend)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text(
              'You can extend the walk before 5 min of the end.',
              style: TextStyle(
                color: AppColors.mutedText,
                fontSize: 12,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        Text(
          'Extension approvals: $approvalCount/$requiredApprovals',
          style: const TextStyle(
            color: AppColors.mutedText,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        AppButton(
          text: atLimit
              ? '2 hour limit reached'
              : !canExtend
                  ? 'Extension available soon'
                  : approved
                      ? 'Extension approved'
                      : 'Approve +${AppConstants.walkExtensionMinutes} min',
          icon: Icons.more_time,
          onPressed: atLimit || !canExtend || approved
              ? null
              : () => _approveExtension(context),
        ),
      ],
    );
  }
}

class _TimerTile extends StatelessWidget {
  final String label;
  final String value;

  const _TimerTile({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.mutedText,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
          ),
        ],
      ),
    );
  }
}

class _ActionPanel extends StatelessWidget {
  final Walk walk;
  final LocalWalkRepository repository;

  const _ActionPanel({
    required this.walk,
    required this.repository,
  });

  Future<void> _run(
    BuildContext context,
    Future<void> Function() action, {
    String? successMessage,
    bool popAfter = false,
  }) async {
    try {
      await action();
      if (!context.mounted) return;
      if (successMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(successMessage)),
        );
      }
      if (popAfter) Navigator.pop(context);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  Future<void> _editWalk(BuildContext context) async {
    var date = DateTime(
      walk.startTime.year,
      walk.startTime.month,
      walk.startTime.day,
    );
    var earliestStart = TimeOfDay.fromDateTime(walk.startTime);
    var latestFinish = TimeOfDay.fromDateTime(walk.endTime);
    var preferredDuration = walk.durationMinutes;
    var acceptableMin = walk.acceptableDurationMin;
    var acceptableMax = walk.acceptableDurationMax;
    var meetingPoint = walk.meetingPoint;
    var groupType =
        walk.groupType == 'Group' || walk.groupType == 'Small Group'
            ? 'Group'
            : AppConstants.groupTypes.first;
    var maxParticipants = groupType == 'Group'
        ? walk.maxParticipants.clamp(3, 5).toInt()
        : 2;
    var pace = AppConstants.paces.contains(walk.pace)
        ? walk.pace
        : AppConstants.paces[1];
    var visibilityAudience = walk.visibilityAudience;

    await showDialog<void>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final maxDurationOptions = AppConstants.durationOptions
                .where((value) => value >= acceptableMin)
                .toList();
            return AlertDialog(
              title: const Text('Edit Walk'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final now = DateTime.now();
                          final firstDate = DateTime(
                            now.year,
                            now.month,
                            now.day,
                          );
                          final picked = await showDatePicker(
                            context: context,
                            firstDate: firstDate,
                            lastDate: firstDate.add(const Duration(days: 365)),
                            initialDate:
                                date.isBefore(firstDate) ? firstDate : date,
                          );
                          if (picked != null) {
                            setDialogState(() => date = picked);
                          }
                        },
                        icon: const Icon(Icons.calendar_month_outlined),
                        label: Text(
                          DateFormat.yMMMd().format(date),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: earliestStart,
                          );
                          if (picked != null) {
                            setDialogState(() => earliestStart = picked);
                          }
                        },
                        icon: const Icon(Icons.schedule),
                        label: Text(
                          'Earliest: ${earliestStart.format(context)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: latestFinish,
                          );
                          if (picked != null) {
                            setDialogState(() => latestFinish = picked);
                          }
                        },
                        icon: const Icon(Icons.schedule_outlined),
                        label: Text(
                          'Latest: ${latestFinish.format(context)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      isExpanded: true,
                      value: preferredDuration,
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
                          setDialogState(() => preferredDuration = value);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            isExpanded: true,
                            value: acceptableMin,
                            decoration: const InputDecoration(
                              labelText: 'Minimum',
                              prefixIcon: Icon(Icons.timelapse_outlined),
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
                                setDialogState(() {
                                  acceptableMin = value;
                                  if (acceptableMax < value) {
                                    acceptableMax = value;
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
                            value: acceptableMax,
                            decoration: const InputDecoration(
                              labelText: 'Maximum',
                              prefixIcon: Icon(Icons.timelapse),
                            ),
                            items: maxDurationOptions
                                .map(
                                  (value) => DropdownMenuItem(
                                    value: value,
                                    child: Text('$value min'),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value != null) {
                                setDialogState(() => acceptableMax = value);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      value: meetingPoint,
                      decoration: const InputDecoration(
                        labelText: 'Meeting point',
                        prefixIcon: Icon(Icons.location_on_outlined),
                      ),
                      items: AppConstants.meetingPoints
                          .map((item) => DropdownMenuItem(
                                value: item,
                                child: Text(
                                  item,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ))
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => meetingPoint = value);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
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
                      selected: {groupType},
                      onSelectionChanged: (value) {
                        setDialogState(() {
                          groupType = value.first;
                          maxParticipants = groupType == 'Group'
                              ? maxParticipants.clamp(3, 5).toInt()
                              : 2;
                        });
                      },
                    ),
                    if (groupType == 'Group') ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        isExpanded: true,
                        value: maxParticipants,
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
                            setDialogState(() => maxParticipants = value);
                          }
                        },
                      ),
                    ],
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      value: pace,
                      decoration: const InputDecoration(
                        labelText: 'Pace',
                        prefixIcon: Icon(Icons.speed_outlined),
                      ),
                      items: AppConstants.paces
                          .map((item) => DropdownMenuItem(
                                value: item,
                                child: Text(
                                  item,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ))
                          .toList(),
                      onChanged: (value) {
                        if (value != null) setDialogState(() => pace = value);
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      value: visibilityAudience,
                      decoration: const InputDecoration(
                        labelText: 'Audience',
                        prefixIcon: Icon(Icons.visibility_outlined),
                      ),
                      items: AppConstants.walkVisibilityAudiences
                          .map((item) => DropdownMenuItem(
                                value: item,
                                child: Text(item),
                              ))
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => visibilityAudience = value);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () async {
                    final startTime = DateTime(
                      date.year,
                      date.month,
                      date.day,
                      earliestStart.hour,
                      earliestStart.minute,
                    );
                    final endTime = DateTime(
                      date.year,
                      date.month,
                      date.day,
                      latestFinish.hour,
                      latestFinish.minute,
                    );
                    if (!endTime.isAfter(startTime) ||
                        acceptableMin > acceptableMax) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Check availability and duration range.'),
                        ),
                      );
                      return;
                    }
                    if (endTime.difference(startTime) >
                        const Duration(
                          minutes: AppConstants.walkMaxDurationMinutes,
                        )) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Walk time can be at most 2 hours.'),
                        ),
                      );
                      return;
                    }
                    await _run(
                      context,
                      () => repository.editWalk(
                        walk.copyWith(
                          title: 'Walk Proposal',
                          startTime: startTime,
                          endTime: endTime,
                          durationMinutes: preferredDuration,
                          acceptableDurationMin: acceptableMin,
                          acceptableDurationMax: acceptableMax,
                          meetingPoint: meetingPoint,
                          mapAssetPath:
                              AppConstants.mapAssetForMeetingPoint(meetingPoint),
                          groupType: groupType,
                          maxParticipants:
                              groupType == 'Group' ? maxParticipants : 2,
                          pace: pace,
                          visibilityAudience: visibilityAudience,
                          goals: const [],
                        ),
                      ),
                      successMessage: 'Walk updated',
                    );
                    if (!context.mounted) return;
                    Navigator.pop(context);
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _suggestChange(BuildContext context) async {
    var date = DateTime(
      walk.startTime.year,
      walk.startTime.month,
      walk.startTime.day,
    );
    var earliestStart = TimeOfDay.fromDateTime(walk.startTime);
    var latestFinish = TimeOfDay.fromDateTime(walk.endTime);
    var duration = walk.durationMinutes;
    var meetingPoint = walk.meetingPoint;

    await showDialog<void>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Suggest Change'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final now = DateTime.now();
                          final firstDate = DateTime(
                            now.year,
                            now.month,
                            now.day,
                          );
                          final picked = await showDatePicker(
                            context: context,
                            firstDate: firstDate,
                            lastDate: firstDate.add(const Duration(days: 365)),
                            initialDate:
                                date.isBefore(firstDate) ? firstDate : date,
                          );
                          if (picked != null) {
                            setDialogState(() => date = picked);
                          }
                        },
                        icon: const Icon(Icons.calendar_month_outlined),
                        label: Text(DateFormat.yMMMd().format(date)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: earliestStart,
                          );
                          if (picked != null) {
                            setDialogState(() => earliestStart = picked);
                          }
                        },
                        icon: const Icon(Icons.schedule),
                        label: Text(
                          'Earliest: ${earliestStart.format(context)}',
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: latestFinish,
                          );
                          if (picked != null) {
                            setDialogState(() => latestFinish = picked);
                          }
                        },
                        icon: const Icon(Icons.schedule_outlined),
                        label: Text('Latest: ${latestFinish.format(context)}'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      isExpanded: true,
                      value: duration,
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
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => duration = value);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      value: meetingPoint,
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
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => meetingPoint = value);
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () async {
                    final startTime = DateTime(
                      date.year,
                      date.month,
                      date.day,
                      earliestStart.hour,
                      earliestStart.minute,
                    );
                    final endTime = DateTime(
                      date.year,
                      date.month,
                      date.day,
                      latestFinish.hour,
                      latestFinish.minute,
                    );
                    if (!endTime.isAfter(startTime)) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Latest time must be after earliest time.'),
                        ),
                      );
                      return;
                    }
                    await _run(
                      context,
                      () => repository.suggestWalkChange(
                        walkId: walk.id,
                        startTime: startTime,
                        endTime: endTime,
                        durationMinutes: duration,
                        meetingPoint: meetingPoint,
                      ),
                      successMessage: 'Suggestion sent',
                    );
                    if (!context.mounted) return;
                    Navigator.pop(context);
                  },
                  child: const Text('Send'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = LocalWalkRepository.currentUserId;
    final isHost = walk.creatorUserId == currentUserId;
    final hasRequested = walk.joinRequestIds.contains(currentUserId);

    if (walk.status == WalkStatus.open &&
        !walk.includesUser(currentUserId)) {
      return SectionCard(
        title: hasRequested ? 'Join Request Pending' : 'Available Actions',
        children: [
          if (hasRequested) ...[
            const Text(
              'Waiting for the host to approve your join request.',
              style: TextStyle(
                color: AppColors.mutedText,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
          ],
          AppButton(
            text: hasRequested ? 'Cancel Join Request' : 'Request to Join',
            icon: hasRequested ? Icons.cancel_outlined : Icons.person_add_alt_1,
            onPressed: () => _run(
              context,
              () => hasRequested
                  ? repository.cancelJoinRequest(walk.id)
                  : repository.requestToJoin(walk.id),
              successMessage: hasRequested
                  ? 'Join request cancelled'
                  : 'Request sent. Waiting for host approval.',
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: hasRequested ? null : () => _suggestChange(context),
              icon: const Icon(Icons.edit_calendar_outlined),
              label: const Text('Suggest Change'),
            ),
          ),
        ],
      );
    }

    if (walk.status == WalkStatus.open &&
        isHost &&
        walk.canCreatorEdit) {
      return SectionCard(
        title: 'Available Actions',
        children: [
          AppButton(
            text: 'Edit Walk',
            icon: Icons.edit_outlined,
            onPressed: () => _editWalk(context),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Delete Walk'),
                    content: const Text(
                      'Are you sure you want to delete this walk proposal?',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () async {
                          Navigator.pop(context);
                          await _run(
                            context,
                            () => repository.deleteWalk(walk.id),
                            successMessage: 'Walk deleted',
                          );
                          if (!context.mounted) return;
                          Navigator.pushNamedAndRemoveUntil(
                            context,
                            '/',
                            (route) => false,
                          );
                        },
                        child: const Text(
                          'Delete',
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                );
              },
              icon: const Icon(Icons.delete_outline),
              label: const Text('Delete Walk'),
            ),
          ),
        ],
      );
    }

    if (walk.status == WalkStatus.open && isHost) {
      return SectionCard(
        title: 'Available Actions',
        children: [
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _run(
                context,
                () => repository.cancelParticipation(walk.id),
                successMessage: 'Walk cancelled',
              ),
              icon: const Icon(Icons.cancel_outlined),
              label: const Text('Cancel Walk'),
            ),
          ),
        ],
      );
    }

    if (walk.status == WalkStatus.scheduled) {
      final confirmed = walk.attendanceConfirmedIds.contains(currentUserId);
      final now = DateTime.now();
      final canStart = !now.isBefore(walk.startTime) && now.isBefore(walk.endTime);
      final hasJoiners = walk.participantIds.length > 1;
      return SectionCard(
        title: 'Available Actions',
        children: [
          AppButton(
            text: confirmed ? 'Attendance confirmed' : 'Confirm Attendance',
            icon: Icons.check_circle_outline,
            onPressed: confirmed
                ? null
                : () => _run(
                      context,
                      () => repository.confirmAttendance(walk.id),
                      successMessage: 'Attendance confirmed',
                    ),
          ),
          const SizedBox(height: 10),
          if (hasJoiners && canStart && isHost)
            AppButton(
              text: 'Start Walk',
              icon: Icons.play_arrow,
              onPressed: () => _run(
                context,
                () => repository.startWalk(walk.id),
                successMessage: 'Walk started',
              ),
            ),
          if (hasJoiners && !canStart && isHost)
            const AppButton(
              text: 'Start during availability',
              icon: Icons.play_arrow,
              onPressed: null,
            ),
          if (!hasJoiners && isHost)
            const AppButton(
              text: 'Waiting for a participant',
              icon: Icons.play_arrow,
              onPressed: null,
            ),
          const SizedBox(height: 10),
          repository.hasSentArrivalNotice(walk.id)
              ? AppButton(
                  text: 'Arrival notice sent',
                  icon: Icons.check,
                  onPressed: null,
                  backgroundColor: AppColors.mutedDark.withValues(alpha: 0.5),
                )
              : OutlinedButton.icon(
                  onPressed: () => _run(
                    context,
                    () => repository.sendArrivalNotice(walk.id),
                    successMessage: 'Arrival notice sent',
                  ),
                  icon: const Icon(Icons.near_me_outlined),
                  label: const Text('Arrival Notice'),
                ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _run(
                context,
                () => repository.cancelParticipation(walk.id),
                successMessage: isHost ? 'Walk cancelled' : 'Participation cancelled',
              ),
              icon: const Icon(Icons.cancel_outlined),
              label: Text(isHost ? 'Cancel Walk' : 'Cancel Participation'),
            ),
          ),
        ],
      );
    }

    if (walk.status == WalkStatus.active) {
      final approved = walk.finishApprovedIds.contains(currentUserId);
      return SectionCard(
        title: 'Available Actions',
        children: [
          AppButton(
            text: approved ? 'Waiting for others to finish' : 'Finish Walk',
            icon: Icons.flag_outlined,
            onPressed: approved
                ? null
                : () => _run(
                      context,
                      () => repository.finishWalk(walk.id),
                      successMessage: 'Finish request sent',
                    ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _run(
                context,
                () => repository.leaveWalk(walk.id),
                successMessage: 'Walk departure recorded',
              ),
              icon: const Icon(Icons.logout),
              label: const Text('Leave Walk'),
            ),
          ),
        ],
      );
    }

    return const SizedBox.shrink();
  }
}

class _CoordinationCard extends StatelessWidget {
  final Walk walk;
  final List<WalkMessage> messages;
  final LocalWalkRepository repository;
  final TextEditingController controller;
  final VoidCallback onSend;

  const _CoordinationCard({
    required this.walk,
    required this.messages,
    required this.repository,
    required this.controller,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Coordination Messages',
      children: [
        const Text(
          'This section is for walk coordination only.',
          style: TextStyle(color: AppColors.mutedText),
        ),
        const SizedBox(height: 12),
        ...messages.map(
          (message) {
            final sender = repository.profileById(message.senderUserId);
            final isMine =
                message.senderUserId == LocalWalkRepository.currentUserId;
            return Align(
              alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.75,
                ),
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isMine
                      ? AppColors.primary.withValues(alpha: .08)
                      : AppColors.surface,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(12),
                    topRight: const Radius.circular(12),
                    bottomLeft: Radius.circular(isMine ? 12 : 0),
                    bottomRight: Radius.circular(isMine ? 0 : 12),
                  ),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment:
                      isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                  children: [
                    Text(
                      sender?.publicDisplayName ?? 'Walker',
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 4),
                    Text(message.text),
                    const SizedBox(height: 4),
                    Text(
                      DateFormat.MMMd().add_jm().format(message.createdAt),
                      style: const TextStyle(
                        color: AppColors.mutedText,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Coordination message',
            prefixIcon: Icon(Icons.message_outlined),
          ),
        ),
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: onSend,
          icon: const Icon(Icons.send),
          label: const Text('Send'),
        ),
      ],
    );
  }
}

class _CompletedMetrics extends StatelessWidget {
  final Walk walk;
  final LocalWalkRepository repository;

  const _CompletedMetrics({
    required this.walk,
    required this.repository,
  });

  Future<void> _rate(BuildContext context, UserProfile profile) async {
    final selected = <String>{};
    final submitted = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: Text('Rate ${profile.publicDisplayName}'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Choose positive notes only.',
                    style: TextStyle(color: AppColors.mutedText),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: AppConstants.positiveRatingTags.map((tag) {
                      return FilterChip(
                        label: Text(tag),
                        selected: selected.contains(tag),
                        onSelected: (value) {
                          setDialogState(() {
                            if (value) {
                              selected.add(tag);
                            } else {
                              selected.remove(tag);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: selected.isEmpty
                    ? null
                    : () => Navigator.pop(context, true),
                child: const Text('Send'),
              ),
            ],
          ),
        );
      },
    );
    if (submitted != true) return;
    try {
      await repository.rateParticipant(
        walkId: walk.id,
        ratedUserId: profile.id,
        tags: selected.toList(),
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Positive rating saved')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  Future<void> _block(BuildContext context, UserProfile profile) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Block participant'),
        content: Text(
          '${profile.publicDisplayName} will disappear from your walks. They will not be notified.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Block'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await repository.blockParticipant(profile.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Participant blocked privately')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  Future<void> _report(BuildContext context, UserProfile profile) async {
    var reason = AppConstants.reportReasons.first;
    final otherController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final submitted = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('Report concern'),
            content: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    value: reason,
                    decoration: const InputDecoration(
                      labelText: 'Reason',
                      prefixIcon: Icon(Icons.flag_outlined),
                    ),
                    items: AppConstants.reportReasons
                        .map(
                          (item) => DropdownMenuItem(
                            value: item,
                            child: Text(item),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => reason = value);
                      }
                    },
                  ),
                  if (reason == 'Other concern') ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: otherController,
                      decoration: const InputDecoration(
                        labelText: 'Describe the concern',
                        prefixIcon: Icon(Icons.edit_note_outlined),
                      ),
                      validator: (value) {
                        if (reason == 'Other concern' &&
                            (value == null || value.trim().isEmpty)) {
                          return 'Please write the other concern.';
                        }
                        return null;
                      },
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  if (!formKey.currentState!.validate()) return;
                  Navigator.pop(context, true);
                },
                child: const Text('Send'),
              ),
            ],
          ),
        );
      },
    );
    if (submitted != true) {
      otherController.dispose();
      return;
    }
    final reportReason = reason == 'Other concern'
        ? 'Other concern: ${otherController.text.trim()}'
        : reason;
    otherController.dispose();
    try {
      await repository.reportParticipant(
        walkId: walk.id,
        userId: profile.id,
        reason: reportReason,
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Report submitted')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  Future<void> _friend(BuildContext context, UserProfile profile) async {
    if (repository.isFriend(profile.id) ||
        repository.hasSentFriendRequestTo(profile.id)) {
      return;
    }
    try {
      if (repository.hasIncomingFriendRequestFrom(profile.id)) {
        await repository.acceptFriendRequest(profile.id);
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Friend request accepted')),
        );
        return;
      }
      await repository.sendFriendRequest(profile.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Friend request sent')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  String _friendLabel(UserProfile profile) {
    if (repository.isFriend(profile.id)) return 'Friends';
    if (repository.hasIncomingFriendRequestFrom(profile.id)) return 'Accept';
    if (repository.hasSentFriendRequestTo(profile.id)) return 'Requested';
    return 'Add Friend';
  }

  IconData _friendIcon(UserProfile profile) {
    if (repository.isFriend(profile.id)) return Icons.people_alt_outlined;
    if (repository.hasIncomingFriendRequestFrom(profile.id)) {
      return Icons.person_add_alt_1;
    }
    if (repository.hasSentFriendRequestTo(profile.id)) {
      return Icons.hourglass_empty;
    }
    return Icons.person_add_alt_1;
  }

  @override
  Widget build(BuildContext context) {
    final ceu = repository.ceuForWalk(walk);
    final startedAt = walk.startedAt ?? walk.startTime;
    final completedAt = walk.completedAt ?? walk.endTime;
    final actualMinutes = completedAt.isAfter(startedAt)
        ? completedAt.difference(startedAt).inMinutes
        : walk.durationMinutes;
    final participants = walk.participantIds
        .where((id) => id != LocalWalkRepository.currentUserId)
        .where((id) => !repository.isBlocked(id))
        .map(repository.profileById)
        .whereType<UserProfile>()
        .toList();

    return SectionCard(
      title: 'Post-Walk Review',
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _MetricTile(
              icon: Icons.stars_outlined,
              label: 'Points',
              value: ceu.toStringAsFixed(2),
            ),
            _MetricTile(
              icon: Icons.timer_outlined,
              label: 'Walked',
              value: '$actualMinutes min',
            ),
            _MetricTile(
              icon: Icons.verified_outlined,
              label: 'Verification',
              value: walk.integrityFlag.replaceAll('_', ' '),
            ),
            _MetricTile(
              icon: Icons.event_available_outlined,
              label: 'Completed',
              value: DateFormat.MMMd().add_jm().format(completedAt),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Text(
          'Participants',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 8),
        if (participants.isEmpty)
          const Text(
            'No other participants to rate.',
            style: TextStyle(color: AppColors.mutedText),
          ),
        ...participants.map(
          (profile) {
            final rated = repository.hasRated(walk.id, profile.id);
            return _RatingParticipantCard(
              walk: walk,
              profile: profile,
              rated: rated,
              friendLabel: _friendLabel(profile),
              friendIcon: _friendIcon(profile),
              friendEnabled: !repository.isFriend(profile.id) &&
                  !repository.hasSentFriendRequestTo(profile.id),
              onViewProfile: profile.profileHidden
                  ? null
                  : () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              PublicProfileScreen(userId: profile.id),
                        ),
                      );
                    },
              onRate: rated ? null : () => _rate(context, profile),
              onFriend: () => _friend(context, profile),
              onBlock: () => _block(context, profile),
              onReport: () => _report(context, profile),
            );
          },
        ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _MetricTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 132, maxWidth: 190),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primary, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: AppColors.mutedText,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    value,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RatingParticipantCard extends StatelessWidget {
  final Walk walk;
  final UserProfile profile;
  final bool rated;
  final String friendLabel;
  final IconData friendIcon;
  final bool friendEnabled;
  final VoidCallback? onViewProfile;
  final VoidCallback? onRate;
  final VoidCallback onFriend;
  final VoidCallback onBlock;
  final VoidCallback onReport;

  const _RatingParticipantCard({
    required this.walk,
    required this.profile,
    required this.rated,
    required this.friendLabel,
    required this.friendIcon,
    required this.friendEnabled,
    required this.onViewProfile,
    required this.onRate,
    required this.onFriend,
    required this.onBlock,
    required this.onReport,
  });

  @override
  Widget build(BuildContext context) {
    final details = [
      profile.id == walk.creatorUserId ? 'Host' : 'Walker',
      if (profile.dateOfBirthVisible &&
          profile.ageVisibility != AgeVisibility.hidden)
        'Age ${profile.displayAge}',
      if (profile.genderVisible) profile.gender,
      if (profile.walkingGoalsVisible && profile.walkingGoals.isNotEmpty)
        profile.walkingGoals.take(2).join(', '),
      '${profile.positiveRatingCount} positive ratings',
    ];

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(child: Icon(Icons.person_outline)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.publicDisplayName,
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                    Text(
                      rated ? 'Rating saved' : 'Ready for your rating',
                      style: const TextStyle(
                        color: AppColors.mutedText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              if (onViewProfile != null)
                IconButton(
                  tooltip: 'View profile',
                  onPressed: onViewProfile,
                  icon: const Icon(Icons.open_in_new),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: details
                .map(
                  (detail) => Chip(
                    label: Text(detail),
                    visualDensity: VisualDensity.compact,
                    side: const BorderSide(color: AppColors.border),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: onRate,
                icon: Icon(rated ? Icons.check : Icons.star_outline),
                label: Text(rated ? 'Rated' : 'Rate'),
              ),
              OutlinedButton.icon(
                onPressed: friendEnabled ? onFriend : null,
                icon: Icon(friendIcon),
                label: Text(friendLabel),
              ),
              OutlinedButton.icon(
                onPressed: onBlock,
                icon: const Icon(Icons.block),
                label: const Text('Block'),
              ),
              OutlinedButton.icon(
                onPressed: onReport,
                icon: const Icon(Icons.flag_outlined),
                label: const Text('Report'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.mutedText,
                    fontSize: 12,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
