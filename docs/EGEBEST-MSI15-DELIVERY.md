# EgeBEST Remote 1.5.15 — müşteri tam kurulum paketi

9 Kasım 2026. Yerel teslim; canlıya yüklenmedi, kaynak kod yayımlanmadı.

## Değişiklikler

- MSI görünen adı EgeBEST Remote; masaüstü kısayolu EgeBEST Destek.
- Türkçe kurulum ekranları, kırmızı EgeBEST logosu, markalı karşılama ve ilerleme görselleri.
- İngilizce geliştirme açıklaması yerine Türkçe kullanım koşulları ve destek bilgilendirmesi. AGPL metni LICENCE.txt olarak pakette.
- Müşteri pencere başlığındaki Test eki ve yalnız bilinen örnek test bildirimi kaldırıldı. İç uygulama/hizmet adı EgebestRemoteTest, IPC ve kurulum uyumluluğu için korunuyor. Test altyapısından üretime geçiş yapılmadı.
- Müşteri açılışında seçenekler hizmetle eşzamanlandıktan sonra eski stop-service=Y değeri N yapılır. Geçici parola, teknisyen doğrulaması ve erişim izinleri korunur. Yeni bir Rust/FFI işlevi eklenmedi; var olan toplu seçenek API'si kullanılıyor.
- Bağlantı 30 saniye içinde hazır değilse belirsiz Hazırlanıyor yerine Bağlantı kurulamadı ve Yeniden dene gösterilir. Bu, ağ bağlantısının düzeldiği anlamına gelmez.

## Dosyalar ve imza

Orijinal build 10 paketindeki 92 dosyanın 91'i birebir korunur. Yalnız data/app.so Dart arayüzü yeniden derlendi. EXE, librustdesk.dll, Flutter motoru ve diğer yerel DLL'ler değişmedi. Önceki yeni DLL'nin Windows 11'de engellendiği raporlandığı için o DLL bu pakete alınmadı.

MSI ve özel yerel istemci imzasızdır. PURSLANE imzası olduğu veya Windows 11 uygulama denetiminin kesin kabul edeceği iddia edilmez. Güvenlik korumasını kapatma, istisna veya izin listesi işlemi yapılmadı.

MSI SHA-256: d4e469de21ecc46c3cc301d7fef688ad09291209b6d71b1b5810d209f4c08b8f

## Doğrulama

- Dart seçenek koruma/kurtarma: 2 test geçti.
- Değişen müşteri sayfası ve kurtarma yardımcı dosyası: Flutter analyzer hatasız.
- Flutter Windows Release derlemesi başarılı.
- MSI derleme/doğrulama başarılı. Yedi ICE60 uyarısı, eski üçüncü taraf dosyaların dil metadata alanına ilişkin; hata yok.
- MSI kabini açılıp tüm 92 dosya kontrol edildi: yalnız hedeflenen app.so değişti; eski EXE/DLL özetleri eşleşiyor.
- MSI Control tablosu doğrudan okunarak karşılama, ilerleme ve bitiş metinlerinin Türkçe olduğu, sözleşme RTF'sinin ve marka görsellerinin pakette olduğu doğrulandı. msiexec arayüzüne bilgisayar kullanım aracı erişemediği için kurulum ekranının canlı görsel kontrolü yapıldığı iddia edilmez. Üretilen marka görseli ayrıca incelendi.
- Yeni arayüz eski yerel dosyalarla bu bilgisayarda açıldı; pencere adı EgeBEST Remote, marka doğru, örnek bildirim yok. Paket önizleme dizininden açıldığında hizmet IPC'si yürütülebilir dosya yolu eşleşmediği için reddetti; 30 saniye sonrası açık bağlantı hatası gösterildi ve pencere kapatılabildi. Bu yol kontrolü gevşetilmedi.
- Tam MSI kurulum denemesi Windows yönetici onayında bekledi. Kullanıcı uyumaya gittiği için onay verilmedi; bekleyen deneme iptal edildi (1602). Yeni MSI bu bilgisayara başarıyla kuruldu denemez. Önceki kurulum korundu.
- Yeni MSI ile kurulu hizmetten ID/parola alma ve diğer Windows 11 cihazıyla bağlantı, dosya aktarımı, sohbet testleri henüz yapılmadı. Önceki MSI14'te yerel hizmet kurtarma testi geçmesi MSI15'in karşı bilgisayarda çalıştığının kanıtı değildir.

## Kurulum kapsamı

Tek dosya EgeBEST-Destek-Kurulum.msi çalıştırılır. Kurulumdan sonra masaüstündeki EgeBEST Destek kısayolu açılır; eski indirilmiş EXE tekrar açılmaz. Kurulu hizmet ve arayüz aynı Program Files yolunu kullanmalıdır.

MSI önceki aynı UpgradeCode ürünlerini yükseltir; EgebestRemote ve EgebestRemoteTest için bilinen müşteri program dosyalarını, kullanıcı müşteri ayarlarını ve LocalService/systemprofile seçenek dosyalarını temizler. Teknisyen kurulumu hedeflenmez. Tüm kullanıcı profillerindeki indirmeler, bilinmeyen yedekler veya eski MeshCentral EgebestDestek hizmeti topluca silinmez.

## Sözleşme ve yayın sınırı

installer/terms-tr.txt kullanım koşulları taslağıdır; hukuki inceleme veya KVKK uygunluk onayı değildir. Genel kullanıma çıkmadan veri sorumlusunun gerçek ticari unvanı/iletişim bilgileri, hukuki sebepler, aktarım alıcıları ve ilgili kişi haklarına ilişkin ayrı aydınlatma metni tamamlanmalıdır. Kurulum onayı genel veri işleme rızası olarak yazılmadı.

İlgili birincil kaynak: https://www.kvkk.gov.tr/Icerik/2033/Aydinlatma-Yukumlulugu-

## Değişiklik kapsamı kontrolü

Bu adımın değişiklikleri müşteri sayfası, kurtarma yardımcı dosyası/testi, EgeBEST pencere adı, MSI paketleyici, kurulum görselleri/koşulları ve doğrulama araçlarıyla sınırlı. Önceden var olan diğer çalışma ağacı değişiklikleri geri alınmadı. Sunucu, relay, teknisyen doğrulama politikası ve Windows güvenlik ayarları değiştirilmedi. Native Rust yeniden derlenmedi.
