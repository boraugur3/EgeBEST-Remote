import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';
import 'egebest_brand.dart';

class EgebestInstallScreen extends StatelessWidget {
  final bool busy;
  final bool operator;
  final VoidCallback onInstall;
  final VoidCallback onClose;
  const EgebestInstallScreen(
      {super.key,
      this.operator = false,
      required this.busy,
      required this.onInstall,
      required this.onClose});
  @override
  Widget build(BuildContext context) => Scaffold(
      backgroundColor: const Color(0xFFF5F6F9),
      body: Column(children: [
        DragToMoveArea(
            child: SizedBox(
                height: 40,
                child: Row(children: [
                  const Spacer(),
                  IconButton(
                      tooltip: 'Kapat',
                      color: const Color(0xFF475569),
                      disabledColor: const Color(0xFF94A3B8),
                      onPressed: busy ? null : onClose,
                      icon: const Icon(Icons.close, size: 18))
                ]))),
        Expanded(
            child: SingleChildScrollView(
                padding: const EdgeInsets.all(32),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const EgebestBrand(),
                      const SizedBox(height: 32),
                      Text(operator ? 'Çalışma alanınız hazır.' : 'Desteğe bir adım kaldı.',
                          style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF172033))),
                      const SizedBox(height: 16),
                      Text(
                          operator ? 'EgeBEST Teknisyen’i kurun, hesabınıza giriş yapın ve müşterinizin ID ve geçici şifresiyle desteğe başlayın.' : 'EgeBEST Remote’u kurduktan sonra ekranda ID ve geçici şifreniz görünecek. Bu bilgileri teknisyenimize iletmeniz yeterli.',
                          style: const TextStyle(
                              height: 1.6,
                              fontSize: 16,
                              color: Color(0xFF475569))),
                      const SizedBox(height: 20),
                      if (!operator && const bool.fromEnvironment('EGEBEST_CLEAN_INSTALL')) ...[
                        const Text('Temiz kurulum: Eski EgeBEST müşteri uygulamaları, hizmetleri ve bu kullanıcıya ait eski ayarları kaldırılır. Yeni ID ve geçici şifre oluşturulabilir.',
                            style: TextStyle(height: 1.5, color: Color(0xFFC71935))),
                        const SizedBox(height: 16),
                      ],
                      Text(
                          operator ? 'Kurulum otomatik güncellemeleri etkinleştirir ve arka plan güncelleme hizmetini kurar. Windows yönetici onayı isteyebilir. Cihaz adı, sürüm, IP adresi ve çevrimiçi durum destek paneline bildirilir. Doğrulanmış güncellemeler açık destek oturumlarınız bittikten sonra yüklenir.' : 'Destek sırasında teknisyen ekranınızı görebilir, fare ve klavyenizi kullanabilir. Bağlantıyı istediğiniz zaman sonlandırabilirsiniz. Arka plan destek ve güncelleme hizmeti kurulur; Windows yönetici onayı isteyebilir. Cihaz adı, uygulama sürümü, IP adresi ve çevrimiçi durum EgeBEST destek paneline bildirilir. Doğrulanmış güncellemeler destek oturumu bittikten sonra otomatik yüklenir.',
                          style:
                              const TextStyle(height: 1.6, color: Color(0xFF64748B))),
                    ]))),
        Padding(
            padding: const EdgeInsets.fromLTRB(32, 12, 32, 24),
            child: Column(children: [
              if (busy) const LinearProgressIndicator(color: Color(0xFFC71935)),
              const SizedBox(height: 12),
              SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                      onPressed: busy ? null : onInstall,
                      style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFC71935),
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: const Color(0xFFE2E8F0),
                          disabledForegroundColor: const Color(0xFF64748B),
                          padding: const EdgeInsets.all(18)),
                      icon: const Icon(Icons.download_outlined),
                      label: Text(busy ? 'Kuruluyor…' : 'Kur ve başla'))),
            ])),
      ]));
}
