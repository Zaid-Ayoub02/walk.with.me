import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../data/models/metrics.dart';
import '../../../data/models/walk.dart';
import '../../../data/models/walk_status.dart';
import '../../../data/repositories/local_walk_repository.dart';
import '../../../shared/widgets/design_shell.dart';

class MetricsDashboardScreen extends StatelessWidget {
  const MetricsDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = context.watch<LocalWalkRepository>();
    final metrics = repository.metrics;
    final history = repository.participationHistory();

    return Scaffold(
      body: DesignShell(
        padding: EdgeInsets.zero,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const ModernHeader(
              title: 'Metrics Dashboard',
              subtitle: 'Participation history from completed walk lifecycle.',
              showNotificationAction: true,
            ),
            Transform.translate(
              offset: const Offset(0, -24),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 132),
                child: Column(
                  children: [
                    _ReliabilityCard(metrics: metrics),
                    SectionCard(
                      title: 'Walk Lifecycle',
                      children: [
                        _MetricGrid(metrics: metrics),
                      ],
                    ),
                    SectionCard(
                      title: 'Participation History',
                      children: history.isEmpty
                          ? const [
                              Text(
                                'No participation history yet.',
                                style: TextStyle(color: AppColors.mutedText),
                              ),
                            ]
                          : history.map((walk) => _HistoryTile(walk: walk)).toList(),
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

class _ReliabilityCard extends StatelessWidget {
  final Metrics metrics;

  const _ReliabilityCard({required this.metrics});

  @override
  Widget build(BuildContext context) {
    return DesignCard(
      child: Row(
        children: [
          Expanded(
            child: _SummaryMetric(
              icon: Icons.verified_outlined,
              label: 'Reliability',
              value: '${(metrics.reliability * 100).round()}%',
            ),
          ),
          Container(width: 1, height: 48, color: AppColors.border),
          Expanded(
            child: _SummaryMetric(
              icon: Icons.workspace_premium_outlined,
              label: 'Points',
              value: metrics.ceuGained.toStringAsFixed(
                metrics.ceuGained == metrics.ceuGained.roundToDouble() ? 0 : 2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _SummaryMetric({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconBadge(
          icon: icon,
          color: AppColors.primary,
          backgroundColor: AppColors.primarySoft,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label.toUpperCase(),
                style: const TextStyle(
                  color: AppColors.mutedText,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MetricGrid extends StatelessWidget {
  final Metrics metrics;

  const _MetricGrid({required this.metrics});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _MetricTile(
                label: 'Scheduled Walks',
                value: '${metrics.scheduledWalks}',
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _MetricTile(
                label: 'Completed Walks',
                value: '${metrics.completedWalks}',
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _MetricTile(label: 'No-Shows', value: '${metrics.noShows}'),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _MetricTile(
                label: 'Committed Walks',
                value: '${metrics.committedWalks}',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;

  const _MetricTile({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.mutedText,
            fontWeight: FontWeight.w600,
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
    );
  }
}

class _HistoryTile extends StatelessWidget {
  final Walk walk;

  const _HistoryTile({required this.walk});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const CircleAvatar(child: Icon(Icons.directions_walk)),
      title: Text(walk.displayTitle),
      subtitle: Text('${DateFormat.yMMMd().format(walk.startTime)} - ${walk.status.label}'),
      trailing: Text('${walk.durationMinutes} min'),
    );
  }
}
