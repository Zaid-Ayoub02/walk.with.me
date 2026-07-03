import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../data/models/walk.dart';
import '../../data/models/walk_status.dart';
import 'design_shell.dart';

class WalkCard extends StatelessWidget {
  final Walk walk;
  final VoidCallback? onTap;
  final String actionLabel;
  final String? statusLabel;

  const WalkCard({
    super.key,
    required this.walk,
    this.onTap,
    this.actionLabel = 'View Details',
    this.statusLabel,
  });

  @override
  Widget build(BuildContext context) {
    return DesignCard(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          walk.availabilityLabel,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w900,
                                  ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _StatusPill(
                      status: walk.status,
                      label: statusLabel,
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${walk.durationLabel} | ${walk.pace} | ${walk.meetingPoint}',
                    style: const TextStyle(
                      color: AppColors.mutedText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: actionLabel,
            child: const Icon(Icons.chevron_right, color: AppColors.mutedText),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final WalkStatus status;
  final String? label;

  const _StatusPill({
    required this.status,
    this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        label ?? status.label,
        style: const TextStyle(
          color: AppColors.primary,
          fontWeight: FontWeight.w900,
          fontSize: 11,
        ),
      ),
    );
  }
}
