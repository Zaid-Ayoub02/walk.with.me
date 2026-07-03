import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../data/models/app_config.dart';
import '../../../data/repositories/local_walk_repository.dart';
import '../../../shared/widgets/design_shell.dart';

class AdminAppSettingsScreen extends StatefulWidget {
  const AdminAppSettingsScreen({super.key});

  @override
  State<AdminAppSettingsScreen> createState() => _AdminAppSettingsScreenState();
}

class _AdminAppSettingsScreenState extends State<AdminAppSettingsScreen> {
  late AppConfig _editedConfig;

  @override
  void initState() {
    super.initState();
    final repository = context.read<LocalWalkRepository>();
    _editedConfig = repository.config;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('App Settings & Logic'),
        backgroundColor: AppColors.primaryDark,
        foregroundColor: Colors.white,
      ),
      body: DesignShell(
        padding: EdgeInsets.zero,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _SectionHeader(title: 'Walk Intervals & Timing'),
            _NumericInput(
              label: 'Walk Rest Window (Hours)',
              value: _editedConfig.walkRestWindowHours,
              onChanged: (val) => _editedConfig = _updateConfig(walkRestWindowHours: val),
            ),
            _NumericInput(
              label: 'Max Walk Duration (Minutes)',
              value: _editedConfig.walkMaxDurationMinutes,
              onChanged: (val) => _editedConfig = _updateConfig(walkMaxDurationMinutes: val),
            ),
            _NumericInput(
              label: 'Extension Interval (Minutes)',
              value: _editedConfig.walkExtensionMinutes,
              onChanged: (val) => _editedConfig = _updateConfig(walkExtensionMinutes: val),
            ),
            const SizedBox(height: 20),
            _SectionHeader(title: 'List Options'),
            _ListManager(
              label: 'Meeting Points',
              items: _editedConfig.meetingPoints,
              onChanged: (newList) => setState(() => _editedConfig = _updateConfig(meetingPoints: newList)),
            ),
            _ListManager(
              label: 'Paces',
              items: _editedConfig.paces,
              onChanged: (newList) => setState(() => _editedConfig = _updateConfig(paces: newList)),
            ),
            _ListManager(
              label: 'Genders',
              items: _editedConfig.genders,
              onChanged: (newList) => setState(() => _editedConfig = _updateConfig(genders: newList)),
            ),
            const SizedBox(height: 20),
            _SectionHeader(title: 'Logic Multipliers'),
            ..._editedConfig.contextMultipliers.entries.map((e) => _NumericInput(
              label: 'Multiplier for "${e.key}"',
              value: e.value,
              onChanged: (val) {
                final newMap = Map<String, int>.from(_editedConfig.contextMultipliers);
                newMap[e.key] = val;
                setState(() => _editedConfig = _updateConfig(contextMultipliers: newMap));
              },
            )),
            const SizedBox(height: 30),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save),
              label: const Text('Save All Configuration'),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  AppConfig _updateConfig({
    List<String>? meetingPoints,
    List<String>? paces,
    List<String>? genders,
    int? walkRestWindowHours,
    int? walkMaxDurationMinutes,
    int? walkExtensionMinutes,
    Map<String, int>? contextMultipliers,
  }) {
    return AppConfig(
      meetingPoints: meetingPoints ?? _editedConfig.meetingPoints,
      paces: paces ?? _editedConfig.paces,
      genders: genders ?? _editedConfig.genders,
      allowedDomains: _editedConfig.allowedDomains,
      walkRestWindowHours: walkRestWindowHours ?? _editedConfig.walkRestWindowHours,
      walkMaxDurationMinutes: walkMaxDurationMinutes ?? _editedConfig.walkMaxDurationMinutes,
      walkExtensionMinutes: walkExtensionMinutes ?? _editedConfig.walkExtensionMinutes,
      walkExtensionApprovalCount: _editedConfig.walkExtensionApprovalCount,
      profileVisibilityCooldownHours: _editedConfig.profileVisibilityCooldownHours,
      contextMultipliers: contextMultipliers ?? _editedConfig.contextMultipliers,
      ratingMultipliers: _editedConfig.ratingMultipliers,
    );
  }

  Future<void> _save() async {
    try {
      await context.read<LocalWalkRepository>().updateAppConfig(_editedConfig);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('App configuration updated successfully')));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      child: Text(title.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 12)),
    );
  }
}

class _NumericInput extends StatelessWidget {
  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  const _NumericInput({required this.label, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: TextFormField(
        initialValue: value.toString(),
        keyboardType: TextInputType.number,
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
        onChanged: (val) {
          final parsed = int.tryParse(val);
          if (parsed != null) onChanged(parsed);
        },
      ),
    );
  }
}

class _ListManager extends StatelessWidget {
  final String label;
  final List<String> items;
  final ValueChanged<List<String>> onChanged;

  const _ListManager({required this.label, required this.items, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return DesignCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: items.map((item) => Chip(
              label: Text(item),
              onDeleted: () {
                final newList = List<String>.from(items)..remove(item);
                onChanged(newList);
              },
            )).toList(),
          ),
          TextButton.icon(
            onPressed: () => _addItem(context),
            icon: const Icon(Icons.add),
            label: Text('Add to $label'),
          ),
        ],
      ),
    );
  }

  void _addItem(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Add to $label'),
        content: TextField(controller: controller, decoration: const InputDecoration(hintText: 'Enter value')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              if (controller.text.isNotEmpty) {
                final newList = List<String>.from(items)..add(controller.text);
                onChanged(newList);
              }
              Navigator.pop(context);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}
