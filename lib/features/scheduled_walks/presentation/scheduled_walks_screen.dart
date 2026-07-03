import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/local_walk_repository.dart';
import '../../../shared/widgets/design_shell.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/walk_card.dart';
import '../../walk_details/presentation/walk_details_screen.dart';

class ScheduledWalksScreen extends StatelessWidget {
  const ScheduledWalksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = context.watch<LocalWalkRepository>();
    final walks = repository.scheduledWalks();

    return Scaffold(
      body: DesignShell(
        padding: EdgeInsets.zero,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const ModernHeader(
              title: 'Scheduled Walks',
              subtitle: 'Pending, scheduled, and active walks.',
              showNotificationAction: true,
            ),
            Transform.translate(
              offset: const Offset(0, -24),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 132),
                child: Column(
                  children: [
                    if (walks.isEmpty)
                      const EmptyState(
                        icon: Icons.event_busy_outlined,
                        title: 'No scheduled walks',
                        message: 'Find a walk or propose a new one.',
                      ),
                    ...walks.map(
                      (walk) {
                        final pending = walk.joinRequestIds.contains(
                          LocalWalkRepository.currentUserId,
                        );
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: WalkCard(
                            walk: walk,
                            statusLabel: pending ? 'Waiting for host' : null,
                            actionLabel:
                                pending ? 'Cancel request' : 'Open Walk',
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
}
