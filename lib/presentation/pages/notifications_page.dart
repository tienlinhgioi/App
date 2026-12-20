import 'package:flutter/material.dart';
import '../../data/datasources/user_remote_datasource.dart';
import '../../locator.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final _userDs = sl<UserRemoteDataSource>();
  List<dynamic> _items = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await _userDs.getNotifications();
      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Cần đăng nhập để xem thông báo.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Thông báo'),
        actions: [
          IconButton(
            icon: const Icon(Icons.done_all),
            tooltip: 'Đánh dấu đã đọc',
            onPressed: () async {
              try {
                await _userDs.markAllNotificationsRead();
                await _load();
              } catch (_) {}
            },
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : _items.isEmpty
                  ? const Center(child: Text('Không có thông báo mới'))
                  : ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: _items.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, i) {
                        final item = _items[i] is Map ? _items[i] as Map : const {};
                        return ListTile(
                          leading: const Icon(Icons.notifications_outlined),
                          title: Text((item['title'] ?? item['message'] ?? 'Thông báo').toString()),
                          subtitle: Text((item['time'] ?? '').toString()),
                        );
                      },
                    ),
    );
  }
}
