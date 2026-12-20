import 'package:flutter/material.dart';
import '../../data/datasources/user_remote_datasource.dart';
import '../../locator.dart';

/// Doi mat khau: POST /user/changePass {access_token, pass, newpass}.
class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final UserRemoteDataSource _userDs = sl<UserRemoteDataSource>();
  final TextEditingController _currentCtrl = TextEditingController();
  final TextEditingController _newCtrl = TextEditingController();
  final TextEditingController _confirmCtrl = TextEditingController();

  bool _saving = false;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final current = _currentCtrl.text;
    final next = _newCtrl.text;
    if (current.isEmpty || next.isEmpty) {
      _say('Nhập đủ mật khẩu hiện tại và mật khẩu mới');
      return;
    }
    if (next != _confirmCtrl.text) {
      _say('Mật khẩu xác nhận không khớp');
      return;
    }
    setState(() => _saving = true);
    try {
      final res = await _userDs.changePassword(
        currentPassword: current,
        newPassword: next,
      );
      final message = (res['message'] ?? res['msg'] ?? '').toString();
      final ok = res['status'] == true || res.isEmpty;
      if (!mounted) return;
      _say(message.isEmpty ? (ok ? 'Đã thay đổi mật khẩu' : 'Đổi mật khẩu thất bại') : message);
      if (ok) Navigator.of(context).pop();
    } catch (_) {
      _say('Đã có lỗi xảy ra');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _say(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Đổi mật khẩu')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _currentCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Mật khẩu hiện tại',
                prefixIcon: Icon(Icons.lock_outline),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _newCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Mật khẩu mới',
                prefixIcon: Icon(Icons.lock_reset_outlined),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _confirmCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Xác nhận mật khẩu mới',
                prefixIcon: Icon(Icons.lock_reset_outlined),
                border: OutlineInputBorder(),
              ),
            ),
            const Spacer(),
            FilledButton(
              onPressed: _saving ? null : _submit,
              child: _saving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Đổi mật khẩu'),
            ),
          ],
        ),
      ),
    );
  }
}
