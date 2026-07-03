import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../data/models/user_profile.dart';
import '../../../data/repositories/local_walk_repository.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/design_shell.dart';

class PublicProfileScreen extends StatelessWidget {
  final String userId;

  const PublicProfileScreen({
    super.key,
    required this.userId,
  });

  Future<void> _run(
    BuildContext context,
    Future<void> Function() action,
    String successMessage,
  ) async {
    try {
      await action();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(successMessage)),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  bool _canSeeSharedField({
    required bool viewedVisible,
    required bool viewerVisible,
    required String label,
    required bool viewingSelf,
    required List<String> restrictedFields,
  }) {
    if (!viewedVisible) return false;
    if (viewingSelf || viewerVisible) return true;
    restrictedFields.add(label);
    return false;
  }

  String _displayNameFor(
    UserProfile profile, {
    required UserProfile? viewer,
    required bool viewingSelf,
    required List<String> restrictedFields,
  }) {
    final canSeeAlias = _canSeeSharedField(
      viewedVisible: profile.aliasVisible,
      viewerVisible: viewer?.aliasVisible ?? false,
      label: 'Display Name',
      viewingSelf: viewingSelf,
      restrictedFields: restrictedFields,
    );
    if (!canSeeAlias || profile.alias.isEmpty) return 'Participant';
    return profile.alias;
  }

  @override
  Widget build(BuildContext context) {
    final repository = context.watch<LocalWalkRepository>();
    final profile = repository.profileById(userId);
    final viewer = repository.currentProfile;
    final viewingSelf = userId == LocalWalkRepository.currentUserId;
    final blockedByViewerHidden =
        !viewingSelf && (viewer?.profileHidden ?? false);
    final hidden = profile == null ||
        (!viewingSelf && profile.profileHidden) ||
        blockedByViewerHidden;
    final visibleProfile = hidden ? null : profile;
    final restrictedFields = <String>[];
    final displayName = visibleProfile == null
        ? ''
        : _displayNameFor(
            visibleProfile,
            viewer: viewer,
            viewingSelf: viewingSelf,
            restrictedFields: restrictedFields,
          );
    final showGoals = visibleProfile != null &&
        _canSeeSharedField(
          viewedVisible: visibleProfile.walkingGoalsVisible,
          viewerVisible: viewer?.walkingGoalsVisible ?? false,
          label: 'Walking Goals',
          viewingSelf: viewingSelf,
          restrictedFields: restrictedFields,
        );
    final showRelationship = visibleProfile != null &&
        _canSeeSharedField(
          viewedVisible: visibleProfile.relationshipIntentVisible,
          viewerVisible: viewer?.relationshipIntentVisible ?? false,
          label: 'Relationship question',
          viewingSelf: viewingSelf,
          restrictedFields: restrictedFields,
        );
    final showInterests = visibleProfile != null &&
        _canSeeSharedField(
          viewedVisible: visibleProfile.interestsVisible,
          viewerVisible: viewer?.interestsVisible ?? false,
          label: 'Interests',
          viewingSelf: viewingSelf,
          restrictedFields: restrictedFields,
        );
    final showLanguages = visibleProfile != null &&
        _canSeeSharedField(
          viewedVisible: visibleProfile.languagesVisible,
          viewerVisible: viewer?.languagesVisible ?? false,
          label: 'Languages',
          viewingSelf: viewingSelf,
          restrictedFields: restrictedFields,
        );
    final showAge = visibleProfile != null &&
        _canSeeSharedField(
          viewedVisible: visibleProfile.dateOfBirthVisible &&
              visibleProfile.ageVisibility != AgeVisibility.hidden,
          viewerVisible: viewer?.canUseAgeFilter ?? false,
          label: 'Age Display',
          viewingSelf: viewingSelf,
          restrictedFields: restrictedFields,
        );
    final showGender = visibleProfile != null &&
        _canSeeSharedField(
          viewedVisible: visibleProfile.genderVisible,
          viewerVisible: viewer?.canUseGenderFilter ?? false,
          label: 'Gender',
          viewingSelf: viewingSelf,
          restrictedFields: restrictedFields,
        );

    return Scaffold(
      body: DesignShell(
        padding: EdgeInsets.zero,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            ModernHeader(
              title: 'Profile Details',
              subtitle: blockedByViewerHidden
                  ? 'Make your profile available before viewing profiles.'
                  : hidden
                      ? 'This participant is taking a break.'
                      : 'Shared profile information.',
              showNotificationAction: true,
              trailing: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back, color: Colors.white),
              ),
              child: visibleProfile == null
                  ? null
                  : _PublicHeaderInfo(
                      displayName: displayName,
                    ),
            ),
            Transform.translate(
              offset: const Offset(0, -24),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 34),
                child: visibleProfile == null
                    ? SectionCard(
                        title: 'Profile',
                        children: [
                          Text(
                            blockedByViewerHidden
                                ? 'Your profile is taking a break. Make it available before viewing other profiles.'
                                : 'This profile is not visible right now.',
                          ),
                        ],
                      )
                    : Column(
                        children: [
                          if (visibleProfile.id !=
                              LocalWalkRepository.currentUserId)
                            _FriendActionCard(
                              profile: visibleProfile,
                              repository: repository,
                              onSend: () => _run(
                                context,
                                () => repository.sendFriendRequest(
                                  visibleProfile.id,
                                ),
                                'Friend request sent',
                              ),
                              onAccept: () => _run(
                                context,
                                () => repository.acceptFriendRequest(
                                  visibleProfile.id,
                                ),
                                'Friend request accepted',
                              ),
                              onRemove: () => _run(
                                context,
                                () => repository.removeFriend(visibleProfile.id),
                                'Friend removed',
                              ),
                              onBlock: () => _run(
                                context,
                                () => repository.blockParticipant(visibleProfile.id),
                                'Participant blocked privately',
                              ),
                            ),
                          SectionCard(
                            title: 'Identity',
                            children: [
                              if (displayName != 'Participant')
                                _Tile(
                                  label: 'Display Name',
                                  value: displayName,
                                ),
                              _Tile(
                                label: 'Member Since',
                                value: DateFormat.yMMMd()
                                    .format(visibleProfile.memberSince),
                              ),
                            ],
                          ),
                          SectionCard(
                            title: 'Profile Information',
                            children: [
                              if (showGoals)
                                _ChipList(
                                  label: 'Walking Goals',
                                  values: visibleProfile.walkingGoals,
                                ),
                              if (showRelationship)
                                _Tile(
                                  label:
                                      AppConstants.relationshipIntentQuestion,
                                  value: visibleProfile.relationshipIntent,
                                ),
                              if (showInterests)
                                _ChipList(
                                  label: 'Interests',
                                  values: visibleProfile.interests,
                                ),
                              if (showLanguages)
                                _ChipList(
                                  label: 'Languages',
                                  values: visibleProfile.languages,
                                ),
                              if (showAge)
                                _Tile(
                                  label: 'Age Display',
                                  value: visibleProfile.displayAge,
                                ),
                              if (showGender)
                                _Tile(
                                  label: 'Gender',
                                  value: visibleProfile.gender,
                                ),
                              if (visibleProfile
                                  .accessibilityPreferences.isNotEmpty)
                                _ChipList(
                                  label:
                                      'Accessibility Needs & Preferences',
                                  values:
                                      visibleProfile.accessibilityPreferences,
                                ),
                            ],
                          ),
                          SectionCard(
                            title: 'Participation Ratings',
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.thumb_up_alt_outlined,
                                    color: AppColors.success,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${visibleProfile.positiveRatingCount} positive ratings',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              _ChipList(
                                label: 'Positive Notes',
                                values: visibleProfile.positiveRatingTags,
                              ),
                            ],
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

class _PublicHeaderInfo extends StatelessWidget {
  final String displayName;

  const _PublicHeaderInfo({
    required this.displayName,
  });

  @override
  Widget build(BuildContext context) {
    final initial = displayName.substring(0, 1).toUpperCase();

    return Row(
      children: [
        Container(
          width: 68,
          height: 68,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              initial,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 25,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                ),
          ),
        ),
      ],
    );
  }
}

class _FriendActionCard extends StatelessWidget {
  final UserProfile profile;
  final LocalWalkRepository repository;
  final VoidCallback onSend;
  final VoidCallback onAccept;
  final VoidCallback onRemove;
  final VoidCallback onBlock;

  const _FriendActionCard({
    required this.profile,
    required this.repository,
    required this.onSend,
    required this.onAccept,
    required this.onRemove,
    required this.onBlock,
  });

  @override
  Widget build(BuildContext context) {
    final isFriend = repository.isFriend(profile.id);
    final sent = repository.hasSentFriendRequestTo(profile.id);
    final incoming = repository.hasIncomingFriendRequestFrom(profile.id);
    final text = isFriend
        ? 'Friends'
        : incoming
            ? 'Accept Friend'
            : sent
                ? 'Request Sent'
                : 'Add Friend';

    return SectionCard(
      title: 'Friend Connection',
      children: [
        Text(
          isFriend
              ? 'You can see this friend here and join their open walks from Friends.'
              : 'Send a request. They must accept before you become friends.',
          style: const TextStyle(color: AppColors.mutedText),
        ),
        const SizedBox(height: 12),
        AppButton(
          text: text,
          icon: isFriend ? Icons.people_outline : Icons.person_add_outlined,
          onPressed: isFriend || sent
              ? null
              : incoming
                  ? onAccept
                  : onSend,
        ),
        if (isFriend) ...[
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Remove Friend'),
                    content: Text(
                      'Are you sure you want to remove ${profile.publicDisplayName}?',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.pop(context);
                          onRemove();
                        },
                        child: const Text('Remove',
                            style: TextStyle(color: Colors.red)),
                      ),
                    ],
                  ),
                );
              },
              icon: const Icon(Icons.person_remove_outlined, color: Colors.red),
              label:
                  const Text('Remove Friend', style: TextStyle(color: Colors.red)),
            ),
          ),
        ],
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Block Participant'),
                  content: Text(
                    '${profile.publicDisplayName} will disappear from your walks. They will not be notified.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(context);
                        onBlock();
                      },
                      child: const Text('Block',
                          style: TextStyle(color: Colors.red)),
                    ),
                  ],
                ),
              );
            },
            icon: const Icon(Icons.block, color: Colors.red),
            label: const Text('Block', style: TextStyle(color: Colors.red)),
          ),
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  final String label;
  final String value;

  const _Tile({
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
            width: 150,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.mutedText),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? 'Not provided' : value,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChipList extends StatelessWidget {
  final String label;
  final List<String> values;

  const _ChipList({
    required this.label,
    required this.values,
  });

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) return _Tile(label: label, value: 'None');
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: AppColors.mutedText)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: values.map((item) => Chip(label: Text(item))).toList(),
          ),
        ],
      ),
    );
  }
}
