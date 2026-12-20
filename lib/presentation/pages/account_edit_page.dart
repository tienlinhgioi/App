import 'package:flutter/material.dart';
import '../../data/datasources/user_remote_datasource.dart';
import '../../locator.dart';

/// Sua thong tin ca nhan: name / gender / level_type (nhu account_edit_page goc).
class AccountEditPage extends StatefulWidget {
  const AccountEditPage({super.key});

  @override
  State<AccountEditPage> createState() => _AccountEditPageState();
}

class _AccountEditPageState extends State<AccountEditPage> {
  final UserRemoteDataSource _userDs = sl<UserRemoteDataSource>();
  final TextEditingController _nameCtrl = TextEditingController();

  static const List<String> _genders = ['Nam', 'Nữ', 'Khác'];
  static const List<String> _levels = ['Bình Thường', 'Lữ khách', 'Lãng khách', 'Tinh Không', 'Ma Vương'];

  String _gender = _genders.first;
  String _levelType = _levels.first;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final data = await _userDs.getUserData(forceRefresh: true);
      final rawGender = data['gender']?.toString() ?? '';
      final rawLevel = data['level_type']?.toString() ?? '';
      if (!mounted) return;
      setState(() {
        _nameCtrl.text = (data['name'] ?? data['username'] ?? '').toString();
        if (rawGender == '1' || rawGender.toLowerCase() == 'female') _gender = _genders[1];
        if (rawGender == '2' || rawGender.toLowerCase() == 'other') _gender = _genders[2];
        final idx = int.tryParse(rawLevel);
        if (idx != null && idx >= 0 && idx < _levels.length) _levelType = _levels[idx];
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Nhập tên hiển thị')));
      return;
    }
    setState(() => _saving = true);
    try {
      final res = await _userDs.userUpdate(
        name: name,
        gender: _genders.indexOf(_gender).toString(),
        levelType: _levels.indexOf(_levelType).toString(),
      );
      if (!mounted) return;
      final ok = res['status'] == true || res.isEmpty;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ok ? 'Đã lưu thông tin' : 'Lưu thông tin thất bại')),
      );
      if (ok) Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lưu thông tin thất bại')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sửa thông tin')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Tên hiển thị',
                      prefixIcon: Icon(Icons.person_outline),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 18),
                  DropdownButtonFormField<String>(
                    value: _gender,
                    decoration: const InputDecoration(labelText: 'Giới tính', border: OutlineInputBorder()),
                    items: _genders.map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
                    onChanged: (v) => setState(() => _gender = v ?? _genders.first),
                  ),
                  const SizedBox(height: 18),
                  DropdownButtonFormField<String>(
                    value: _levelType,
                    decoration: const InputDecoration(labelText: 'Loại cấp bậc', border: OutlineInputBorder()),
                    items: _levels.map((l) => DropdownMenuItem(value: l, child: Text(l))).toList(),
                    onChanged: (v) => setState(() => _levelType = v ?? _levels.first),
                  ),
                  const Spacer(),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Lưu'),
                  ),
                ],
              ),
            ),
    );
  }
}
