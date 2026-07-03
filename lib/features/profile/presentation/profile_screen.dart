import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../data/models/user_profile.dart';
import '../../../data/repositories/local_walk_repository.dart';
import '../../../shared/widgets/design_shell.dart';
import '../../community_guide/presentation/community_guide_screen.dart';
import '../../metrics/presentation/metrics_dashboard_screen.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = context.watch<LocalWalkRepository>();
    final profile = repository.currentProfile;

    if (profile == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      body: DesignShell(
        padding: EdgeInsets.zero,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            ModernHeader(
              title: 'Profile',
              subtitle: 'What information exists in my profile and who can see it?',
              showNotificationAction: true,
              trailing: IconButton(
                onPressed: () => repository.logout(),
                icon: const Icon(Icons.logout, color: Colors.white),
              ),
              child: _ProfileHeaderInfo(profile: profile),
            ),
            Transform.translate(
              offset: const Offset(0, -24),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 132),
                child: Column(
                  children: [
                    ActionRowCard(
                      icon: Icons.settings_outlined,
                      title: 'Edit Profile',
                      subtitle: 'Update fields and visibility.',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const EditProfileScreen(),
                          ),
                        );
                      },
                    ),
                    ActionRowCard(
                      icon: Icons.verified_user_outlined,
                      title: 'Community Guidelines',
                      subtitle: 'Review expected walk behavior.',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const CommunityGuideScreen(),
                          ),
                        );
                      },
                    ),
                    ActionRowCard(
                      icon: Icons.insights_outlined,
                      title: 'Metrics Dashboard',
                      subtitle: 'Reliability and participation history.',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const MetricsDashboardScreen(),
                          ),
                        );
                      },
                    ),
                    SectionCard(
                      title: 'Participation Status',
                      children: [
                        _DetailTile(
                          icon: profile.profileHidden
                              ? Icons.pause_circle_outline
                              : Icons.directions_walk,
                          label: 'Status',
                          value: profile.participationStatus,
                          visible: true,
                        ),
                      ],
                    ),
                    SectionCard(
                      title: 'Identity',
                      children: [
                        _DetailTile(
                          icon: Icons.person_outline,
                          label: 'Full Name',
                          value: profile.fullName.isEmpty
                              ? 'Not provided'
                              : profile.fullName,
                          visible: true,
                          alwaysPrivate: true,
                        ),
                        _DetailTile(
                          icon: Icons.badge_outlined,
                          label: 'Display Name',
                          value: profile.alias,
                          visible: profile.aliasVisible,
                        ),
                        _DetailTile(
                          icon: Icons.email_outlined,
                          label: 'Email',
                          value: profile.email,
                          visible: true,
                          alwaysPrivate: true,
                        ),
                        _DetailTile(
                          icon: Icons.calendar_month_outlined,
                          label: 'Member Since',
                          value: DateFormat.yMMMd().format(profile.memberSince),
                          visible: true,
                        ),
                      ],
                    ),
                    SectionCard(
                      title: 'Profile Information',
                      children: [
                        _ChipList(
                          label: 'Walking Goals',
                          values: profile.walkingGoals,
                          visible: profile.walkingGoalsVisible,
                        ),
                        _DetailTile(
                          icon: Icons.volunteer_activism,
                          label: AppConstants.relationshipIntentQuestion,
                          value: profile.relationshipIntent,
                          visible: profile.relationshipIntentVisible,
                        ),
                        _ChipList(
                          label: 'Interests',
                          values: profile.interests,
                          visible: profile.interestsVisible,
                        ),
                        _ChipList(
                          label: 'Languages',
                          values: profile.languages,
                          visible: profile.languagesVisible,
                        ),
                        _DetailTile(
                          icon: Icons.cake_outlined,
                          label: 'Date of Birth',
                          value: profile.dateOfBirth == null
                              ? 'Not provided'
                              : DateFormat.yMMMd().format(profile.dateOfBirth!),
                          visible: true,
                          alwaysPrivate: true,
                        ),
                        _DetailTile(
                          icon: Icons.timeline_outlined,
                          label: 'Age Display',
                          value: profile.displayAge,
                          visible: profile.dateOfBirthVisible &&
                              profile.ageVisibility != AgeVisibility.hidden,
                        ),
                        _DetailTile(
                          icon: Icons.wc_outlined,
                          label: 'Gender',
                          value: profile.gender,
                          visible: profile.genderVisible,
                        ),
                        _ChipList(
                          label: 'Accessibility Needs & Preferences',
                          values: profile.accessibilityPreferences,
                          visible: profile.accessibilityPreferences.isNotEmpty,
                        ),
                      ],
                    ),
                    SectionCard(
                      title: 'Participation Ratings',
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.thumb_up_alt_outlined,
                              color: AppColors.success,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${profile.positiveRatingCount} positive ratings',
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _ChipList(
                          label: 'Positive Notes',
                          values: profile.positiveRatingTags,
                          visible: true,
                        ),
                      ],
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

class _ProfileHeaderInfo extends StatelessWidget {
  final UserProfile profile;

  const _ProfileHeaderInfo({required this.profile});

  String get _initials {
    final source = profile.alias.isNotEmpty ? profile.alias : profile.fullName;
    final parts = source.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'U';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 68,
          height: 68,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              _initials,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 25,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                profile.alias,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                profile.participationStatus,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DetailTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool visible;
  final bool alwaysPrivate;

  const _DetailTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.visible,
    this.alwaysPrivate = false,
  });

  @override
  Widget build(BuildContext context) {
    final color =
        visible || alwaysPrivate ? AppColors.text : AppColors.mutedText;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!alwaysPrivate) ...[
            Icon(
              visible
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              size: 18,
              color: visible ? AppColors.primary : AppColors.mutedText,
            ),
            const SizedBox(width: 8),
          ],
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          SizedBox(
            width: 118,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.mutedText),
            ),
          ),
          Expanded(
            child: Text(
              visible || alwaysPrivate ? value : '',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChipList extends StatelessWidget {
  final String label;
  final List<String> values;
  final bool visible;

  const _ChipList({
    required this.label,
    required this.values,
    required this.visible,
  });

  @override
  Widget build(BuildContext context) {
    if (!visible) {
      return _DetailTile(
        icon: Icons.label_outline,
        label: label,
        value: '',
        visible: false,
      );
    }
    if (values.isEmpty) {
      return _DetailTile(
        icon: Icons.label_outline,
        label: label,
        value: 'None',
        visible: visible,
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                visible
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 18,
                color: visible ? AppColors.primary : AppColors.mutedText,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(color: AppColors.mutedText),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: values.map((item) {
              return Chip(
                label: Text(item),
                labelStyle: TextStyle(
                  color: visible ? null : AppColors.mutedText,
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
