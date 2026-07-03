import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/design_shell.dart';
import '../../../shared/widgets/floating_navigation.dart';
import '../../find_walk/presentation/find_walk_screen.dart';
import '../../profile/presentation/profile_screen.dart';
import '../../propose_walk/presentation/propose_walk_screen.dart';
import '../../scheduled_walks/presentation/scheduled_walks_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;
  bool _showMyProposalsInFind = false;

  List<Widget> get _pages => [
        HomeDashboard(onOpen: _openTab),
        FindWalkScreen(
          key: ValueKey(_showMyProposalsInFind),
          showMyProposals: _showMyProposalsInFind,
        ),
        ProposeWalkScreen(
          onOpenMyProposals: () {
            setState(() {
              _showMyProposalsInFind = true;
              _index = 1;
            });
          },
        ),
        const ScheduledWalksScreen(),
        const ProfileScreen(),
      ];

  void _openTab(int value) {
    setState(() {
      if (value == 1) _showMyProposalsInFind = false;
      _index = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        _pages[_index],
        FloatingNavigation(
          selectedIndex: _index,
          onChanged: _openTab,
        ),
      ],
    );
  }
}

class HomeDashboard extends StatelessWidget {
  final ValueChanged<int> onOpen;

  const HomeDashboard({
    super.key,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DesignShell(
        padding: EdgeInsets.zero,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const ModernHeader(
              title: 'Walk With Me',
              subtitle: 'What would you like to do next?',
              showNotificationAction: true,
            ),
            Transform.translate(
              offset: const Offset(0, -24),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 132),
                child: Column(
                  children: [
                    _PrimaryActionCard(
                      title: 'Propose a Walk',
                      subtitle:
                          'Share your availability and let others request to join.',
                      icon: Icons.add_location_alt_outlined,
                      onTap: () => onOpen(2),
                    ),
                    _PrimaryActionCard(
                      title: 'Find a Walk',
                      subtitle: 'Browse walk opportunities and request to join.',
                      icon: Icons.search,
                      onTap: () => onOpen(1),
                    ),
                    ActionRowCard(
                      title: 'Scheduled Walks',
                      subtitle: 'Accepted walks, nearest first.',
                      icon: Icons.event_available_outlined,
                      onTap: () => onOpen(3),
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

class _PrimaryActionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _PrimaryActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return DesignCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: AppColors.primary, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppColors.mutedText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.mutedText),
        ],
      ),
    );
  }
}
