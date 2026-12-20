import 'package:flutter/material.dart';
import '../../data/datasources/user_remote_datasource.dart';
import '../../locator.dart';

/// Trang Linh thach: xem so du, diem danh, quay may man va lich su
/// (tuong duong coin_page.dart cua ban goc, bo quang cao).
class CoinPage extends StatefulWidget {
  const CoinPage({super.key});

  @override
  State<CoinPage> createState() => _CoinPageState();
}

class _CoinPageState extends State<CoinPage> {
  final UserRemoteDataSource _userDs = sl<UserRemoteDataSource>();

  Map<String, dynamic> _status = const {};
  List<dynamic> _logs = const [];
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (_userDs.isLogin) {
      _load();
    } else {
      setState(() => _loading = false);
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final status = await _userDs.coinStatus(forceRefresh: true);
      final logs = await _userDs.coinLogs();
      if (!mounted) return;
      setState(() {
        _status = status;
        _logs = logs;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _act(Future<Map<String, dynamic>> Function() action) async {
    setState(() => _busy = true);
    try {
      final res = await action();
      final message = (res['message'] ?? res['msg'] ?? '').toString();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message.isEmpty ? 'Thành công!' : message)),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Đã có lỗi xảy ra: $e')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _text(dynamic value, [String fallback = '—']) {
    if (value == null) return fallback;
    final s = value.toString();
    return s.isEmpty ? fallback : s;
  }

  @override
  Widget build(BuildContext context) {
    if (!_userDs.isLogin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Linh thạch')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text('Vui lòng đăng nhập trong tab Tài khoản để xem và nhận linh thạch.'),
          ),
        ),
      );
    }

    final coin = _text(_status['coin'] ?? _status['coins'], '0');
    final level = _text(_status['level'], '1');
    final point = _text(_status['point'], '0');
    final canSpin = _status['isSpin'] != false;
    final canCheckin = _status['isCheckin'] != false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Linh thạch'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loading ? null : _load,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Column(children: [Text(coin, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)), const Text('Linh thạch')]),
                          Column(children: [Text(level, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)), const Text('Cấp')]),
                          Column(children: [Text(point, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)), const Text('Điểm')]),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _busy || !canCheckin ? null : () => _act(_userDs.coinCheckin),
                          icon: const Icon(Icons.calendar_today_outlined),
                          label: Text(canCheckin ? 'Điểm danh' : 'Đã điểm danh'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _busy || !canSpin ? null : () => _act(_userDs.coinSpin),
                          icon: const Icon(Icons.casino_outlined),
                          label: Text(canSpin ? 'Vòng quay may mắn' : 'Đã quay hôm nay'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Text('Lịch sử linh thạch', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  if (_logs.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(child: Text('Chưa có lịch sử')),
                    )
                  else
                    ..._logs.map((item) {
                      final row = item is Map
                          ? Map<String, dynamic>.from(item)
                          : <String, dynamic>{};
                      final title = _text(row['title'] ?? row['name'] ?? row['content'] ?? row['message'], 'Linh thạch');
                      final amount = _text(row['coin'] ?? row['amount'] ?? row['value'], '');
                      final time = _text(row['created_at'] ?? row['time'] ?? row['date'], '');
                      return ListTile(
                        leading: const Icon(Icons.monetization_on_outlined),
                        title: Text(title),
                        subtitle: time.isEmpty ? null : Text(time),
                        trailing: amount.isEmpty ? null : Text(amount),
                      );
                    }),
                ],
              ),
            ),
    );
  }
}
