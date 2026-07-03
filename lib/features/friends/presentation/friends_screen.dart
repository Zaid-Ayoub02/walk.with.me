import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../data/models/user_profile.dart';
import '../../../data/models/walk.dart';
import '../../../data/repositories/local_walk_repository.dart';
import '../../../shared/widgets/design_shell.dart';
import '../../../shared/widgets/walk_card.dart';
import '../../profile/presentation/public_profile_screen.dart';
import '../../walk_details/presentation/walk_details_screen.dart';

class FriendsScreen extends StatelessWidget {
  const FriendsScreen({super.key});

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

  void _openProfile(BuildContext context, String userId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PublicProfileScreen(userId: userId),
      ),
    );
  }

  void _openWalk(BuildContext context, String walkId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WalkDetailsScreen(walkId: walkId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repository = context.watch<LocalWalkRepository>();
    final friends = repository.friendProfiles;
    final incoming = repository.incomingFriendRequestProfiles;
    final outgoing = repository.outgoingFriendRequestProfiles;
    final friendWalks = repository.friendsOpenWalks();

    return Scaffold(
      body: DesignShell(
        padding: EdgeInsets.zero,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            ModernHeader(
              title: 'Friends',
              subtitle: 'Profiles and walk invitations from people you accept.',
              showNotificationAction: true,
              trailing: IconButton(
                onPressed: () => Navigator.maybePop(context),
                icon: const Icon(Icons.arrow_back, color: Colors.white),
              ),
            ),
            Transform.translate(
              offset: const Offset(0, -8),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 34),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (incoming.isNotEmpty)
                      SectionCard(
                        title: 'Friend Requests',
                        children: incoming
                            .map(
                              (profile) => _FriendRequestTile(
                                profile: profile,
                                onOpen: () => _openProfile(
                                  context,
                                  profile.id,
                                ),
                                onAccept: () => _run(
                                  context,
                                  () => repository.acceptFriendRequest(
                                    profile.id,
                                  ),
                                  'Friend request accepted',
                                ),
                                onReject: () => _run(
                                  context,
                                  () => repository.rejectFriendRequest(
                                    profile.id,
                                  ),
                                  'Friend request rejected',
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    SectionCard(
                      title: 'Your Friends',
                      children: friends.isEmpty
                          ? const [
                              Text(
                                'No friends yet. Open a participant profile and send a friend request.',
                                style: TextStyle(color: AppColors.mutedText),
                              ),
                            ]
                          : friends
                              .map(
                                (profile) => _FriendTile(
                                  profile: profile,
                                  onOpen: () => _openProfile(
                                    context,
                                    profile.id,
                                  ),
                                ),
                              )
                              .toList(),
                    ),
                    if (outgoing.isNotEmpty)
                      SectionCard(
                        title: 'Waiting For Accept',
                        children: outgoing
                            .map(
                              (profile) => _PendingFriendTile(
                                profile: profile,
                                onOpen: () => _openProfile(
                                  context,
                                  profile.id,
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    SectionCard(
                      title: 'Friends Open Walks',
                      children: friendWalks.isEmpty
                          ? const [
                              Text(
                                'No friends have open walks available to join right now.',
                                style: TextStyle(color: AppColors.mutedText),
                              ),
                            ]
                          : friendWalks
                              .map(
                                (walk) => _FriendWalkTile(
                                  walk: walk,
                                  host: repository.profileById(
                                    walk.creatorUserId,
                                  ),
                                  onTap: () => _openWalk(context, walk.id),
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

class _FriendRequestTile extends StatelessWidget {
  final UserProfile profile;
  final VoidCallback onOpen;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  const _FriendRequestTile({
    required this.profile,
    required this.onOpen,
    required this.onAccept,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const CircleAvatar(child: Icon(Icons.person_add_outlined)),
          title: Text(profile.publicDisplayName),
          subtitle: const Text('Wants to add you as a friend'),
          trailing: IconButton(
            tooltip: 'View profile',
            onPressed: onOpen,
            icon: const Icon(Icons.chevron_right),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: FilledButton(
                onPressed: onAccept,
                child: const Text('Accept'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                onPressed: onReject,
                child: const Text('Reject'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _FriendTile extends StatelessWidget {
  final UserProfile profile;
  final VoidCallback onOpen;

  const _FriendTile({
    required this.profile,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const CircleAvatar(child: Icon(Icons.person_outline)),
      title: Text(profile.publicDisplayName),
      subtitle: Text(profile.participationStatus),
      trailing: const Icon(Icons.chevron_right),
      onTap: onOpen,
    );
  }
}

class _PendingFriendTile extends StatelessWidget {
  final UserProfile profile;
  final VoidCallback onOpen;

  const _PendingFriendTile({
    required this.profile,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const CircleAvatar(child: Icon(Icons.hourglass_top)),
      title: Text(profile.publicDisplayName),
      subtitle: const Text('Request sent'),
      trailing: const Icon(Icons.chevron_right),
      onTap: onOpen,
    );
  }
}

class _FriendWalkTile extends StatelessWidget {
  final Walk walk;
  final UserProfile? host;
  final VoidCallback onTap;

  const _FriendWalkTile({
    required this.walk,
    required this.host,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Host: ${host?.publicDisplayName ?? 'Friend'}',
            style: const TextStyle(
              color: AppColors.mutedText,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          WalkCard(
            walk: walk,
            actionLabel: 'Review friend walk',
            onTap: onTap,
          ),
        ],
      ),
    );
  }
}
