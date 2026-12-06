# Teknisyen giriş ve yeniden bağlanma düzeltmesi

9 Kasım 2026, teknisyen test derlemesi 11. Canlı sunucu değişikliği yok.

Kullanıcı giriş başarılı göründükten sonra bağlantı penceresinde tekrar giriş
istendiğini bildirdi. Windows günlüğü aynı hatayı art arda doğruladı. Eski kod
oturum belirtecini genel Config seçeneklerinde tutuyor, bağlantı penceresi ise
kendi önbelleğinden okuyordu. Bu kayıt servis/arayüz ayarlarıyla da ortak kullanılıyordu.

Teknisyen oturumu artık uygulamanın kullanıcı yapılandırma dizinindeki ayrı
egebest-operator-session.toml dosyasına şifrelenmiş olarak yazılır. Bağlantı
açılırken dosya yeniden okunur; önceden açılmış pencerenin eski önbelleği kullanılmaz.
Başarısız giriş ve sunucunun 401 yanıtı oturumu temizler. Sunucunun hesap,
cihaz anahtarı ve tek kullanımlık bağlantı bileti kontrolleri korunur.

Arayüz başlangıçta ve bağlantıdan önce güncel giriş durumunu okur. Bağlantı
başlatma düğmeleri işlem sürerken tekrar çalışmaz. Giriş gerekli hatası yeniden
denenebilir sayılmaz. Diğer teknisyen bağlantı hatalarında bekleme en çok
30 saniyedir; elle yeniden deneme eski zamanlayıcıyı iptal eder.

Değişen mevcut yollar: src/client.rs içinde yalnız egebest-admission için hata
sınıflandırma; Flutter model.dart içinde yalnız egebest-operator için zamanlayıcı
iptali ve süre sınırı. Diğer RustDesk yolları korunur. EgeBEST admission modülü
ve teknisyen sayfası oturum kaydını kullanır. Derleme betiğine sıra numarası
parametresi, mevcut Windows CI işine iki regresyon testinin komutu eklendi.
Yeni bağımlılık veya köprü üretimi yok.

Regresyonlar: yeni dosya okuyucusunun giriş sonrası oturumu ve temizlenmesini
görmesi, diskte düz metin belirteç bulunmaması; giriş gerekli hatasının normal
ve relay denemelerinde yeniden denenmemesi. Gerçek kullanıcıyla yeniden giriş
ve masaüstü bağlantısı ayrıca kabul edilmelidir.

Yerel kabul: build 11 Program Files kurulumundaki EXE/DLL derlenen dosyalarla
SHA-256 düzeyinde eşleşti; hizmet Running ve kurulu EXE sağlık kontrolü başarılı.
Kullanıcı yeni sürümde giriş yaptıktan sonra bağlantı penceresi şifreli relay ve
müşteri geçici şifre aşamasına geçti. Daha sonra Bağlanılıyor durumu ve bir
WebSocket kesilmesi görüldü; gerçek ekran aktarımı henüz kabul edilmedi.

Müşteri Hazırlanıyor ekranı için mevcut build 10 dosyası değişmeden
EgeBEST-Destek-install.exe adıyla teslim edildi. Portable wrapper'ın kurulum
kipi bu adla mevcut kurulumda da açıldı. Web indirme yolu zaten bu dosya adını
kullanıyor; sorun yerel test tesliminde kurulum adı kullanılmamasıyla uyumlu.
Diğer bilgisayardaki asıl neden günlüksüz kesinleştirilmiş değildir.

Teknisyen build 11 SHA-256:
0cd431a4f9038eb1e49a5cd6c7ddef8eaa2e306602cfdcfed3217cc85bba6f9c
İmza: NotSigned. Paket doğru rol/sürümü kabul etti, yanlış rol/sürümü reddetti.
Teknisyen Dart sayfasında analyze hatasız; model.dart içindeki mevcut bilgi
seviyesindeki lintler bu düzeltmeyle değiştirilmedi.

Regresyon sonucu: 2 Rust testi geçti (0 başarısız): giriş gerektiren hatanın yeniden denenmemesi ve yeni okuyucuların şifrelenmiş güncel oturumu/temizlenmesini görmesi. 9 Kasım 2026 05:51 TRT.

