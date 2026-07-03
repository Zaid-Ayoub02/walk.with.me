import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../data/models/user_profile.dart';
import '../../../data/repositories/local_walk_repository.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/design_shell.dart';
import 'profile_form_controls.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _fullName = TextEditingController();
  final _alias = TextEditingController();

  DateTime? _dateOfBirth;
  AgeVisibility _ageVisibility = AgeVisibility.fiveYearRange;
  String _gender = AppConstants.genders.last;
  String _relationshipIntent = AppConstants.relationshipIntentOptions.last;
  final Set<String> _walkingGoals = {};
  final Set<String> _interests = {};
  final Set<String> _languages = {};
  final Set<String> _accessibilityPreferences = {};

  bool _aliasVisible = true;
  bool _ageDisplayVisible = false;
  bool _genderVisible = true;
  bool _interestsVisible = true;
  bool _languagesVisible = true;
  bool _walkingGoalsVisible = true;
  bool _relationshipIntentVisible = false;
  bool _profileHidden = false;
  bool _saving = false;
  String _interestQuery = '';

  @override
  void initState() {
    super.initState();
    final profile = context.read<LocalWalkRepository>().currentProfile;
    if (profile != null) {
      _fullName.text = profile.fullName;
      _alias.text = profile.alias;
      _aliasVisible = profile.aliasVisible;
      _dateOfBirth = profile.dateOfBirth;
      _ageVisibility = profile.ageVisibility;
      _ageDisplayVisible = profile.dateOfBirthVisible;
      _gender = AppConstants.genders.contains(profile.gender)
          ? profile.gender
          : AppConstants.genders.last;
      _genderVisible = profile.genderVisible;
      _relationshipIntent =
          AppConstants.relationshipIntentOptions.contains(profile.relationshipIntent)
              ? profile.relationshipIntent
              : AppConstants.relationshipIntentOptions.last;
      _relationshipIntentVisible = profile.relationshipIntentVisible;
      _walkingGoals.addAll(profile.walkingGoals.isEmpty
          ? [AppConstants.goals.first]
          : profile.walkingGoals);
      _walkingGoalsVisible = profile.walkingGoalsVisible;
      _interests.addAll(profile.interests);
      _interestsVisible = profile.interestsVisible;
      _languages.addAll(profile.languages);
      _languagesVisible = profile.languagesVisible;
      _accessibilityPreferences.addAll(
        profile.accessibilityPreferences.where((item) => item != 'None'),
      );
      _profileHidden = profile.profileHidden;
    }
  }

  @override
  void dispose() {
    _fullName.dispose();
    _alias.dispose();
    super.dispose();
  }

  void _changeAccessibility(String value) {
    setState(() {
      _accessibilityPreferences.add(value);
    });
  }

  Future<void> _save() async {
    final repository = context.read<LocalWalkRepository>();
    final profile = repository.currentProfile;
    if (profile == null) return;
    if (_dateOfBirth == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Date of Birth is required.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await repository.updateProfile(
        profile.copyWith(
          fullName: _fullName.text.trim(),
          fullNameVisible: false,
          alias: _alias.text.trim(),
          aliasVisible: _aliasVisible,
          dateOfBirth: _dateOfBirth,
          ageVisibility: _ageVisibility,
          dateOfBirthVisible: _ageDisplayVisible,
          gender: _gender,
          genderVisible: _genderVisible,
          profileHidden: _profileHidden,
          interests: _interests.toList(),
          interestsVisible: _interestsVisible,
          languages: _languages.toList(),
          languagesVisible: _languagesVisible,
          walkingGoals: _walkingGoals.toList(),
          walkingGoalsVisible: _walkingGoalsVisible,
          accessibilityPreferences: _accessibilityPreferences.toList(),
          accessibilityVisible: _accessibilityPreferences.isNotEmpty,
          relationshipIntent: _relationshipIntent,
          relationshipIntentVisible: _relationshipIntentVisible,
        ),
      );
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
    if (mounted) setState(() => _saving = false);
  }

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
              title: 'Edit Profile',
              subtitle: 'Update profile information and field visibility.',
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
                child: Column(
                  children: [
                    SectionCard(
                      title: 'Identity',
                      children: [
                        _LockedProfileValue(
                          icon: Icons.person_outline,
                          label: 'Full Name',
                          value: _fullName.text,
                        ),
                        const SizedBox(height: 14),
                        VisibleField(
                          visible: _aliasVisible,
                          onChanged: (value) =>
                              setState(() => _aliasVisible = value),
                          child: AppTextField(
                            controller: _alias,
                            label: 'Display Name',
                            icon: Icons.badge_outlined,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _LockedProfileValue(
                          icon: Icons.cake_outlined,
                          label: 'Date of Birth',
                          value: _dateOfBirth == null
                              ? 'Not provided'
                              : DateFormat.yMMMd().format(_dateOfBirth!),
                        ),
                      ],
                    ),
                    SectionCard(
                      title: 'Profile Information',
                      children: [
                        VisibleField(
                          visible: _walkingGoalsVisible,
                          onChanged: (value) =>
                              setState(() => _walkingGoalsVisible = value),
                          child: GoalMultiSelect(
                            selected: _walkingGoals,
                            onChanged: (goal, selected) {
                              setState(() {
                                if (selected) {
                                  _walkingGoals.add(goal);
                                } else if (_walkingGoals.length > 1) {
                                  _walkingGoals.remove(goal);
                                }
                              });
                            },
                          ),
                        ),
                        const SizedBox(height: 14),
                        VisibleField(
                          visible: _relationshipIntentVisible,
                          onChanged: (value) => setState(
                            () => _relationshipIntentVisible = value,
                          ),
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            value: _relationshipIntent,
                            decoration: const InputDecoration(
                              labelText:
                                  AppConstants.relationshipIntentQuestion,
                              prefixIcon: Icon(Icons.volunteer_activism),
                            ),
                            items: AppConstants.relationshipIntentOptions
                                .map(
                                  (item) => DropdownMenuItem(
                                    value: item,
                                    child: Text(item),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _relationshipIntent = value);
                              }
                            },
                          ),
                        ),
                        const SizedBox(height: 14),
                        VisibleField(
                          visible: _interestsVisible,
                          onChanged: (value) =>
                              setState(() => _interestsVisible = value),
                          child: InterestCategorySelector(
                            selected: _interests,
                            query: _interestQuery,
                            onQueryChanged: (value) =>
                                setState(() => _interestQuery = value),
                            onChanged: (interest, selected) {
                              setState(() {
                                if (selected) {
                                  _interests.add(interest);
                                } else {
                                  _interests.remove(interest);
                                }
                              });
                            },
                          ),
                        ),
                        const SizedBox(height: 14),
                        VisibleField(
                          visible: _languagesVisible,
                          onChanged: (value) =>
                              setState(() => _languagesVisible = value),
                          child: LanguageSelector(
                            selected: _languages,
                            onChanged: (language, selected) {
                              setState(() {
                                if (selected) {
                                  _languages.add(language);
                                } else {
                                  _languages.remove(language);
                                }
                              });
                            },
                          ),
                        ),
                        const SizedBox(height: 14),
                        VisibleField(
                          visible: _ageDisplayVisible,
                          onChanged: (value) =>
                              setState(() => _ageDisplayVisible = value),
                          child: DropdownButtonFormField<AgeVisibility>(
                            value: _ageVisibility,
                            decoration: const InputDecoration(
                              labelText: 'Age Display',
                              prefixIcon: Icon(Icons.timeline_outlined),
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: AgeVisibility.hidden,
                                child: Icon(Icons.visibility_off_outlined),
                              ),
                              DropdownMenuItem(
                                value: AgeVisibility.exact,
                                child: Text('Exact Age'),
                              ),
                              DropdownMenuItem(
                                value: AgeVisibility.fiveYearRange,
                                child: Text('5-year intervals'),
                              ),
                              DropdownMenuItem(
                                value: AgeVisibility.tenYearRange,
                                child: Text('10-year intervals'),
                              ),
                            ],
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _ageVisibility = value);
                              }
                            },
                          ),
                        ),
                        const SizedBox(height: 14),
                        VisibleField(
                          visible: _genderVisible,
                          onChanged: (value) =>
                              setState(() => _genderVisible = value),
                          child: DropdownButtonFormField<String>(
                            value: repository.config.genders.contains(_gender)
                                ? _gender
                                : repository.config.genders.last,
                            decoration: const InputDecoration(
                              labelText: 'Gender',
                              prefixIcon: Icon(Icons.wc_outlined),
                            ),
                            items: repository.config.genders
                                .map(
                                  (item) => DropdownMenuItem(
                                    value: item,
                                    child: Text(item),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value != null) setState(() => _gender = value);
                            },
                          ),
                        ),
                        const SizedBox(height: 14),
                        AccessibilitySelector(
                          selected: _accessibilityPreferences,
                          onChanged: _changeAccessibility,
                          onRemove: (value) => setState(
                            () => _accessibilityPreferences.remove(value),
                          ),
                        ),
                      ],
                    ),
                    SectionCard(
                      title: 'Participation Status',
                      children: [
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          value: _profileHidden,
                          onChanged: (value) =>
                              setState(() => _profileHidden = value),
                          title: const Text(
                            'I am taking a break from Walk With Me',
                          ),
                          subtitle: const Text(
                            'This does not change individual field visibility.',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    AppButton(
                      text: 'Save Profile',
                      icon: Icons.save_outlined,
                      loading: _saving,
                      onPressed: _save,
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

class _LockedProfileValue extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _LockedProfileValue({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.mutedText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value.isEmpty ? 'Not provided' : value,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Verified identity field. It cannot be edited here.',
                  style: TextStyle(color: AppColors.mutedText, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
