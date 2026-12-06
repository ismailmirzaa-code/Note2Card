# Akıllı Notlar (SRS)

Kişisel ders notlarını (yapıştırılan metin, fotoğraf veya PDF) yapay zeka ile analiz ederek otomatik **konu özeti**, **bilgi kartları** ve **interaktif test soruları** oluşturan; **SM-2 aralıklı tekrar (SRS)** algoritmasıyla kalıcı öğrenme sağlayan, **tamamen cihaz içi (offline-first)** çalışan modern bir Flutter mobil öğrenme uygulamasıdır.

---

## Temel Özellikler

- **Yapay Zeka Destekli Not Analizi (Google Gemini REST API):**
  - El yazısı/metin çıktısını (ör. Samsung Notes) yapıştırın veya opsiyonel olarak galeri/kamera fotoğrafı ya da PDF ekleyin.
  - Metindeki OCR/yazım hataları ve Almanca özel karakterler (`ä, ö, ü, ß`) otomatik düzeltilir.
  - Analiz sonucu doğrudan veritabanına yazılmaz; **Önizleme ve Düzenleme** ekranında konu başlığı, özet, kartlar ve sorular gözden geçirilip düzenlendikten sonra kaydedilir.
- **İki Farklı Ders Profili:**
  - **Dil Modu** (`de-DE`, `en-US`, `fr-FR`, `es-ES` vb.): Almanca artikel renklendirme (`der` mavi, `die` kırmızı, `das` yeşil), çoğul/fiil (Perfekt) çekimleri, örnek cümleler, `flutter_tts` ile sesli telaffuz ve tek dokunuşluk `ä, ö, ü, ß` klavye yardımcı barı.
  - **Genel Ders Modu:** Kavram–tanım kartları, kısa açıklamalar ve konu özeti odaklı sade arayüz.
- **SM-2 Aralıklı Tekrar (SRS) ve 3 Çalışma Modu:**
  - **Günlük Akıllı Tekrar:** Tekrar zamanı gelmiş (`next_review_date <= bugün`) kartlar ve ilgili sorular.
  - **Konu Odaklı Çalışma:** Seçilen tek konuya ait tüm kart ve sorular.
  - **Karma Sınav:** Seçilen dersteki tüm konulardan rastgele 10 veya 20 soruluk karma test.
- **4 Soru Tipi ve Hata Defteri (Zayıf Noktalar):**
  - 3D çevirmeli **Flashcard** (Zor / Orta / Kolay), **Çoktan Seçmeli** (AI + kart havuzundan dinamik 4 şık), **Boşluk Doldurma / Yazma** ve **Artikel Seçme (`der / die / das`)**.
  - Yanlış cevaplanan öğeler otomatik olarak **Hata Defteri**'ne düşer; bu modda art arda 2 kez doğru bilindiğinde listeden çıkar.
- **Tamamen Yerel SQLite Veritabanı ve JSON Yedekleme:**
  - Harici sunucu veya üyelik gerektirmez; tüm veriler cihaz içi SQLite (`sqflite`) veritabanında saklanır.
  - Tek tıkla tüm tabloları JSON olarak dışa aktarma/paylaşma ve şema doğrulamalı geri yükleme (**Üzerine Yaz** veya **Birleştir**).
- **Saf Flutter İstatistikler ve Seri Takibi:**
  - Harici grafik paketi olmadan saf Flutter widget'larıyla 7 günlük aktivite çubuk grafiği, kart ustalık dağılımı (Yeni / Öğreniliyor / Ustalaşıldı), zayıf konulara göre sıralı başarı oranları ve günlük seri (streak) takibi.
  - Açık, Koyu ve Sistem teması destekli Material 3 tasarım.

---

## Teknoloji Yığını

- **Framework:** Flutter (Dart, Null Safety, Material 3)
- **Yerel Veritabanı:** `sqflite`, `path`
- **Durum Yönetimi:** `provider`
- **Yapay Zeka İstemcisi:** Doğrudan `http` ile Google Gemini REST API
- **Diğer Paketler:** `shared_preferences`, `flutter_tts`, `image_picker`, `file_picker`, `path_provider`, `share_plus`

---

## Kurulum

### Gereksinimler
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (Dart `>=3.6.0`)
- Android Studio / Android SDK veya Xcode (hedef platforma göre)

### Projeyi Çalıştırma

```bash
# 1. Depoyu klonlayın
git clone https://github.com/ismailmirzaa-code/akilli-notlar-srs.git
cd akilli-notlar-srs

# 2. Bağımlılıkları yükleyin
flutter pub get

# 3. Birim testlerini çalıştırın
flutter test

# 4. Uygulamayı cihazda veya emülatörde başlatın
flutter run
```

---

## Gemini API Anahtarı Nasıl Alınır ve Eklenir?

Bu proje güvenlik nedeniyle **hiçbir sabitlenmiş (hardcoded) API anahtarı içermez**. Not analiz özelliğini kullanmak için kendi ücretsiz Google Gemini API anahtarınızı uygulama içinden girebilirsiniz:

1. Tarayıcınızda [Google AI Studio](https://aistudio.google.com/apikey) sayfasına gidin ve Google hesabınızla giriş yapın.
2. **Create API key** butonuna tıklayarak yeni bir ücretsiz Gemini API anahtarı oluşturun ve kopyalayın (`AIza...` ile başlar).
3. Uygulamayı açın ve alt menüden **Ayarlar** sekmesine geçin.
4. **Yapay Zeka (Gemini API)** kartındaki **Gemini API Anahtarı** alanına kopyaladığınız anahtarı yapıştırın.
5. İsterseniz **Model Adı** alanını kullanmak istediğiniz Gemini modeline göre güncelleyin (ör. `gemini-2.5-flash` veya tercih ettiğiniz güncel model).
6. **API Ayarlarını Kaydet** butonuna dokunun.

> **Gizlilik ve Güvenlik Notu:** Girdiğiniz API anahtarı yalnızca cihazınızdaki yerel uygulama tercihlerinde (`SharedPreferences`) saklanır, doğrudan Google Gemini API uç noktasına gönderilir ve JSON yedek dosyalarına **dahil edilmez**.

---

## Proje Yapısı

```text
lib/
├── main.dart
├── models/       # Ders, konu, kart, soru, çalışma kaydı ve istatistik modelleri
├── providers/    # SettingsProvider, CourseProvider, StudySessionController
├── screens/      # Bugün, Dersler, İstatistik, Ayarlar, Not Ekleme, Önizleme, Çalışma
├── services/     # SQLite, Gemini REST API, SM-2 SRS, TTS, JSON Yedekleme
├── theme/        # Material 3 Açık/Koyu tema ve Almanca artikel renkleri
└── widgets/      # Flashcard, MCQ, Boşluk Doldurma, Artikel, Klavye Barı, Grafikler
test/             # Model, Gemini JSON ayrıştırma, SRS/çalışma motoru ve yedekleme testleri
```
