import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:window_manager/window_manager.dart';
import '../widgets/egebest_brand.dart';
import '../widgets/egebest_update_status.dart';
import '../widgets/egebest_privacy_controls.dart';
import 'egebest_connection_recovery.dart';

class EgebestCustomerPage extends StatefulWidget {
  const EgebestCustomerPage({super.key});
  @override
  State<EgebestCustomerPage> createState() => _EgebestCustomerPageState();
}

class _EgebestCustomerPageState extends State<EgebestCustomerPage>
    with WindowListener {
  bool _closing = false;
  bool _resumeAttempted = false, _timedOut = false;
  DateTime _waitingSince = DateTime.now();
  Timer? _timer;
  bool _polling = false, _ending = false, _ready = false, _updating = false;
  int _active = 0, _remaining = 0;
  String _id = '', _password = '';
  String? _error;
  List<Map> _notifications = [];
  final Set<String> _dismissed = {};

  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
    bind.mainCheckConnectStatus();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await windowManager.setSize(const Size(480, 660));
      await windowManager.setMinimumSize(const Size(400, 540));
    });
    _refresh();
    // Local IPC only; this is not a network poll.
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _refresh());
  }

  Future<void> _refresh() async {
    if (_polling || !mounted) return;
    _polling = true;
    try {
      final status = jsonDecode(await bind.mainGetConnectStatus()) as Map;
      final support = status['egebest'] as Map? ?? {};
      final id = await bind.mainGetMyId();
      final password = await bind.mainGetTemporaryPassword();
      if (!mounted) return;
      final updating = support['updating'] == true;
      final ready = !updating && (status['status_num'] as num? ?? 0) > 0;
      final active = (support['active'] as num? ?? 0).toInt();
      if (!ready && !updating && active == 0 && !_resumeAttempted && (await bind.optionSynced())) {
        final resumed = resumedCustomerOptions(await bind.mainGetOptions(), synced: true);
        if (resumed != null) {
          _resumeAttempted = true;
          await bind.mainSetOptions(json: resumed);
        }
      }
      if (!mounted) return;
      if (ready || updating) _waitingSince = DateTime.now();
      final timedOut = !ready && !updating && DateTime.now().difference(_waitingSince).inSeconds >= 30;
      final remaining = (support['reconnectSeconds'] as num? ?? 0).toInt();
      final notices = ((support['release']?['notifications'] as List?) ?? [])
          .whereType<Map>().where((item) => !_dismissed.contains(item['id']) &&
              item['title'] != 'EgeBEST test bildirimi').toList();
      if (_error == null && _updating == updating && _ready == ready && _timedOut == timedOut &&
          _active == active && _remaining == remaining && _id == id &&
          _password == password && jsonEncode(_notifications) == jsonEncode(notices) &&
          !(_ending && active == 0)) return;
      setState(() {
        _ready = ready;
        _timedOut = timedOut;
        _updating = updating;
        _active = active;
        _remaining = remaining;
        _id = id;
        _password = password;
        _notifications = notices;
        _error = null;
        if (_active == 0) _ending = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _ready = false;
          _timedOut = DateTime.now().difference(_waitingSince).inSeconds >= 30;
          _error = 'Bağlantı durumu alınamadı. Yeniden deneniyor.';
        });
      }
    } finally {
      _polling = false;
    }
  }

  Future<void> _end() async {
    setState(() => _ending = true);
    try {
      await bind.mainSetOption(key: 'egebest-end', value: 'Y');
      await Future<void>.delayed(const Duration(milliseconds: 250));
    } catch (_) {
      if (mounted) {
        setState(() {
          _ending = false;
          _error = 'Bağlantı sonlandırılamadı. Tekrar deneyin.';
        });
      }
    }
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _close() async {
    if (_closing) return;
    _closing = true;
    try {
      await bind.mainSetOption(key: 'egebest-end', value: 'Y');
      await Future<void>.delayed(const Duration(milliseconds: 250));
      await _refresh();
      if (_active > 0) {
        for (var attempt = 0; attempt < 15 && _active > 0; attempt++) {
          await Future<void>.delayed(const Duration(milliseconds: 200));
          await _refresh();
        }
        if (_active > 0) throw StateError('Session has not closed');
      }
      await windowManager.setPreventClose(false);
      await windowManager.close();
    } catch (_) {
      _closing = false;
      if (mounted) {
        setState(() => _error = 'Uygulama kapatılamadı. Tekrar deneyin.');
      }
    }
  }

  @override
  void onWindowClose() {
    _close();
  }

  Widget _credential(String label, String value, {bool copy = false}) =>
      Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 14),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE1E5EC))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: const TextStyle(color: Color(0xFF64748B), fontSize: 13)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
                child: SelectableText(value.isEmpty ? (_timedOut ? 'Bağlantı yok' : 'Hazırlanıyor…') : value,
                    style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2,
                        color: Color(0xFF172033)))),
            if (copy)
              IconButton(
                  tooltip: label == 'DESTEK ID' ? 'Destek ID’sini kopyala' : 'Geçici şifreyi kopyala',
                  color: const Color(0xFF475569),
                  disabledColor: const Color(0xFF94A3B8),
                  onPressed: value.isEmpty
                      ? null
                      : () async {
                          await Clipboard.setData(ClipboardData(text: value));
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text(label == 'DESTEK ID' ? 'Destek ID’si kopyalandı' : 'Geçici şifre kopyalandı'),
                              duration: const Duration(seconds: 2)));
                        },
                  icon: const Icon(Icons.copy_outlined, size: 20)),
          ]),
        ]),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFF5F6F9),
        body: DecoratedBox(
          decoration: const BoxDecoration(gradient: LinearGradient(
              begin: Alignment.topRight, end: Alignment.bottomLeft,
              colors: [Color(0xFFF9DDE3), Color(0xFFF8F8FB), Color(0xFFF3F4F8)],
              stops: [0, .42, 1])),
          child: SafeArea(
            child: Column(children: [
          DragToMoveArea(
              child: Container(
                  height: 40,
                  color: Colors.white,
                  child: Row(children: [
                    const SizedBox(width: 16),
                    const Expanded(
                        child: Text('EgeBEST Remote',
                            style: TextStyle(color: Color(0xFF172033)))),
                    IconButton(
                        tooltip: 'Küçült',
                        color: const Color(0xFF475569),
                        onPressed: () => windowManager.minimize(),
                        icon: const Icon(Icons.remove, size: 18)),
                    IconButton(
                        tooltip: 'Desteği kapat',
                        color: const Color(0xFF475569),
                        onPressed: _close,
                        icon: const Icon(Icons.close, size: 18))
                  ]))),
          Expanded(
              child: SingleChildScrollView(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const EgebestBrand(),
                        const SizedBox(height: 26),
                        Row(children: [
                          Container(width: 12, height: 12,
                              decoration: BoxDecoration(shape: BoxShape.circle,
                                  color: _ready ? const Color(0xFF15803D) : const Color(0xFFDC2626))),
                          const SizedBox(width: 10),
                          Expanded(
                              child: Text(
                                  _active > 0
                                      ? 'Teknisyen bağlı'
                                      : _ready
                                          ? 'Sunucuya bağlı · Destek hazır'
                                          : _updating
                                              ? 'Uygulama güncelleniyor'
                                              : _timedOut ? 'Bağlantı kurulamadı' : 'Sunucuya bağlanılıyor',
                                  style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF172033))))
                        ]),
                        const SizedBox(height: 10),
                        const Text(
                            'ID ve geçici şifrenizi yalnızca EgeBEST teknisyeninizle paylaşın. Bağlantı kurulduğunda ekranınızı görebilir, fare ve klavyenizi kullanabilir.',
                            style: TextStyle(
                                height: 1.5, color: Color(0xFF64748B))),
                        _credential('DESTEK ID', _ready ? _id : '', copy: true),
                        _credential('GEÇİCİ ŞİFRE', _ready ? _password : '', copy: true),
                        const EgebestPrivacyControls(),
                        const SizedBox(height: 16),
                        if (_remaining > 0)
                          Text(
                              'Tekrar bağlantı süresi: ${_remaining ~/ 60}:${(_remaining % 60).toString().padLeft(2, '0')}. Süre dolunca şifreniz değişir.',
                              style: const TextStyle(color: Color(0xFF64748B))),
                        if (_error != null)
                          Text(_error!,
                              style: const TextStyle(color: Color(0xFFC71935))),
                        if (_timedOut) ...[
                          const Text('Destek hizmeti veya sunucuyla bağlantı kurulamadı. İnternet bağlantınızı kontrol edip yeniden deneyin. Devam ederse EgeBEST teknik ekibine bildirin.',
                              style: TextStyle(height: 1.5, color: Color(0xFF64748B))),
                          TextButton.icon(
                              onPressed: _polling ? null : () {
                                setState(() { _resumeAttempted = false; _timedOut = false; _waitingSince = DateTime.now(); });
                                _refresh();
                              },
                              icon: const Icon(Icons.refresh), label: const Text('Yeniden dene')),
                        ],
                        for (final notice in _notifications)
                          Container(
                              margin: const EdgeInsets.only(top: 16),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                  color: const Color(0xFFFCEEF0),
                                  borderRadius: BorderRadius.circular(12)),
                              child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(Icons.info_outline,
                                        size: 20, color: Color(0xFFC71935)),
                                    const SizedBox(width: 10),
                                    Expanded(
                                        child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                          Text(notice['title'] as String? ?? '',
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.w600,
                                                  color: Color(0xFF172033))),
                                          const SizedBox(height: 4),
                                          Text(notice['body'] as String? ?? '',
                                              style: const TextStyle(
                                                  color: Color(0xFF475569),
                                                  height: 1.4)),
                                        ])),
                                    IconButton(
                                        tooltip: 'Bildirimi kapat',
                                        color: const Color(0xFF475569),
                                        icon: const Icon(Icons.close, size: 16),
                                        onPressed: () => setState(() {
                                              _dismissed
                                                  .add(notice['id'] as String);
                                              _notifications.remove(notice);
                                            })),
                                  ])),
                      ]))),
          Padding(
              padding: const EdgeInsets.fromLTRB(28, 0, 28, 20),
              child: Column(children: [
                const SizedBox(height: 18),
                SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFC71935),
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: const Color(0xFFE2E8F0),
                            disabledForegroundColor: const Color(0xFF64748B),
                            padding: const EdgeInsets.symmetric(vertical: 16)),
                        onPressed: _active == 0 || _ending ? null : _end,
                        icon: Icon(_active > 0
                            ? Icons.stop_circle_outlined
                            : Icons.check_circle_outline),
                        label: Text(_active == 0
                            ? (_ready
                                ? 'Bağlantıya hazır'
                                : 'Bağlantı bekleniyor')
                            : _ending
                                ? 'Sonlandırılıyor…'
                                : 'Bağlantıyı sonlandır'))),
                const SizedBox(height: 14),
                const EgebestUpdateStatus(),
                const Text(
                    'Bağlantı bittikten sonra teknisyeniniz 3 dakika boyunca aynı şifreyle tekrar bağlanabilir.',
                    style: TextStyle(
                        fontSize: 12, height: 1.5, color: Color(0xFF64748B))),
              ])),
        ]))),
      );
}
