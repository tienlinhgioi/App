import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/auth/google_auth.dart';
import '../../core/cache/local_cache_db.dart';
import '../../core/network/api_client.dart';
import '../../data/datasources/user_remote_datasource.dart';
import '../../locator.dart';
import 'account_edit_page.dart';
import 'change_password_page.dart';
import 'coin_page.dart';
import 'notifications_page.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final _prefs = sl<SharedPreferences>();
  final _userDs = sl<UserRemoteDataSource>();
  final _cacheDb = sl<LocalCacheDb>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  bool _loading = false;
  Map<String, dynamic>? _profile;
  String _version = '';

  bool get _loggedIn => (_prefs.getString(ApiClient.tokenKey) ?? '').isNotEmpty;

  @override
  void initState() {
    super.initState();
    if (_loggedIn) _loadProfile();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted) setState(() => _version = info.version);
    } catch (_) {}
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    try {
      final data = await _userDs.getUserData();
      if (!mounted) return;
      setState(() => _profile = data);
    } catch (_) {}
  }

  Future<void> _login() async {
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    if (email.isEmpty || pass.isEmpty) return;

    setState(() => _loading = true);
    try {
      final res = await _userDs.login(email, pass);
      final token = (res['token'] ?? res['access_token'] ?? '').toString();
      final guid = (res['userguid'] ?? res['guid'] ?? '').toString();
      if (token.isNotEmpty) {
        await _prefs.setString(ApiClient.tokenKey, token);
      }
      if (guid.isNotEmpty) {
        await _prefs.setString(UserRemoteDataSource.userGuidKey, guid);
      }
      if (!mounted) return;
      await _loadProfile();
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đăng nhập thành công!')));
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đăng nhập thất bại. Kiểm tra tài khoản/mật khẩu.')),
      );
    }
  }

  Future<void> _loginGoogle() async {
    if (!GoogleAuthConfig.isConfigured) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Chưa cấu hình Google Login (thiếu GOOGLE_SERVER_CLIENT_ID)')),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      final authCode = await sl<GoogleAuthService>().signInForAuthCode();
      if (authCode == null) {
        if (mounted) setState(() => _loading = false);
        return; // Nguoi dung huy
      }
      final res = await _userDs.loginGoogle(authCode);
      if (!mounted) return;
      await _loadProfile();
      setState(() => _loading = false);
      final message = (res['message'] ?? '').toString();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message.isEmpty ? 'Đăng nhập thành công!' : message)),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Đăng nhập Google thất bại: $e')),
      );
    }
  }

  Future<void> _logout() async {
    await _userDs.logout();
    await _prefs.remove(ApiClient.tokenKey);
    await _prefs.remove(UserRemoteDataSource.userGuidKey);
    if (!mounted) return;
    setState(() => _profile = null);
  }

  @override
  Widget build(BuildContext context) {
    final displayName = (_profile?['name'] ?? _profile?['username'] ?? (_loggedIn ? 'Thành viên' : 'Khách')).toString();

    return Scaffold(
      appBar: AppBar(title: const Text('Tài khoản')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 32,
                backgroundImage: AssetImage('assets/images/avatar.jpg'),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(displayName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    Text(
                      _loggedIn ? 'Đã đăng nhập' : 'Đăng nhập để đồng bộ bình luận & theo dõi',
                      style: const TextStyle(color: Colors.white60, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (!_loggedIn) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    TextField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.email_outlined)),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _passCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(labelText: 'Mật khẩu', prefixIcon: Icon(Icons.lock_outline)),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _loading ? null : _login,
                        child: _loading
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Text('Đăng nhập'),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _loading ? null : _loginGoogle,
                        icon: const Icon(Icons.login),
                        label: const Text('Đăng nhập bằng Google'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          ListTile(
            leading: const Icon(Icons.monetization_on_outlined, color: Colors.amber),
            title: const Text('Linh thạch (điểm danh / quay may mắn)'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const CoinPage()),
            ),
          ),
          if (_loggedIn) ...[
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Sửa thông tin tài khoản'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AccountEditPage()),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.password_outlined),
              title: const Text('Đổi mật khẩu'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ChangePasswordPage()),
              ),
            ),
          ],
          ListTile(
            leading: const Icon(Icons.notifications_outlined),
            title: const Text('Thông báo'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const NotificationsPage()),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.cleaning_services_outlined),
            title: const Text('Xóa bộ nhớ đệm (cache)'),
            onTap: () async {
              await _cacheDb.clearAllCache();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã xóa cache!')));
            },
          ),
          if (_loggedIn)
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.redAccent),
              title: const Text('Đăng xuất', style: TextStyle(color: Colors.redAccent)),
              onTap: _logout,
            ),
          const Divider(height: 28),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('Phiên bản'),
            subtitle: Text(
              _version.isEmpty
                  ? 'NetTruyen (không quảng cáo)'
                  : 'NetTruyen v$_version (không quảng cáo)',
            ),
          ),
        ],
      ),
    );
  }
}
