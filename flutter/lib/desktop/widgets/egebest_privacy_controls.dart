import 'package:flutter/material.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:url_launcher/url_launcher.dart';

class EgebestPrivacyControls extends StatefulWidget {
  const EgebestPrivacyControls({super.key});
  @override
  State<EgebestPrivacyControls> createState() => _EgebestPrivacyControlsState();
}

class _EgebestPrivacyControlsState extends State<EgebestPrivacyControls> {
  bool _enabled = false, _busy = true;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final value = await bind.mainGetOption(key: 'egebest-reporting-consent');
    if (mounted) setState(() { _enabled = value == 'Y'; _busy = false; });
  }

  Future<void> _change(bool? value) async {
    if (value == null || _busy) return;
    setState(() => _busy = true);
    try {
      await bind.mainSetOption(key: 'egebest-reporting-consent', value: value ? 'Y' : 'N');
      if (mounted) setState(() => _enabled = value);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(children: [
    CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      activeColor: const Color(0xFFC71935),
      side: const BorderSide(color: Color(0xFF64748B)),
      controlAffinity: ListTileControlAffinity.leading,
      value: _enabled,
      onChanged: _busy ? null : _change,
      title: const Text('Cihaz durumunu EgeBEST ile paylaş', style: TextStyle(fontSize: 12, color: Color(0xFF172033))),
      subtitle: const Text('İsteğe bağlı: cihaz adı, sürüm ve çevrim içi bilgisi. Kapalıyken destek bağlantısı çalışır; panel duyuruları alınmaz.', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
    ),
    TextButton(onPressed: () => launchUrl(Uri.parse('https://github.com/boraugur3/EgeBEST-Remote/blob/codex/signpath-release-20261206/docs/EGEBEST-PRIVACY.md')),
      child: const Text('Gizlilik ve veri kullanımı', style: TextStyle(fontSize: 12, color: Color(0xFFC71935)))),
  ]);
}
