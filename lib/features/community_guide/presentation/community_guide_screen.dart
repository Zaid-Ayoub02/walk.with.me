import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/design_shell.dart';

const communityGuideItems = [
  'Joining a walk is always voluntary.',
  'You may decline, cancel, or leave a walk at any time.',
  'Be courteous and respectful of others and their personal boundaries.',
  'Walk on campus only.',
  'Meet at designated points.',
  'Stay on the agreed walking route.',
  'Do not pressure others to share personal information or continue walking.',
  'Help make every walk a positive experience for everyone.',
  'Follow university policies while using Walk With Me.',
];

class CommunityGuideScreen extends StatelessWidget {
  const CommunityGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DesignShell(
        padding: EdgeInsets.zero,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            ModernHeader(
              title: 'Community Guide',
              subtitle: 'Simple rules before every walk starts.',
              showNotificationAction: true,
              trailing: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back, color: Colors.white),
              ),
            ),
            Transform.translate(
              offset: const Offset(0, -24),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 34),
                child: SectionCard(
                  title: 'Guide',
                  children: communityGuideItems
                      .map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.check_circle_outline,
                                color: AppColors.success,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  item,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<bool> showCommunityGuideDialog(BuildContext context) async {
  final accepted = await showDialog<bool>(
    context: context,
    builder: (context) => const _CommunityGuideDialog(),
  );
  return accepted ?? false;
}

class _CommunityGuideDialog extends StatelessWidget {
  const _CommunityGuideDialog();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Community Guide'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: communityGuideItems
              .map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.check_circle_outline,
                        color: AppColors.success,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text(item)),
                    ],
                  ),
                ),
              )
              .toList(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: () => Navigator.pop(context, true),
          icon: const Icon(Icons.check_circle_outline),
          label: const Text('Accept & Start'),
        ),
      ],
    );
  }
}
