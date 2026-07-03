import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/validators.dart';
import '../../../data/models/user_profile.dart';
import '../../../data/repositories/local_walk_repository.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/design_shell.dart';
import '../../profile/presentation/profile_form_controls.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullName = TextEditingController();
  final _alias = TextEditingController();

  DateTime? _dateOfBirth;
  AgeVisibility _ageVisibility = AgeVisibility.fiveYearRange;
  String _gender = AppConstants.genders.last;
  String _relationshipIntent = AppConstants.relationshipIntentOptions.last;
  final Set<String> _walkingGoals = {AppConstants.goals.first};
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
  void dispose() {
    _fullName.dispose();
    _alias.dispose();
    super.dispose();
  }

  Future<void> _pickDateOfBirth() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateOfBirth ?? DateTime(now.year - 18, now.month, now.day),
      firstDate: DateTime(now.year - 100),
      lastDate: DateTime(now.year - 16, now.month, now.day),
    );
    if (picked != null) setState(() => _dateOfBirth = picked);
  }

  void _changeAccessibility(String value) {
    setState(() {
      _accessibilityPreferences.add(value);
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_dateOfBirth == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Date of Birth is required.')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await context.read<LocalWalkRepository>().completeProfile(
            fullName: _fullName.text.trim(),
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
            profilePhotoUrl: '',
          );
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
    return Scaffold(
      body: DesignShell(
        padding: EdgeInsets.zero,
        child: Form(
          key: _formKey,
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              const ModernHeader(
                title: 'Create Profile',
                subtitle: 'Add profile information and choose who can see it.',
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
                          AppTextField(
                            controller: _fullName,
                            label: 'Full Name',
                            icon: Icons.person_outline,
                            validator: (value) => Validators.requiredField(
                              value,
                              'Full Name',
                            ),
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
                              validator: (value) => Validators.requiredField(
                                value,
                                'Display Name',
                              ),
                            ),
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
                                    (option) => DropdownMenuItem(
                                      value: option,
                                      child: Text(option),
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
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: _pickDateOfBirth,
                              icon: const Icon(Icons.cake_outlined),
                              label: Text(
                                _dateOfBirth == null
                                    ? 'Date of Birth'
                                    : '${_dateOfBirth!.month}/${_dateOfBirth!.day}/${_dateOfBirth!.year}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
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
                              value: _gender,
                              decoration: const InputDecoration(
                                labelText: 'Gender',
                                prefixIcon: Icon(Icons.wc_outlined),
                              ),
                              items: AppConstants.genders
                                  .map(
                                    (gender) => DropdownMenuItem(
                                      value: gender,
                                      child: Text(gender),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() => _gender = value);
                                }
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
                              'This pauses profile discovery without changing individual field visibility.',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      AppButton(
                        text: 'Go to Home',
                        icon: Icons.check_circle_outline,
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
      ),
    );
  }
}
