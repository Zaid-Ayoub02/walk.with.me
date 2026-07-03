import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../data/models/walk_notification.dart';
import '../../../data/models/walk_status.dart';
import '../../../data/repositories/local_walk_repository.dart';
import '../../../shared/widgets/design_shell.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../profile/presentation/public_profile_screen.dart';
import '../../walk_details/presentation/walk_details_screen.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  Future<void> _approve(
    BuildContext context,
    LocalWalkRepository repository,
    WalkNotification notification,
  ) async {
    repository.markNotificationAsRead(notification.id);
    try {
      if (notification.type == 'friend_request') {
        final requesterId = notification.actorUserId;
        if (requesterId == null) return;
        await repository.acceptFriendRequest(requesterId);
      } else if (notification.type == 'walk_change_suggestion') {
        await repository.approveWalkChangeSuggestion(notification.id);
      } else {
        await repository.approveJoinRequest(notification.id);
      }
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            notification.type == 'friend_request'
                ? 'Friend request accepted'
                : notification.type == 'walk_change_suggestion'
                    ? 'Suggestion accepted'
                : 'Join request approved',
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  Future<void> _reject(
    BuildContext context,
    LocalWalkRepository repository,
    WalkNotification notification,
  ) async {
    repository.markNotificationAsRead(notification.id);
    try {
      if (notification.type == 'friend_request') {
        final requesterId = notification.actorUserId;
        if (requesterId == null) return;
        await repository.rejectFriendRequest(requesterId);
      } else if (notification.type == 'walk_change_suggestion') {
        await repository.rejectWalkChangeSuggestion(notification.id);
      } else {
        await repository.rejectJoinRequest(notification.id);
      }
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            notification.type == 'friend_request'
                ? 'Friend request rejected'
                : notification.type == 'walk_change_suggestion'
                    ? 'Suggestion declined'
                : 'Join request rejected',
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  Future<void> _resolve(
    BuildContext context,
    LocalWalkRepository repository,
    String notificationId,
  ) async {
    try {
      await repository.resolveNotification(notificationId);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final repository = context.watch<LocalWalkRepository>();
    final notifications = repository.notifications;

    return Scaffold(
      body: DesignShell(
        padding: EdgeInsets.zero,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            ModernHeader(
              title: 'Notifications & Walk Coordination',
              subtitle: 'Walk coordination and friend requests.',
              trailing: IconButton(
                onPressed: () => Navigator.maybePop(context),
                icon: const Icon(Icons.arrow_back, color: Colors.white),
              ),
            ),
            Transform.translate(
              offset: Offset.zero,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 34),
                child: Column(
                  children: [
                    if (notifications.isEmpty)
                      const EmptyState(
                        icon: Icons.notifications_none,
                        title: 'No notifications',
                        message: 'Coordination notifications will appear here.',
                      ),
                    const SizedBox(height: 12),
                    ...notifications.map(
                      (notification) {
                        final canOpenWalk = notification.walkId.isNotEmpty;
                        final relatedWalk = canOpenWalk
                            ? repository.maybeWalkById(notification.walkId)
                            : null;
                        final canOpenProfile =
                            notification.actorUserId?.isNotEmpty == true;
                        final needsApproval = notification.type ==
                                'friend_request' ||
                            (notification.type == 'walk_change_suggestion' &&
                                relatedWalk?.status == WalkStatus.open) ||
                            (notification.type == 'join_request' &&
                                (relatedWalk?.status == WalkStatus.open ||
                                    relatedWalk?.status ==
                                        WalkStatus.scheduled));
                        return _NotificationCard(
                          notification: notification,
                          onOpen: () {
                            repository.markNotificationAsRead(notification.id);
                            if (canOpenWalk) {
                              _openWalk(
                                context,
                                repository,
                                notification.walkId,
                              );
                            } else if (canOpenProfile) {
                              _openProfile(
                                context,
                                notification.actorUserId!,
                              );
                            }
                          },
                          openLabel:
                              canOpenWalk ? 'Open Walk' : 'Open Profile',
                          onApprove: needsApproval
                              ? () => _approve(
                                    context,
                                    repository,
                                    notification,
                                  )
                              : null,
                          onReject: needsApproval
                              ? () => _reject(
                                    context,
                                    repository,
                                    notification,
                                  )
                              : null,
                        );
                      },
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

  void _openWalk(
    BuildContext context,
    LocalWalkRepository repository,
    String walkId,
  ) {
    if (repository.maybeWalkById(walkId) == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Walk is no longer available')),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WalkDetailsScreen(walkId: walkId),
      ),
    );
  }

  void _openProfile(BuildContext context, String userId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PublicProfileScreen(userId: userId),
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  final WalkNotification notification;
  final VoidCallback? onOpen;
  final String openLabel;
  final VoidCallback? onApprove;
  final VoidCallback? onReject;

  const _NotificationCard({
    required this.notification,
    required this.onOpen,
    this.openLabel = 'Open Walk',
    this.onApprove,
    this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    final showActions = onOpen != null || (onApprove != null && onReject != null);

    return DesignCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          ListTile(
            leading: Icon(
              Icons.notifications_outlined,
              color: notification.isRead ? AppColors.mutedText : AppColors.primary,
            ),
            title: Text(
              notification.title,
              style: TextStyle(
                fontWeight: notification.isRead ? FontWeight.normal : FontWeight.bold,
              ),
            ),
            subtitle: Text(
              '${notification.body}\n${DateFormat.MMMd().add_jm().format(notification.createdAt)}',
              style: TextStyle(
                fontWeight: notification.isRead ? FontWeight.normal : FontWeight.w600,
              ),
            ),
            isThreeLine: true,
            onTap: onOpen,
          ),
          if (showActions)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                children: [
                  if (onOpen != null)
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: onOpen,
                        icon: const Icon(Icons.open_in_new),
                        label: Text(openLabel),
                      ),
                    ),
                  if (onApprove != null && onReject != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton(
                            onPressed: onApprove,
                            child: const Text('Approve'),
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
                ],
              ),
            ),
        ],
      ),
    );
  }
}
