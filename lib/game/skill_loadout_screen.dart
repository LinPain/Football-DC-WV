import 'package:flutter/material.dart';
import '../services/dc_api.dart';
import 'skill_catalog.dart';

const _rolePositions = <String, List<String>>{
  'GK': ['GK'],
  'CB': ['CB'],
  'FB': ['LB', 'RB', 'LWB', 'RWB'],
  'MID_DEF': ['CDM', 'CM'],
  'MID_ATK': ['CAM', 'LM', 'RM'],
  'WINGER': ['LW', 'RW'],
  'STRIKER': ['ST'],
};

class SkillLoadoutScreen extends StatefulWidget {
  const SkillLoadoutScreen(
      {super.key, required this.api, required this.vietnamese});
  final DcApi api;
  final bool vietnamese;

  @override
  State<SkillLoadoutScreen> createState() => _SkillLoadoutScreenState();
}

class _SkillLoadoutScreenState extends State<SkillLoadoutScreen> {
  String _text(String en, String vi) => widget.vietnamese ? vi : en;
  String role = 'ST';
  Map<String, List<String>> byPosition = {};
  Map<String, List<String>> byPlayerId = {};
  bool loading = true;
  bool saving = false;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final result = await widget.api.getSkillLoadout();
      final raw = result['loadout']?['byPosition'];
      if (raw is Map) {
        byPosition = raw.map((key, value) => MapEntry(
              key.toString(),
              value is List
                  ? value.map((id) => id.toString()).toList()
                  : <String>[],
            ));
      }
      final players = result['loadout']?['byPlayerId'];
      if (players is Map) {
        byPlayerId = players.map((key, value) => MapEntry(
              key.toString(),
              value is List
                  ? value.map((id) => id.toString()).toList()
                  : <String>[],
            ));
      }
    } catch (e) {
      error = e.toString();
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> _save() async {
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final result = await widget.api.saveSkillLoadout({
        'byPosition': byPosition,
        'byPlayerId': byPlayerId,
      });
      final raw = result['loadout']?['byPosition'];
      if (raw is Map) {
        byPosition = raw.map((key, value) => MapEntry(
              key.toString(),
              value is List
                  ? value.map((id) => id.toString()).toList()
                  : <String>[],
            ));
      }
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(_text('Player skills saved', 'Đã lưu kỹ năng'))));
    } catch (e) {
      error = e.toString();
    }
    if (mounted) setState(() => saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final bucket = _rolePositions.entries
        .firstWhere((entry) => entry.value.contains(role))
        .key;
    final skills =
        mobileSkillCatalog.where((skill) => skill['role'] == bucket).toList();
    final equipped = byPosition[role] ?? const <String>[];
    return Scaffold(
      appBar: AppBar(title: Text(_text('Player skills', 'Kỹ năng cầu thủ'))),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: const EdgeInsets.all(18), children: [
              Text(
                  _text(
                      'Choose up to 3 skills for each position. Your selection syncs with the game account.',
                      'Chọn tối đa 3 kỹ năng cho mỗi vị trí. Lựa chọn sẽ đồng bộ với tài khoản game.'),
                  style: const TextStyle(color: Color(0xff9aaba3))),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: role,
                decoration:
                    InputDecoration(labelText: _text('Position', 'Vị trí')),
                items: _rolePositions.values
                    .expand((positions) => positions)
                    .map((position) => DropdownMenuItem(
                        value: position, child: Text(position)))
                    .toList(),
                onChanged: (value) => setState(() => role = value ?? role),
              ),
              const SizedBox(height: 14),
              Text('${_text('EQUIPPED', 'ĐÃ CHỌN')} · ${equipped.length}/3',
                  style: const TextStyle(fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              ...skills.map((skill) {
                final id = skill['id']!;
                final active = equipped.contains(id);
                return Card(
                  child: CheckboxListTile(
                    value: active,
                    activeColor: const Color(0xffc7f36b),
                    title: Text(skill['name']!),
                    subtitle:
                        Text('${skill['effect']} · ${skill['description']}'),
                    onChanged: (checked) {
                      setState(() {
                        final next = [...equipped];
                        if (checked == true && next.length < 3) {
                          next.add(id);
                        } else if (checked != true) {
                          next.remove(id);
                        }
                        byPosition[role] = next;
                      });
                    },
                  ),
                );
              }),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(error!,
                      style: const TextStyle(color: Colors.redAccent)),
                ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: saving ? null : _save,
                icon: saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.save_outlined),
                label: Text(saving
                    ? _text('Saving…', 'Đang lưu…')
                    : _text('Save loadout', 'Lưu kỹ năng')),
              ),
            ]),
    );
  }
}
