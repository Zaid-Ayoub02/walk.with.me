import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';

class VisibleField extends StatelessWidget {
  final bool visible;
  final ValueChanged<bool> onChanged;
  final Widget child;

  const VisibleField({
    super.key,
    required this.visible,
    required this.onChanged,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: child),
        const SizedBox(width: 8),
        IconButton(
          tooltip: 'Visibility',
          onPressed: () => onChanged(!visible),
          icon: Icon(
            visible ? Icons.visibility_outlined : Icons.visibility_off_outlined,
            color: visible ? AppColors.primary : AppColors.mutedText,
          ),
        ),
      ],
    );
  }
}

class GoalMultiSelect extends StatelessWidget {
  final Set<String> selected;
  final void Function(String goal, bool selected) onChanged;

  const GoalMultiSelect({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final available = AppConstants.goals
        .where((goal) => !selected.contains(goal))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'You can select more than one walking goal.',
          style: TextStyle(color: AppColors.mutedText),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: available.isEmpty
                ? null
                : () => _showGoalPicker(context, available),
            icon: const Icon(Icons.playlist_add_outlined),
            label: Text(
              available.isEmpty ? 'All Goals Selected' : 'Select Walking Goal',
            ),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: selected.map((goal) {
            return InputChip(
              label: Text(goal),
              onDeleted: selected.length > 1
                  ? () => onChanged(goal, false)
                  : null,
            );
          }).toList(),
        ),
      ],
    );
  }

  void _showGoalPicker(BuildContext context, List<String> available) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Select Walking Goal',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 8),
                ...available.map(
                  (goal) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.flag_outlined,
                      color: AppColors.primary,
                    ),
                    title: Text(goal),
                    onTap: () {
                      Navigator.pop(context);
                      onChanged(goal, true);
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class InterestCategorySelector extends StatelessWidget {
  final Set<String> selected;
  final String query;
  final ValueChanged<String> onQueryChanged;
  final void Function(String interest, bool selected) onChanged;

  const InterestCategorySelector({
    super.key,
    required this.selected,
    required this.query,
    required this.onQueryChanged,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _showInterestPicker(context),
            icon: const Icon(Icons.favorite_border),
            label: Text(
              selected.isEmpty
                  ? 'Select Interests'
                  : '${selected.length} interests selected',
            ),
          ),
        ),
        if (selected.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: selected.map((interest) {
              return InputChip(
                label: Text(interest),
                onDeleted: () => onChanged(interest, false),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }

  void _showInterestPicker(BuildContext context) {
    var sheetQuery = query;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final normalizedQuery = sheetQuery.trim().toLowerCase();
            final visibleCategories = AppConstants.interestCategories.entries
                .map((entry) {
                  final options = entry.value.where((interest) {
                    return normalizedQuery.isEmpty ||
                        interest.toLowerCase().contains(normalizedQuery) ||
                        entry.key.toLowerCase().contains(normalizedQuery);
                  }).toList();
                  return MapEntry(entry.key, options);
                })
                .where((entry) => entry.value.isNotEmpty)
                .toList();

            return SafeArea(
              child: SizedBox(
                height: MediaQuery.of(context).size.height * .78,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Select Interests',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w900),
                            ),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Done'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        decoration: const InputDecoration(
                          labelText: 'Search interests',
                          prefixIcon: Icon(Icons.search),
                        ),
                        onChanged: (value) {
                          onQueryChanged(value);
                          setSheetState(() => sheetQuery = value);
                        },
                      ),
                      const SizedBox(height: 14),
                      Expanded(
                        child: ListView(
                          children: [
                            if (visibleCategories.isEmpty)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 18),
                                child: Text(
                                  'No interests found.',
                                  style: TextStyle(
                                    color: AppColors.mutedText,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ...visibleCategories.map((entry) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      entry.key,
                                      style: const TextStyle(
                                        color: AppColors.mutedText,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: entry.value.map((interest) {
                                        return FilterChip(
                                          label: Text(interest),
                                          selected:
                                              selected.contains(interest),
                                          onSelected: (value) async {
                                            if (value &&
                                                _isOtherOption(interest)) {
                                              final custom =
                                                  await _askOtherText(
                                                context,
                                                '${entry.key} interest',
                                              );
                                              if (custom == null) return;
                                              onChanged(custom, true);
                                            } else {
                                              onChanged(interest, value);
                                            }
                                            setSheetState(() {});
                                          },
                                        );
                                      }).toList(),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class LanguageSelector extends StatelessWidget {
  final Set<String> selected;
  final void Function(String language, bool selected) onChanged;

  const LanguageSelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Languages',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: AppConstants.languages.map((language) {
            final active = selected.contains(language);
            return FilterChip(
              label: Text(language),
              selected: active,
              onSelected: (value) async {
                if (value && _isOtherOption(language)) {
                  final custom = await _askOtherText(context, 'language');
                  if (custom == null) return;
                  onChanged(custom, true);
                  return;
                }
                onChanged(language, value);
              },
            );
          }).toList(),
        ),
      ],
    );
  }
}

class AccessibilitySelector extends StatelessWidget {
  final Set<String> selected;
  final void Function(String value) onChanged;
  final void Function(String value) onRemove;

  const AccessibilitySelector({
    super.key,
    required this.selected,
    required this.onChanged,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _showAccessibilityPicker(context),
            icon: const Icon(Icons.accessibility_new_outlined),
            label: Text(
              selected.isEmpty
                  ? 'Select Accessibility Needs & Preferences'
                  : '${selected.length} preferences selected',
            ),
          ),
        ),
        if (selected.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: selected.map((item) {
              return InputChip(
                label: Text(item),
                onDeleted: () => onRemove(item),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }

  void _showAccessibilityPicker(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              child: SizedBox(
                height: MediaQuery.of(context).size.height * .68,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Accessibility Needs & Preferences',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w900),
                            ),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Done'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: ListView(
                          children: AppConstants.accessibilityOptions.map(
                            (option) {
                              final isSelected = selected.contains(option);
                              return CheckboxListTile(
                                contentPadding: EdgeInsets.zero,
                                value: isSelected,
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                                title: Text(option),
                                onChanged: (_) async {
                                  if (selected.contains(option)) {
                                    onRemove(option);
                                  } else if (_isOtherOption(option)) {
                                    final custom = await _askOtherText(
                                      context,
                                      'accessibility need or preference',
                                    );
                                    if (custom == null) return;
                                    onChanged(custom);
                                  } else {
                                    onChanged(option);
                                  }
                                  setSheetState(() {});
                                },
                              );
                            },
                          ).toList(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

bool _isOtherOption(String value) {
  return value.trim().toLowerCase() == 'other...';
}

Future<String?> _askOtherText(BuildContext context, String label) async {
  final controller = TextEditingController();
  final formKey = GlobalKey<FormState>();
  final result = await showDialog<String>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: Text('Enter $label'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: label),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please write the other value.';
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(context, controller.text.trim());
            },
            child: const Text('Add'),
          ),
        ],
      );
    },
  );
  controller.dispose();
  return result;
}
