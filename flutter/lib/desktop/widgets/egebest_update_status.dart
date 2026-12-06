import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_hbb/models/platform_model.dart';

class EgebestUpdateStatus extends StatefulWidget {
  const EgebestUpdateStatus({super.key});
  @override
  State<EgebestUpdateStatus> createState() => _EgebestUpdateStatusState();
}

class _EgebestUpdateStatusState extends State<EgebestUpdateStatus> {
  Timer? _timer;
  String _state = 'not-configured';
  String _version = '';
  bool _reading = false;
  bool _requested = false;
  static const _labels = {
    'not-configured': 'Güncelleme bağlantısı hazırlanıyor',
    'disabled': 'Otomatik güncelleme henüz etkin değil',
    'portable': 'Otomatik güncelleme için uygulamayı kurun',
    'current': 'Uygulamanız güncel',
    'restart-update': 'Yeni sürüm için uygulamayı kapatıp yeniden açın',
    'paused': 'Güncelleme dağıtımı beklemede',
    'scheduled': 'Yeni sürüm sırayla cihazlara ulaştırılıyor',
    'waiting-session': 'Güncelleme, destek bittikten sonra yapılacak',
    'downloading': 'Doğrulanmış güncelleme indiriliyor',
    'installing': 'Güncelleme kuruluyor',
    'failed': 'Güncelleme tamamlanamadı; teknik ekibe bildirin',
    'check-failed': 'Güncelleme kontrolü daha sonra tekrar denenecek',
  };
  @override
  void initState() {
    super.initState();
    _refresh();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _refresh());
  }

  Future<void> _refresh() async {
    if (_reading || !mounted) return;
    _reading = true;
    try {
      if (!_requested && await bind.optionSynced()) {
        await bind.mainSetOption(key: 'egebest-check-updates', value: DateTime.now().millisecondsSinceEpoch.toString());
        _requested = true;
      }
      final version = await bind.mainGetOption(key: 'egebest-app-version');
      if (mounted && version != _version) setState(() => _version = version);
      final raw = await bind.mainGetOption(key: 'egebest-update-state');
      if (raw.isNotEmpty) {
        final value = jsonDecode(raw);
        if (mounted && value is Map && _labels.containsKey(value['state']) && _state != value['state']) {
          setState(() => _state = value['state']);
        }
      }
    } catch (_) {
      // A closed local IPC connection must not interrupt the support screen.
    } finally {
      _reading = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(children: [
          const Icon(Icons.system_update_alt_outlined,
              size: 16, color: Color(0xFF64748B)),
          const SizedBox(width: 8),
          Expanded(
              child: Text('${_version.isEmpty ? '' : 'Sürüm $_version · '}${_labels[_state]!}',
                  style:
                      const TextStyle(fontSize: 11, color: Color(0xFF64748B)))),
        ]),
      );
}
