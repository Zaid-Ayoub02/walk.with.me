import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import 'design_shell.dart';

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const EmptyState({
    super.key,
    this.icon = Icons.info_outline,
    required this.title,
    this.message = '',
  });

  @override
  Widget build(BuildContext context) {
    return DesignCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          IconBadge(
            icon: icon,
            color: AppColors.primary,
            backgroundColor: AppColors.primarySoft,
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
          if (message.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.mutedText),
            ),
          ],
        ],
      ),
    );
  }
}
