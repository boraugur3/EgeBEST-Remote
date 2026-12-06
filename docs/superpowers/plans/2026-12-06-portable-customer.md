# Kurulumsuz müşteri — 6 Aralık 2026
Kullanıcının onaylı kapsamı: tek EXE, yalnız ID/şifre, hizmet yok, açılış güncellemesi, kapatınca tüm müşteri süreçleri çıkar. Teknisyen değişmez.
1. Schema 4 portable-exe müşteri paketi: imza, hash, boyut, rol, sürüm ve süre doğrulaması; MSI kanalı taşınabilir tarafından reddedilir.
2. Ayrı EgebestPortable kimliği; disable-installation; servis/tray CLI yasak; UI süreç ağacı Windows job ile sınırlı.
3. EXE sarmalayıcı açılışta native doğrulayıcıyla güncelleme indirir; UI başlamadan kendi dosyasını geri dönüş kopyasıyla değiştirir. Hata varsa mevcut sürüm açılır. Oturum sırasında güncelleme yok.
4. Build 19; native sağlık, gerçek aç/kapat, süreç/hizmet denetimi, sahte manifest testleri. İndirilen paketin Windows imzasız olduğu açıkça belirtilir.
5. Web paket formatı ve indirme metni güncellenir. Canlıya yalnız testlerden sonra geçilir. Kurulu eski hizmetlerin kaldırılması Windows'un kaldırma akışıyla yapılır; taşınabilir EXE başka kurulumu sessizce silmez.
