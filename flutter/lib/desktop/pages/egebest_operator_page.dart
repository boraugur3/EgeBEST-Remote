import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../common.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import '../widgets/egebest_brand.dart';
import '../widgets/egebest_update_status.dart';
import '../widgets/egebest_privacy_controls.dart';

class EgebestOperatorPage extends StatefulWidget {
  const EgebestOperatorPage({super.key});
  @override
  State<EgebestOperatorPage> createState() => _EgebestOperatorPageState();
}

class _EgebestOperatorPageState extends State<EgebestOperatorPage> {
  final _id = TextEditingController();
  final _password = TextEditingController();
  final _form = GlobalKey<FormState>();
  bool _opening = false;
  String? _error;
  final _username = TextEditingController();
  final _accountPassword = TextEditingController();
  bool _admission = false, _signedIn = false, _signingIn = false;

  @override
  void initState() {
    super.initState();
    _loadAdmission();
  }

  Future<void> _loadAdmission() async {
    final enabled = await bind.mainGetOption(key: 'egebest-admission-enabled');
    final status = await bind.mainGetOption(key: 'egebest-admission-status');
    if (mounted) {
      setState(() {
        _admission = enabled == 'Y';
        _signedIn = status == 'ready';
      });
    }
  }

  Future<void> _login() async {
    setState(() { _signingIn = true; _error = null; });
    try {
      await bind.mainSetOption(key: 'egebest-admission-login', value: jsonEncode({
        'username': _username.text.trim(), 'password': _accountPassword.text,
      }));
      _accountPassword.clear();
      for (var i = 0; i < 40; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 500));
        final status = await bind.mainGetOption(key: 'egebest-admission-status');
        if (status == 'ready') {
          if (mounted) setState(() => _signedIn = true);
          return;
        }
        if (status == 'error') throw StateError('login failed');
      }
      throw StateError('login timeout');
    } catch (_) {
      if (mounted) setState(() => _error = 'Teknisyen girişi başarısız. Hesabınızı ve bağlantınızı kontrol edin.');
    } finally {
      if (mounted) setState(() => _signingIn = false);
    }
  }

  Future<void> _connect({bool files = false}) async {
    if (_opening || _signingIn) return;
    setState(() {
      _opening = true;
      _error = null;
    });
    try {
      if (_admission) {
        final status = await bind.mainGetOption(key: 'egebest-admission-status');
        if (!mounted) return;
        setState(() => _signedIn = status == 'ready');
      }
      if (_admission && !_signedIn) {
        setState(() => _error = 'Önce teknisyen hesabınıza giriş yapın.');
        return;
      }
      if (!_form.currentState!.validate()) return;
      await connect(context, _id.text.trim(),
          isFileTransfer: files,
          password: _password.text.isEmpty ? null : _password.text);
      _password.clear();
    } catch (_) {
      if (mounted) {
        setState(() =>
            _error = 'Oturum açılamadı. ID ve bağlantınızı kontrol edin.');
      }
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  void dispose() {
    _id.dispose();
    _password.dispose();
    _username.dispose();
    _accountPassword.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Theme(
      data: ThemeData(
          brightness: Brightness.light,
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFC71935)),
          fontFamily: 'Segoe UI'),
      child: Material(
          color: const Color(0xFFF5F6F9),
          child: DecoratedBox(
              decoration: const BoxDecoration(gradient: LinearGradient(
                  begin: Alignment.topRight, end: Alignment.bottomLeft,
                  colors: [Color(0xFFF8DDE3), Color(0xFFF8F9FC)], stops: [0, .55])),
              child: LayoutBuilder(
              builder: (context, bounds) => SingleChildScrollView(
                  padding: const EdgeInsets.all(32),
                  child: Center(
                      child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 900),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const EgebestBrand(),
                      const EgebestUpdateStatus(),
                      const EgebestPrivacyControls(),
                                const SizedBox(height: 28),
                                const Text('Teknisyen çalışma alanı',
                                    style: TextStyle(
                                        fontSize: 28,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF172033))),
                                const SizedBox(height: 8),
                                const Text(
                                    'Müşterinizin ID ve geçici şifresiyle güvenli destek oturumu açın.',
                                    style: TextStyle(color: Color(0xFF64748B))),
                                const SizedBox(height: 24),
                                if (!bind.mainIsInstalled()) ...[
                                  OutlinedButton.icon(
                                      onPressed: () => bind.mainGotoInstall(),
                                      icon: const Icon(Icons.download_outlined),
                                      label: const Text('Otomatik güncellemeler için bu bilgisayara kur')),
                                  const SizedBox(height: 16),
                                ],
                                if (_admission && !_signedIn) ...[
                                  TextButton.icon(
                                      onPressed: () => launchUrl(Uri.parse('https://u.egebest.com:963/hesap/'), mode: LaunchMode.externalApplication),
                                      icon: const Icon(Icons.lock_reset_outlined),
                                      label: const Text('Şifremi unuttum / E-posta doğrulama')),
                                  TextField(controller: _username, decoration: const InputDecoration(labelText: 'Teknisyen kullanıcı adı')),
                                  const SizedBox(height: 12),
                                  TextField(controller: _accountPassword, obscureText: true, autocorrect: false, enableSuggestions: false, decoration: const InputDecoration(labelText: 'Hesap parolası')),
                                  const SizedBox(height: 12),
                                  FilledButton(onPressed: _signingIn ? null : _login, child: Text(_signingIn ? 'Giriş yapılıyor…' : 'Teknisyen girişi')),
                                  const SizedBox(height: 24),
                                ],
                                if (_admission && _signedIn)
                                  Padding(padding: const EdgeInsets.only(bottom: 16), child: Row(children: [
                                    const Expanded(child: Text('Teknisyen hesabınız doğrulandı.')),
                                    TextButton(onPressed: () => setState(() => _signedIn = false), child: const Text('Girişi yenile')),
                                  ])),
                                Card(
                                    elevation: 0,
                                    color: Colors.white,
                                    child: Padding(
                                        padding: const EdgeInsets.all(24),
                                        child: Form(
                                            key: _form,
                                            child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.stretch,
                                                children: [
                                                  TextFormField(
                                                      controller: _id,
                                                      inputFormatters: [
                                                        FilteringTextInputFormatter
                                                            .digitsOnly
                                                      ],
                                                      decoration: const InputDecoration(
                                                          labelText:
                                                              'Müşteri destek ID',
                                                          prefixIcon: Icon(Icons
                                                              .computer_outlined),
                                                          border:
                                                              OutlineInputBorder()),
                                                      validator: (v) => v ==
                                                                  null ||
                                                              !RegExp(r'^\d{6,16}$')
                                                                  .hasMatch(
                                                                      v.trim())
                                                          ? 'Geçerli müşteri ID’sini girin.'
                                                          : null),
                                                  const SizedBox(height: 16),
                                                  TextFormField(
                                                      controller: _password,
                                                      obscureText: true,
                                                      autocorrect: false,
                                                      enableSuggestions: false,
                                                      onFieldSubmitted: (_) {
                                                        if (!_opening) {
                                                          _connect();
                                                        }
                                                      },
                                                      decoration: const InputDecoration(
                                                          labelText:
                                                              'Geçici şifre',
                                                          helperText:
                                                              'Boş bırakırsanız bağlantı sırasında sorulur.',
                                                          prefixIcon: Icon(Icons
                                                              .lock_outline),
                                                          border:
                                                              OutlineInputBorder())),
                                                  const SizedBox(height: 24),
                                                  Wrap(
                                                      spacing: 12,
                                                      runSpacing: 12,
                                                      children: [
                                                        FilledButton.icon(
                                                            onPressed: _opening
                                                                ? null
                                                                : () =>
                                                                    _connect(),
                                                            icon: const Icon(Icons
                                                                .desktop_windows_outlined),
                                                            label: const Text(
                                                                'Ekrana bağlan')),
                                                        OutlinedButton.icon(
                                                            onPressed: _opening
                                                                ? null
                                                                : () => _connect(
                                                                    files:
                                                                        true),
                                                            icon: const Icon(Icons
                                                                .folder_copy_outlined),
                                                            label: const Text(
                                                                'Dosya aktarımı')),
                                                      ]),
                                                  if (_error != null)
                                                    Padding(
                                                        padding:
                                                            const EdgeInsets
                                                                .only(top: 12),
                                                        child: Text(_error!,
                                                            style: const TextStyle(
                                                                color: Color(
                                                                    0xFFC71935)))),
                                                ])))),
                                const SizedBox(height: 24),
                                const Wrap(
                                    spacing: 16,
                                    runSpacing: 16,
                                    children: [
                                      _Feature(
                                          Icons.aspect_ratio,
                                          'Ekran ve ölçek',
                                          'Oturum araç çubuğundan pencereye sığdırma, özgün boyut ve ekran seçimi.'),
                                      _Feature(Icons.tune, 'Görüntü kalitesi',
                                          'Bağlantınıza göre kalite, akıcılık ve özel görüntü ayarları.'),
                                      _Feature(
                                          Icons.chat_bubble_outline,
                                          'Karşılıklı sohbet',
                                          'Oturumun sohbet düğmesiyle yazışın. Müşteri kendi destek penceresinden yanıtlar.'),
                                    ]),
                                const SizedBox(height: 20),
                                const Text(
                                    'Her bağlantı ayrı bir oturumda açılır. Başka bir müşteriye bağlanmak için bu ekrana dönün.',
                                    style: TextStyle(color: Color(0xFF64748B))),
                                const SizedBox(height: 20),
                                OutlinedButton.icon(
                                    onPressed: () { _id.clear(); _password.clear(); setState(() => _error = null); },
                                    icon: const Icon(Icons.add_to_queue_outlined),
                                    label: const Text('Başka bir cihaza bağlan')),
                              ]))))))));
}

class _Feature extends StatelessWidget {
  final IconData icon;
  final String title, body;
  const _Feature(this.icon, this.title, this.body);
  @override
  Widget build(BuildContext context) => SizedBox(
      width: 250,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: const Color(0xFFC71935)),
        const SizedBox(height: 10),
        Text(title,
            style: const TextStyle(color: Color(0xFF172033), fontWeight: FontWeight.w600, fontSize: 16)),
        const SizedBox(height: 6),
        Text(body,
            style: const TextStyle(color: Color(0xFF64748B), height: 1.5)),
      ]));
}
