# Kiler & Sofra (Smart Pantry & Recipe App)

Dolaptaki malzemelere göre uyarlanan akıllı tarif keşif, sanal kiler yönetimi, fiş tarama (OCR), haftalık kalori takibi ve eller serbest pişirme asistanı.

## Klasör Yapısı (2 Kişilik Ekip Mimarisi)
- `lib/core/`: Warm Culinary Modern tema (`#5D181E`, `#F4B400`, `#FAF9F6`) ve ortak bileşenler.
- `lib/data/`: Ortak 6 Cloud Firestore koleksiyonu modelleri (`users`, `pantry`, `recipes`, `substitutions`, `daily_logs`, `shopping_list`), `FirestoreService` (offline persistence aktif), başlangıç seed verileri ve `SofraAppProvider`.
- `lib/features/recipes/`: **[2. Kişi]** Ana Sayfa eşleştirme motoru `(eşleşen / gerekli) * 100`, Hızlı/Detaylı Filtreler, Tarif Detay, Akıllı İkame (*Yerine Şunu Koy*), YouTube gömülü oynatıcı (`video_id`).
- `lib/features/nutrition/`: **[2. Kişi]** *"Bunu Yedim"* akışı, Günlük Özet Halkası, Makro Çubukları, 7 Günlük Hedef Çizgili Kalori Grafiği.
- `lib/features/hands_free/`: **[2. Kişi]** Eller Serbest Mutfak Modu (büyük punto, `wakelock_plus`, geri sayım sayacı, cihaz içi Türkçe STT/TTS sesli komutları).
- `lib/features/shell/`: 5 sekmeli alt navigasyon kabuğu (`Tarifler`, `Kilerim`, `Kalori`, `Alışveriş`, `Profil`) ve 1. Kişi entegrasyon slotları.
- `stitch_smart_pantry_recipe_app/`: UI/UX prototipleri ve tasarım sistemi rehberi (`DESIGN.md`).

## 1. Kişi Entegrasyon Noktaları
- **Porsiyon Ölçekleme:** `lib/features/recipes/widgets/portion_scaler_slot.dart` arayüzü (`baseServings`, `currentServings`, `onChanged`) üzerinden Tarif Detay ekranına doğrudan bağlıdır.
- **Sanal Kilerim, Alışveriş & Profil Sekmeleri:** `lib/features/shell/main_shell_screen.dart` içindeki 1, 3 ve 4. sekme bileşenleri 1. Kişinin final ekranlarıyla birebir değiştirilebilir; tüm veri akışı ortak Firestore koleksiyonları üzerinden canlı senkronize olur.
