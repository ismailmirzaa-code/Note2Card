# Note2Card

[Türkçe](#türkçe) · [English](#english)

---

## Türkçe

**Note2Card**, kişisel ders notlarınızı (yapıştırılan metin, fotoğraf veya PDF) yapay zeka ile analiz ederek otomatik **konu özeti**, **bilgi kartları** ve **interaktif test soruları** oluşturan; **SM-2 aralıklı tekrar (SRS)** algoritmasıyla kalıcı öğrenme sağlayan, **tamamen cihaz içi (offline-first)** çalışan modern bir Android/Flutter mobil öğrenme uygulamasıdır.

### Özellikler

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

### Ekran Görüntüleri

| Bugün & Seri Takibi | Dersler & Not Analizi | Çalışma Motoru (SRS) | İstatistikler |
| :---: | :---: | :---: | :---: |
| *(Ekran görüntüsü eklenecek)* | *(Ekran görüntüsü eklenecek)* | *(Ekran görüntüsü eklenecek)* | *(Ekran görüntüsü eklenecek)* |

<!-- Ekran görüntülerini docs/screenshots/ klasörüne ekledikten sonra yukarıdaki hücreleri şu şekilde güncelleyebilirsiniz:
![Bugün](docs/screenshots/today.png) -->

### Kurulum (Android APK İndirme)

Herhangi bir kod bilgisi veya bilgisayar kurulumu gerekmeden **Note2Card** uygulamasını doğrudan Android telefonunuza kurabilirsiniz:

1. **APK Dosyasını İndirin:**
   - [GitHub Releases](https://github.com/ismailmirzaa-code/Note2Card/releases) sayfasına gidin.
   - En güncel sürüm altındaki **Assets** bölümünden **`app-release.apk`** dosyasını telefonunuza indirin.
2. **Uygulamayı Kurun:**
   - İndirdiğiniz `app-release.apk` dosyasına dokunun.
   - Android güvenlik uyarısı çıkarsa **Ayarlar → Bu kaynaktan izin ver (Bilinmeyen kaynaklardan uygulama yükle)** seçeneğini açıp kurulumu tamamlayın.
3. **API Anahtarınızı Ekleyin:**
   - Kurulumdan sonra yapay zeka ile not analizini etkinleştirmek için hemen aşağıdaki rehberi izleyerek ücretsiz Gemini API anahtarınızı **Ayarlar** sekmesine ekleyin.

### Gemini API Anahtarı Nasıl Alınır ve Eklenir?

**Note2Card**, güvenlik nedeniyle içinde hiçbir sabitlenmiş (hardcoded) API anahtarı barındırmaz. Notlarınızı yapay zeka ile analiz etmek için kendi **ücretsiz** Google Gemini API anahtarınızı 1 dakikada oluşturup uygulamaya ekleyebilirsiniz:

> **Tamamen Ücretsizdir (Free Tier):** Kişisel çalışma ve not analizi için Google Gemini API'nin ücretsiz katmanı (**Free tier**) fazlasıyla yeterlidir. Anahtar oluşturmak için **kredi kartı veya faturalandırma bilgisi gerekmez**.

1. Telefonunuzdan veya bilgisayarınızdan [https://aistudio.google.com](https://aistudio.google.com) adresine gidin ve **Google hesabınızla** giriş yapın.
2. Sol menüden **"Get API key"** seçeneğine tıklayın.
3. Açılan sayfada **"Create API key"** butonuna basın, bir proje seçerek (veya yeni bir proje oluşturarak) anahtarınızı oluşturun.
4. Oluşturulan **`AIza...`** ile başlayan API anahtarını kopyalayın.
5. **Note2Card** uygulamasını açın ve alt menüden **Ayarlar** sekmesine geçin.
6. **Yapay Zeka (Gemini API)** kartındaki **Gemini API Anahtarı** alanına kopyaladığınız anahtarı yapıştırın (isterseniz **Model Adı** alanını tercih ettiğiniz Gemini modeline göre güncelleyebilirsiniz).
7. **API Ayarlarını Kaydet** butonuna dokunun. Artık ders oluşturup notlarınızı yapay zeka ile kartlara ve testlere dönüştürebilirsiniz!

> **Gizlilik ve Güvenlik Notu:** Girdiğiniz API anahtarı yalnızca telefonunuzdaki yerel uygulama tercihlerinde (`SharedPreferences`) saklanır, doğrudan Google Gemini API uç noktasına gönderilir ve JSON yedek dosyalarına **dahil edilmez**.

### Geliştiriciler İçin Kaynak Koddan Derleme (İsteğe Bağlı)

#### Gereksinimler
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (Dart `>=3.6.0`)
- Android Studio / Android SDK veya Xcode (hedef platforma göre)

```bash
# 1. Depoyu klonlayın
git clone https://github.com/ismailmirzaa-code/Note2Card.git
cd Note2Card

# 2. Bağımlılıkları yükleyin
flutter pub get

# 3. Birim ve widget testlerini çalıştırın
flutter test

# 4. Uygulamayı cihazda veya emülatörde başlatın
flutter run
```

---

## English

**Note2Card** is a clean, minimalist, **offline-first** Android/Flutter mobile learning app that analyzes your personal study notes (pasted text, photos, or PDFs) with AI to automatically generate **topic summaries**, **flashcards**, and **interactive quiz questions**, powered by the **SM-2 Spaced Repetition System (SRS)** and a local SQLite database.

### Features

- **AI-Powered Note Analysis (Google Gemini REST API):**
  - Paste handwritten-to-text notes (e.g., Samsung Notes) or optionally attach gallery/camera images or PDF files.
  - Automatically fixes OCR/spelling mistakes and German special characters (`ä, ö, ü, ß`).
  - Never writes blindly to the database: review, edit, add, or delete generated topics, summaries, flashcards, and questions on the **Preview & Edit** screen before saving.
- **Two Course Modes:**
  - **Language Mode** (`de-DE`, `en-US`, `fr-FR`, `es-ES`, etc.): Color-coded German article badges (`der` blue, `die` red, `das` green), plural/irregular verb (Perfekt) forms, example sentences, text-to-speech pronunciation (`flutter_tts`), and a one-tap `ä, ö, ü, ß` keyboard helper bar.
  - **General Course Mode:** Focused on concept–definition cards, concise explanations, and topic summaries without language-specific clutter.
- **SM-2 Spaced Repetition & 3 Study Modes:**
  - **Daily Smart Review:** Reviews cards due today (`next_review_date <= today`) along with related questions.
  - **Topic-Focused Study:** Practices all cards and questions belonging to a single topic.
  - **Mixed Exam:** Randomized 10- or 20-question test spanning all topics in a course.
- **4 Question Types & Weak Points List:**
  - 3D flip **Flashcards** (Hard / Medium / Easy), **Multiple Choice** (AI-generated + dynamically derived 4-option questions from your card pool), **Fill-in-the-Blank / Typing**, and **Article Selection (`der / die / das`)**.
  - Missed items automatically enter the **Weak Points** list and are cleared once answered correctly twice in a row in Weak Points mode.
- **100% Local SQLite Storage & JSON Backup/Restore:**
  - No backend or account required; all courses, topics, cards, questions, and study logs stay locally on your device in SQLite (`sqflite`).
  - One-tap full JSON export/share and schema-validated import with **Overwrite** or **Merge** modes.
- **Pure-Flutter Statistics & Streak Tracking:**
  - Zero external chart libraries: last-7-days bar chart, card mastery distribution bar (New / Learning / Mastered), weakest-first topic accuracy list, and daily streak tracking built with pure Flutter widgets and Material 3 Light/Dark/System themes.

### Screenshots

| Today & Streak | Courses & Note Analysis | Study Engine (SRS) | Statistics |
| :---: | :---: | :---: | :---: |
| *(Screenshot coming soon)* | *(Screenshot coming soon)* | *(Screenshot coming soon)* | *(Screenshot coming soon)* |

<!-- Once you add images under docs/screenshots/, replace the placeholders above like:
![Today](docs/screenshots/today.png) -->

### Installation (Android APK Download)

You don't need any coding knowledge or development tools to install **Note2Card** on your Android phone:

1. **Download the APK:**
   - Open the [GitHub Releases](https://github.com/ismailmirzaa-code/Note2Card/releases) page.
   - Under the latest release's **Assets** section, download **`app-release.apk`** to your Android device.
2. **Install the App:**
   - Tap the downloaded `app-release.apk` file.
   - If Android prompts you, enable **Allow from this source (Install unknown apps)** in Settings and complete the installation.
3. **Add Your API Key:**
   - Follow the step-by-step guide right below to create your free Gemini API key and paste it into the **Settings (Ayarlar)** tab.

### How to Get and Add a Gemini API Key

For security, **Note2Card** does not include any hardcoded API keys. You can generate your own **free** Google Gemini API key in under a minute and add it inside the app:

> **100% Free (Free Tier):** Google Gemini's **Free tier** is more than enough for personal studying and note analysis. **No credit card or billing setup is required** to create a key.

1. Open [https://aistudio.google.com](https://aistudio.google.com) in your browser and sign in with your **Google account**.
2. From the left navigation menu, click **"Get API key"**.
3. Click **"Create API key"**, select a project (or create a new one), and generate your key.
4. Copy the generated API key starting with **`AIza...`**.
5. Open **Note2Card** on your phone and go to the **Ayarlar (Settings)** tab from the bottom navigation bar.
6. Paste your key into the **Gemini API Anahtarı (Gemini API Key)** field inside the AI settings card (you can also customize the **Model Adı / Model Name** field if desired).
7. Tap **API Ayarlarını Kaydet (Save API Settings)**. You're ready to create courses and turn your notes into flashcards and quizzes!

> **Privacy & Security Note:** Your API key is stored solely on your device in local `SharedPreferences`, sent directly to the Google Gemini REST API endpoint, and is **never included** in exported JSON backups.

### Building from Source for Developers (Optional)

#### Tech Stack
- **Framework:** Flutter (Dart `>=3.6.0`, Null Safety, Material 3)
- **Database:** `sqflite`, `path`
- **State Management:** `provider`
- **AI Client:** Direct `http` calls to the Google Gemini REST API
- **Other Packages:** `shared_preferences`, `flutter_tts`, `image_picker`, `file_picker`, `path_provider`, `share_plus`

#### Run Locally

```bash
# 1. Clone the repository
git clone https://github.com/ismailmirzaa-code/Note2Card.git
cd Note2Card

# 2. Install dependencies
flutter pub get

# 3. Run unit and widget tests
flutter test

# 4. Run on a device or emulator
flutter run
```

### Project Structure / Proje Yapısı

```text
lib/
├── main.dart
├── models/       # Course, topic, card, question, study log, and stats models
├── providers/    # SettingsProvider, CourseProvider, StudySessionController
├── screens/      # Today, Courses, Stats, Settings, Add Note, Preview, Study Session
├── services/     # SQLite, Gemini REST API, SM-2 SRS, TTS, JSON Backup/Restore
├── theme/        # Material 3 Light/Dark themes and German article colors
└── widgets/      # Flashcard, MCQ, Fill-Blank, Article Choice, Char Bar, Pure-Flutter Charts
test/             # Model, Gemini JSON parsing, SRS/study engine, backup, and widget tests
```
