# Note2Card — Akıllı Notlar (SRS)

[Türkçe](#türkçe) · [English](#english)

---

## Türkçe

Kişisel ders notlarını (yapıştırılan metin, fotoğraf veya PDF) yapay zeka ile analiz ederek otomatik **konu özeti**, **bilgi kartları** ve **interaktif test soruları** oluşturan; **SM-2 aralıklı tekrar (SRS)** algoritmasıyla kalıcı öğrenme sağlayan, **tamamen cihaz içi (offline-first)** çalışan modern bir Flutter mobil öğrenme uygulamasıdır.

### Temel Özellikler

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

### Teknoloji Yığını

- **Framework:** Flutter (Dart, Null Safety, Material 3)
- **Yerel Veritabanı:** `sqflite`, `path`
- **Durum Yönetimi:** `provider`
- **Yapay Zeka İstemcisi:** Doğrudan `http` ile Google Gemini REST API
- **Diğer Paketler:** `shared_preferences`, `flutter_tts`, `image_picker`, `file_picker`, `path_provider`, `share_plus`

### Kurulum

#### Gereksinimler
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (Dart `>=3.6.0`)
- Android Studio / Android SDK veya Xcode (hedef platforma göre)

#### Projeyi Çalıştırma

```bash
# 1. Depoyu klonlayın
git clone https://github.com/ismailmirzaa-code/Note2Card.git
cd Note2Card

# 2. Bağımlılıkları yükleyin
flutter pub get

# 3. Birim testlerini çalıştırın
flutter test

# 4. Uygulamayı cihazda veya emülatörde başlatın
flutter run
```

### Gemini API Anahtarı Nasıl Alınır ve Eklenir?

Bu proje güvenlik nedeniyle **hiçbir sabitlenmiş (hardcoded) API anahtarı içermez**. Not analiz özelliğini kullanmak için kendi ücretsiz Google Gemini API anahtarınızı uygulama içinden girebilirsiniz:

1. Tarayıcınızda [Google AI Studio](https://aistudio.google.com/apikey) sayfasına gidin ve Google hesabınızla giriş yapın.
2. **Create API key** butonuna tıklayarak yeni bir ücretsiz Gemini API anahtarı oluşturun ve kopyalayın (`AIza...` ile başlar).
3. Uygulamayı açın ve alt menüden **Ayarlar** sekmesine geçin.
4. **Yapay Zeka (Gemini API)** kartındaki **Gemini API Anahtarı** alanına kopyaladığınız anahtarı yapıştırın.
5. İsterseniz **Model Adı** alanını kullanmak istediğiniz Gemini modeline göre güncelleyin (ör. `gemini-2.5-flash` veya tercih ettiğiniz güncel model).
6. **API Ayarlarını Kaydet** butonuna dokunun.

> **Gizlilik ve Güvenlik Notu:** Girdiğiniz API anahtarı yalnızca cihazınızdaki yerel uygulama tercihlerinde (`SharedPreferences`) saklanır, doğrudan Google Gemini API uç noktasına gönderilir ve JSON yedek dosyalarına **dahil edilmez**.

---

## English

**Note2Card** is a clean, minimalist, **offline-first** Flutter mobile learning app that analyzes your personal study notes (pasted text, photos, or PDFs) with AI to automatically generate **topic summaries**, **flashcards**, and **interactive quiz questions**, powered by the **SM-2 Spaced Repetition System (SRS)** and a local SQLite database.

### Key Features

- **AI-Powered Note Analysis (Google Gemini REST API):**
  - Paste handwritten-to-text notes (e.g., Samsung Notes) or optionally attach gallery/camera images or PDF files.
  - Automatically fixes OCR/spelling mistakes and German special characters (`ä, ö, ü, ß`).
  - Never saves blindly to the database: review, edit, add, or delete generated topics, summaries, flashcards, and questions on the **Preview & Edit** screen before saving.
- **Two Course Modes:**
  - **Language Mode** (`de-DE`, `en-US`, `fr-FR`, `es-ES`, etc.): Color-coded German article badges (`der` blue, `die` red, `das` green), plural/irregular verb (Perfekt) forms, example sentences, text-to-speech pronunciation (`flutter_tts`), and a one-tap `ä, ö, ü, ß` keyboard helper bar.
  - **General Course Mode:** Focused on concept–definition cards, clear explanations, and topic summaries without language-specific clutter.
- **SM-2 Spaced Repetition & 3 Study Modes:**
  - **Daily Smart Review:** Reviews cards due today (`next_review_date <= today`) along with related questions.
  - **Topic-Focused Study:** Practices all cards and questions belonging to a single topic.
  - **Mixed Exam:** Randomized 10- or 20-question test spanning all topics in a course.
- **4 Question Types & Weak Points List:**
  - 3D flip **Flashcards** (Hard / Medium / Easy), **Multiple Choice** (AI-generated + dynamically derived 4-option questions from your card pool), **Fill-in-the-Blank / Typing**, and **Article Selection (`der / die / das`)**.
  - Missed items automatically enter the **Weak Points** list and are cleared once answered correctly twice in a row in Weak Points mode.
- **100% Local SQLite Storage & JSON Backup/Restore:**
  - No backend or account required; all courses, topics, cards, questions, and study logs live locally in SQLite (`sqflite`).
  - One-tap full JSON export/share and schema-validated import with **Overwrite** or **Merge** options.
- **Pure-Flutter Statistics & Streak Tracking:**
  - Zero external chart libraries: last-7-days bar chart, card mastery distribution bar (New / Learning / Mastered), weakest-first topic accuracy list, and daily streak tracking built with pure Flutter widgets and Material 3 Light/Dark/System themes.

### Tech Stack

- **Framework:** Flutter (Dart, Null Safety, Material 3)
- **Local Database:** `sqflite`, `path`
- **State Management:** `provider`
- **AI Integration:** Direct `http` calls to the Google Gemini REST API
- **Other Packages:** `shared_preferences`, `flutter_tts`, `image_picker`, `file_picker`, `path_provider`, `share_plus`

### Getting Started

#### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (Dart `>=3.6.0`)
- Android Studio / Android SDK or Xcode (depending on target platform)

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

### How to Get & Configure Your Free Gemini API Key

For security, this repository **does not contain any hardcoded API keys**. To use AI note analysis, bring your own free Google Gemini API key inside the app:

1. Visit [Google AI Studio](https://aistudio.google.com/apikey) and sign in with your Google account.
2. Click **Create API key** to generate a free Gemini API key (starts with `AIza...`) and copy it.
3. Open the app and navigate to the **Ayarlar (Settings)** tab.
4. Paste your key into the **Gemini API Anahtarı (Gemini API Key)** field.
5. Optionally adjust the **Model Adı (Model Name)** field to the Gemini model you prefer (e.g. `gemini-2.5-flash` or another supported model).
6. Tap **API Ayarlarını Kaydet (Save API Settings)**.

> **Privacy & Security Note:** Your API key is stored solely on your device in local `SharedPreferences`, sent directly to the Google Gemini REST API endpoint, and is **never included** in exported JSON backups.

---

## Project Structure / Proje Yapısı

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
