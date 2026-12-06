# EgeBEST otomatik güncelleme kabul kaydı

9 Kasım 2026. Geliştirme/test kaydıdır; imzalı üretim onayı değildir.

## Tamamlanan kapsam

- Müşteri ve teknisyen için ayrı, imza doğrulayan yayın kanalları ve sabit indirme adresleri. Henüz imzalı EXE yayımlanmadı.
- Manifest revizyonu ile EXE derleme numarası ayrı. Rol, yayıncı, SHA-256, boyut,
  son kullanım tarihi ve eski sürüme dönüş kontrolleri.
- Kurulu cihazlarda oturum boşken güncelleme, müşteride üç dakikalık yeniden
  bağlantı süresini bekleme, kademeli dağıtım ve duraklatma.
- Windows korumalı dizininde kurulum yedeği, rol/sürüm ön kontrolü, kurulum sonrası
  EXE/servis kontrolü ve başarısızlıkta dosya geri kopyalama yolu.
- Dakikalık envanter bildirimi; sürüm, kurulu/taşınabilir, IP, aktif bağlantı ve
  güncelleme durumu. 150 saniye sonra çevrimdışı sınıflandırması.
- Güncelleme durumu iki uygulamanın arayüzünde. Değişmeyen müşteri ekranında
  gereksiz saniyelik yeniden çizimler kaldırıldı.

## Doğrulananlar

- Web: 27 Node testi ve JavaScript sözdizimi kontrolleri geçti.
- Windows politika/yayın/taşıma testleri: altı Rust testi geçti; parola süreleri, güncelleme bekleme
  politikası, manifest doğrulama ve gerçek staging şifreli taşıma testi dahil.
- İki Flutter kurulum testi geçti (müşteri ve teknisyen). Değişen yeni bileşenlerde
  analiz hatası yok; mevcut install_page.dart arka plan rengi için önceden bulunan
  deprecated_member_use bilgi notu korunuyor.
- Windows PowerShell: yedekleme/geri kopyalama yardımcıları, iç içe dosyalar,
  hedef dizin sınırları ve betik ayrıştırması geçti. Gerçek kurulum testi değildir.
- Staging HTTPS/WSS: iki teknisyen, iki eşzamanlı veri çifti, iki yönlü aktarım;
  anonim/yanlış rol/yanlış anahtar/tekrar kullanılan bilet reddi geçti.
- Windows Rust taşıma testi: staging üzerinde şifreli veri ve tekrar kullanma
  reddi geçti. Ekran, dosya aktarımı veya sohbet arayüzü kabulünün yerine geçmez.
- Bu bilgisayardaki müşteri ve teknisyen test uygulamaları panelde ayrı rol
  kayıtları olarak görüldü. İki kayıt tek fiziksel bilgisayardır. Panel bildirimi
  müşteri ekranına ulaştı; müşteri ve teknisyen pencerelerini kapatma çalıştı.
  Teknisyen kapandıktan sonra 150 saniyelik eşik geçince panel 1 çevrimiçi /
  1 çevrimdışı gösterdi. Kurulu müşteri yeniden açıldığında hazır durumuna geldi.
- İmzasız EXE yayın aracı tarafından manifest imzalanmadan önce reddedildi.
- 1.160 kaynak dosyasında muhafazakâr kimlik bilgisi ön kontrolü geçti. Bu,
  kapsamlı güvenlik denetimi veya hiçbir tür sırrın bulunmadığı garantisi değildir.
- Pencere kapalı 30 saniyelik yerel ölçüm: süreçlerin toplam özel belleği yaklaşık
  28 MB, toplam working set yaklaşık 80 MB (paylaşılan sayfalar mükerrer sayılabilir),
  CPU tek çekirdeğin %0,16'sı. Tek cihaz/kısa örnektir; uzak ekran aktarımı ölçümü değildir.

## Yayın

Son yerel Windows paketleri: buildSequence 10, iki rol de NotSigned.
`scripts/check-test-packages.ps1` her EXE'de doğru rol/sürüm çıkışını (0), yanlış
rol ve yanlış sürüm reddini (1) doğruladı; toplam altı paket kontrolü geçti.

- EgeBEST-Test-Destek.exe SHA-256:
  `8b45ed1c129afff98b409ecc28b004c3655b4b7baf24117cd06ebc38de7eaa17`
- EgeBEST-Test-Teknisyen.exe SHA-256:
  `1c2b9054b85be0de81c3cc00febb88fba856066092cc1a62bbc800e508b06b72`

