import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import 'design_shell.dart';

class StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return DesignCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          IconBadge(
            icon: icon,
            color: AppColors.primary,
            backgroundColor: AppColors.primarySoft,
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
          ),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.mutedText,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
