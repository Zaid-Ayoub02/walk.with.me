import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../data/repositories/local_walk_repository.dart';
import '../../../shared/widgets/design_shell.dart';
import 'admin_users_screen.dart';
import 'admin_walks_screen.dart';
import 'admin_reports_screen.dart';
import 'admin_metrics_screen.dart';
import 'admin_app_settings_screen.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = context.watch<LocalWalkRepository>();

    return Scaffold(
      body: DesignShell(
        padding: EdgeInsets.zero,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            ModernHeader(
              title: 'Admin Command Center',
              subtitle: 'Control hub for Walk With Me campus operations.',
              trailing: IconButton(
                tooltip: 'Log out',
                onPressed: () => repository.logout(),
                icon: const Icon(Icons.logout, color: Colors.white),
              ),
            ),
            Transform.translate(
              offset: const Offset(0, -24),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Column(
                  children: [
                    _AdminHubCard(
                      title: 'User Management',
                      subtitle: 'Edit profiles, manage bans, and delete accounts.',
                      icon: Icons.people_alt_outlined,
                      color: Colors.blue,
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminUsersScreen())),
                    ),
                    _AdminHubCard(
                      title: 'Walk Operations',
                      subtitle: 'Monitor active walks and manage schedules.',
                      icon: Icons.directions_walk,
                      color: Colors.green,
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminWalksScreen())),
                    ),
                    _AdminHubCard(
                      title: 'Safety & Reports',
                      subtitle: 'Review user-submitted concerns and issues.',
                      icon: Icons.security,
                      color: Colors.red,
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminReportsScreen())),
                    ),
                    _AdminHubCard(
                      title: 'System Metrics',
                      subtitle: 'View global usage statistics and CU history.',
                      icon: Icons.bar_chart,
                      color: Colors.orange,
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminMetricsScreen())),
                    ),
                    _AdminHubCard(
                      title: 'App Settings & Logic',
                      subtitle: 'Edit options, timing, and point calculations.',
                      icon: Icons.settings,
                      color: Colors.purple,
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminAppSettingsScreen())),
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

class _AdminHubCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _AdminHubCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return DesignCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 30),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                Text(subtitle, style: const TextStyle(color: AppColors.mutedText, fontSize: 13)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.mutedText),
        ],
      ),
    );
  }
}
