<p align="center">
  <img src="assets/icon/app_icon.png" alt="Sofra Uygulama İkonu" width="120" />
</p>

# Sofra — Akıllı Kiler, Tarif Keşif ve Mutfak Asistanı

**Ders:** Mobil Programlama Dersi Dönem Projesi (2026-2027 Güz Dönemi)  
**Kurum:** Atatürk Üniversitesi, Bilgisayar Mühendisliği Bölümü  
**Çalışan Uygulama (APK):** [Sofra v1.0.2 — APK İndir](https://github.com/gokcehann/sofra/releases/tag/v1.0.2)

---

## 1. Proje Konusu, Amacı ve Çözdüğü Problem

**Kiler & Sofra**, kullanıcıların evlerinde bulunan malzemelere göre yapabilecekleri yemekleri anlık olarak öneren, market fişlerini kameradan okuyarak kileri otomatik güncelleyen, günlük kalori/makro takibi yapan ve pişirme sırasında sesli komutlarla yönetilebilen Flutter tabanlı bir mobil uygulamadır.

Uygulama günlük mutfak rutinindeki şu temel problemleri çözer:
* **"Bugün ne pişirsem?" kararsızlığı:** Evdeki mevcut malzemeleri tariflerle otomatik eşleştirerek karar süresini kısaltır.
* **Gıda israfı:** Dolapta ve kilerde unutulan malzemelerin görünür olmasını ve öncelikli tüketilmesini sağlar.
* **Eksik malzeme engeli:** Tek bir malzeme eksik diye tariften vazgeçmek yerine evdeki uygun alternatifleri (*Akıllı İkame*) önerir.
* **Pişirme sırasında telefon kullanım zorluğu:** Islak veya unlu ellerle ekrana dokunmadan, Türkçe sesli komutlarla adım adım yemek yapmayı mümkün kılar.
* **Kopuk beslenme takibi:** Pişirilen tarifleri tek tıkla (*Bunu Yedim*) günlük kalori ve makro hedeflerine işler.

## 2. Hedef Kullanıcı

* Evdeki malzemelerle pratik ve ekonomik yemekler hazırlamak isteyen üniversite öğrencileri ve çalışan profesyoneller,
* Market alışverişini planlamak ve gıda israfını azaltmak isteyen aileler,
* Alerjen/hassasiyet filtrelemesine ve günlük kalori/makro takibine önem veren sağlıklı yaşam odaklı kullanıcılar.

## 3. Temel Özellikler ve Mobil Cihaz Özelliklerinin Kullanımı

Uygulama; kimlik doğrulama ve alerji seçimi akışının ardından **5 ana sekme** (*Tarifler, Kilerim, Kalori, Alışveriş, Profil*) etrafında çalışır.

**Kullanılan Mobil Cihaz Özellikleri:**
* **Kamera & Galeri + Cihaz İçi OCR (`image_picker`, `google_mlkit_text_recognition`):** Market fişinin fotoğrafı çekilerek veya galeriden seçilerek cihaz üzerinde (buluta görsel göndermeden) metin tanıma yapılır ve yalnızca gıda/mutfak ürünleri ayıklanıp kilere toplu eklenir.
* **Mikrofon & Sesli Asistan (`speech_to_text`, `flutter_tts`):** *Eller Serbest Mutfak Modu*'nda mikrofon üzerinden Türkçe sesli komutlar (`"ileri"`, `"geri"`, `"tekrarla"`, `"sayacı başlat"`) algılanır ve tarif adımları sesli olarak okunur.
* **Ekranı Uyanık Tutma (`wakelock_plus`):** Pişirme adımları takip edilirken telefon ekranının kendiliğinden kapanması engellenir.
* **Gömülü Video Oynatma (`youtube_player_flutter`):** Tarif detay sayfasında ilgili yemek videosu doğrudan uygulama içinde izlenebilir.

## 4. Kullanılan Teknolojiler

* **Mobil Çatı & Dil:** Flutter (Material 3), Dart SDK (`^3.9.0`)
* **Durum Yönetimi (State Management):** `provider` (`ChangeNotifier` tabanlı merkezi `SofraAppProvider`)
* **Backend & Kimlik Doğrulama:** `firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_storage`
* **Cihaz İçi ML & Donanım Paketleri:** `google_mlkit_text_recognition`, `image_picker`, `speech_to_text`, `flutter_tts`, `wakelock_plus`
* **Arayüz & Veri Görselleştirme:** `google_fonts`, `fl_chart`, `youtube_player_flutter`, `intl`
* **Test & Derleme:** `flutter_test` (14 otomatik birim ve widget testi), Android Gradle / R8 (ProGuard)

## 5. Veri Saklama Yapısı (Firebase Auth & Cloud Firestore)

* **Firebase Authentication:** E-posta ve şifre ile kayıt, giriş ve şifre sıfırlama işlemlerini yönetir. Hesap oluşturmadan uygulamayı denemek isteyenler için yerel state ile çalışan **Demo / Misafir Modu** da bulunur (bu modda Firestore'a yetkisiz istek gönderilmez).
* **Cloud Firestore (Çevrimdışı Önbellek / Offline Persistence Aktif):** Mutfakta internet kesilse bile uygulamanın sorunsuz çalışması için sınırsız yerel önbellekleme açıktır. Veriler 6 ortak koleksiyonda saklanır:
  1. `users`: Ad soyad, e-posta, alerjen listesi, günlük kalori/makro hedefleri ve favori tarif kimlikleri.
  2. `pantry`: Kullanıcının sanal kilerindeki ürünler (`ingredientKey`, kategori, saklama yeri, temel malzeme ve hazır/tükendi durumu).
  3. `recipes`: 50 doğrulanmış tarif, malzeme listeleri, besin değerleri, alerjen etiketleri ve YouTube `video_id` bilgisi.
  4. `substitutions`: 26 akıllı malzeme ikame kuralı.
  5. `daily_logs`: Günlük öğün, porsiyon, kalori ve makro (protein, karbonhidrat, yağ) kayıtları.
  6. `shopping_list`: Tariften veya manuel eklenen alışveriş ürünleri (`ingredientKey`, miktar notu, alındı durumu, kaynak tarif).
* **Güvenlik Kuralları (`firestore.rules`):** Oturum açmış her kullanıcı yalnızca kendi `userId`'sine ait belgeleri okuyup güncelleyebilir; global `recipes` ve `substitutions` koleksiyonları standart kullanıcılar için salt okunurdur.

## 6. Özgün ve Yaratıcı Özellikler

* **Fiş Tara (OCR) & Beyaz Liste Ayrıştırıcı:** Türk market fişlerindeki adres, KDV, fiyat, poşet ve temizlik gibi gıda dışı satırları eleyerek yalnızca gıda kataloğu ve mutfak sözlüğüyle eşleşen ürünleri tek tıkla kilere aktarır.
* **Kiler-Tarif Eşleştirme Motoru & Alerjen Kalkanı:** Evdeki malzemelere göre her tarifi `(eşleşen / gerekli) * 100` formülüyle canlı puanlar ve kullanıcının alerjenlerini içeren tarifleri otomatik gizler.
* **Akıllı İkame ("Yerine Şunu Koy"):** Eksik malzeme için kilerde bulunan uygun alternatifi önerir ve ikame uygulandığında tarif eşleşme oranını anlık günceller.
* **Dinamik Porsiyon Ölçekleme:** Tarif detayında kişi sayısı değiştirildikçe malzeme gramajları/adetleri ve kalori değerleri gerçek zamanlı olarak yeniden hesaplanır.
* **Eller Serbest Mutfak Modu:** Büyük punto, adım zamanlayıcısı, ekran uyanık tutma ve Türkçe sesli komut/okuma deneyimi sunar.
* **Alışverişten Kilere Tek Tıkla Aktarım:** Markette alınan olarak işaretlenen ürünler tek dokunuşla uygun kategori ve saklama yeriyle kilere taşınır; tarif eşleşmeleri anında güncellenir.

## 7. Yapay Zeka Kullanım Açıklaması

* **Kullanım Amacı:** Proje geliştirme sürecinde yapay zeka araçları; arayüz prototip fikirlerinin üretilmesi, tekrarlı widget kodlarının hızlandırılması, 50 tarif ve 26 ikame kuralından oluşan örnek veri setinin şemaya uygun yapılandırılması, OCR metin temizleme düzenli ifadelerinin (regex) iyileştirilmesi ve Android release APK (R8/ProGuard) ile ekran taşması hatalarının teşhis edilmesi amacıyla yardımcı asistan olarak kullanılmıştır.
* **Doğrudan Yararlanılan Çıktılar:** Başlangıç ekran yerleşim taslakları, örnek başlangıç veri şablonları ve ML Kit için standart R8 `-dontwarn` kural önerileri.
* **Ekip Tarafından Geliştirilen ve Doğrulanan Bölümler:** Uygulamanın 2 kişilik modüler mimarisi, Firebase/Firestore veri şeması ve güvenlik kuralları (`firestore.rules`), ekranlar arası veri kontratları (`SofraAppProvider`, `PortionScalerSlot`), OCR beyaz liste ayrıştırma kuralları, gerçek Android cihaz üzerinde uçtan uca testler (kamera/OCR, sesli komut, dokunma alanı ve dar ekran taşma düzeltmeleri), Git dal yönetimi ve çalışan release APK derlemesi ekip üyeleri tarafından bizzat geliştirilmiş, gözden geçirilmiş ve doğrulanmıştır.

## 8. Grup Üyelerinin Katkıları (2 Kişilik Ekip)

### Ayşenur Bayramoğlu — Temel Altyapı, Kimlik Doğrulama, Kiler/OCR, Alışveriş ve Profil
* Firebase Authentication entegrasyonu, `AuthGate` yönlendirmesi, Giriş, Kayıt, Alerji/Hassasiyet Seçimi ve Demo/Misafir Modu akışları (`lib/features/auth/`).
* Sanal Kilerim ekranı, Temel Mutfak Malzemeleri hızlı anahtarları, Manuel Malzeme Ekleme ve normalize edilmiş `IngredientCatalog` (`lib/features/pantry/`).
* Fiş Tara (OCR) ekranı ve gıda beyaz listeli fiş ayrıştırma servisi (`ReceiptScanScreen`, `ReceiptParserService`).
* Tarif detayına entegre Dinamik Porsiyon Ölçekleme bileşeni (`PortionScalerWidget`).
* Alışveriş Listesi ekranı, manuel ürün ekleme, geri alma ve alınanları tek tıkla kilere aktarma akışı (`lib/features/shopping/`).
* Profil & Ayarlar ekranı (Ad Soyad, Alerjenler, Kalori/Makro Hedefleri, Favori Tarifler, Çıkış Yap) (`lib/features/profile/`).
* Fiziksel cihaz uçtan uca testleri, UI/UX düzeltmeleri ve Android release APK R8/ProGuard yapılandırması.

### Gökçehan Özdemir — Tarif Motoru, Akıllı İkame, Beslenme Takibi ve Eller Serbest Mutfak
* 50 doğrulanmış tarif kataloğu, 26 akıllı ikame kuralı, Firestore güvenlik kuralları (`firestore.rules`) ve katalog seed aracı (`lib/data/seed/`, `tool/`).
* Kiler-Tarif Eşleştirme Motoru (`RecipeMatchingEngine`), Ana Sayfa tarif akışı ve Hızlı/Detaylı Filtreleme ekranları (`lib/features/recipes/`).
* Tarif Detay ekranı, gömülü YouTube video oynatıcısı ve Akıllı İkame (*Yerine Şunu Koy*) akışı.
* Kalori & Beslenme sekmesi, *"Bunu Yedim"* öğün kaydı, günlük makro ilerleme çubukları ve 7 günlük hedef çizgili kalori grafiği (`lib/features/nutrition/`).
* Eller Serbest Mutfak Modu, adım geri sayım sayacı ve cihaz içi Türkçe sesli komut/sesli okuma (`lib/features/hands_free/`).
* Otomatik modül ve widget doğrulama testleri (`test/module_verification_test.dart`, `test/recipe_engine_test.dart`).