Yalnız `remote-test` uygulaması güncellendi. Yedek: `2026-11-09_043646`.
Web ZIP SHA-256: `3db7f211ba34dfac95ec8077c853a8b60f395b30dab1c01a6b37877cb7fb57ba`.
Test HTTPS sağlık kontrolü ve yönetici girişi geçti. Eski admission açık anahtarı
korundu. Üretim `u.egebest.com:963/healthz` hâlâ 0.2.0/ok yanıtı verdi.
İmzalı EXE olmadığı için yayın kapısı kapalı. Özel imza anahtarları repoda veya
ZIP'te yok; web sunucusuna yalnız açık yayın anahtarı verildi.

## Henüz kabul edilmemiş işler

Son teknisyen paketinin yerel kurulum denemesinde Windows yönetici onayı iptal
edildi (0x800704C7). Kurulu eski teknisyen dosyası değişmedi; yeni teknisyen
hizmetinin gerçekten kurulması doğrulanmadı. Güvenlik onayı otomatik geçilmedi.
Son müşteri arayüzü ayrı bundle klasöründen açıldı; mevcut eski kurulu hizmet
yerel IPC bağlantısını reddetti. Bu karışık kurulumda alınan CPU örneği normal
boşta performans sonucu değildir. Son paketin uygulama/hizmet olarak birlikte
kurulması ve hazır durumunda yeniden ölçüm gerekir. IPC güvenlik kontrolü korunur.

Gerçek Authenticode imzalı EXE ile yükseltme, arızalı yükseltmeden geri dönüş,
elektrik kesintisi/takılı kurulum kurtarması; iki fiziksel Windows cihazıyla
ekran/fare/klavye, dosya aktarımı ve karşılıklı sohbet; iki teknisyenin iki ayrı
müşteriye gerçek masaüstü bağlantısı. İmza başvurusu veya kaynak yayını yapılmadı.

Operatörün oturum sayısı güncelleme öncesinde kontrol edilir; son kontrolle
kurulum arasındaki yeni oturum yarışının gerçek cihaz kabulü henüz yapılmadı.
Takılı kurulumda eşzamanlı geri yükleme yapılmaz; korunan kurtarma dosyaları
saklanır. Sistem hizmeti yönetici izniyle ilk kez kurulmalıdır. Taşınabilir
uygulama sessizce kalıcı servis kurmaz. Windows güvenlik korumaları değiştirilmez.

## Değişen mevcut yollar

`src/server.rs`: iki rol için tek arka plan envanter/güncelleme çalışanı.
`src/lib.rs`, `src/platform/windows.rs`: yalnız EgeBEST özelliklerinde yeni modüller.
Windows kurucusundaki servis oluşturma/config aktarma koşulu yalnız EgeBEST
teknisyeninde genişletildi: gelen bağlantı yasağı korunurken ilk kurulumdan sonra
yönetici onayını tekrar istemeden güncelleme yapacak hizmet kurulabilsin.
`src/core_main.rs`: EgeBEST sağlık kontrolü/güncelleme komutları ve test pencere
kimliği; normal RustDesk yolu korunur. `src/updater.rs`: mevcut aktif oturum
sayacına salt okunur erişim. `installer_handoff/directory.rs`: aynı güvenli dizin
kurucusunu Windows güncelleme modülüne açar; ACL davranışı değişmez.
`libs/portable/src/main.rs`: güncelleme/sağlık kontrolünde gerçek alt süreç çıkış
kodunu bekler; test paketinde diğer uygulamaların broker sürecini sonlandırmaz.
`build.py`, `scripts/build-egebest.py`: ayrı test paketleri ve açık yapılandırma.
Flutter müşteri/teknisyen sayfaları ve kurulum bileşeni: güncelleme durumu/açıklama;
teknisyen için kurulum düğmesi ve hizmet açıklaması aynı tasarıma eklendi.
`common.dart`, Windows `main.cpp`: test pencerelerini normal uygulamadan ayırma.
`.github/workflows/flutter-build.yml`: özellikli politika/yayın testleri ve
teknisyen derleme kontrolü. Önceden yapılmış ekran/sohbet/markalama değişiklikleri
geri alınmadı; bu çalışmada ilgisiz RustDesk yolları yeniden düzenlenmedi.

## Sonraki yerel kurulum doğrulaması — 9 Kasım 2026

Önceki iptal kaydından sonra kullanıcı Windows yönetici onayını tamamladı.
EgebestTechnicianTest hizmeti Running olarak doğrulandı. Program Files altındaki
EXE ve librustdesk.dll son operator-bundle-test dosyalarıyla SHA-256 düzeyinde
eşleşiyor. Kurulu EXE build 10 / operator sağlık kontrolünden çıkış 0 ile geçti.
EgeBEST Teknisyen (Test) çalışma alanı açıldı ve açık bırakıldı. Böylece yukarıdaki
teknisyen hizmetinin kurulması bekleyen maddesi kapandı; müşteri son paket kurulumu,
imzalı otomatik yükseltme ve iki fiziksel cihaz kabulü henüz tamamlanmadı.
