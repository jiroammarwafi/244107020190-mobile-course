# #10 | Integrasi Fitur AI — Campus AI Assistant

Integrasi fitur **Asisten AI Kampus** (*Chat Interface* berbasis Gemini LLM API dengan penyimpanan API key terenkripsi, sanitasi privasi, cache respons, rate-limit, dan *offline local fallback*) ke dalam proyek **Campus Notify** (`07-week-7-clean-architecture/campus_notify`).

---

## Fitur AI yang Diintegrasikan

1. **Chat Asisten Kampus (`AiChatPage`):**
   - Antarmuka chat dengan *quick-prompt chips* (`Jadwal UTS?`, `Info Beasiswa?`, `Kelas Mobile?`), indikator loading, dan badge khusus saat mode fallback lokal aktif.
   - Dialog pengaturan **Gemini API Key** yang tersimpan aman di `FlutterSecureStorage` (`AiKeyStore`).
2. **Clean Architecture (`lib/features/ai_assistant/`):**
   - **Domain:** `ChatMessage` entity, `AiRepository` interface, dan `AskCampusAssistant` use case (validasi input + sanitasi NIK/telepon).
   - **Data:** `AiKeyStore` (`FlutterSecureStorage`) dan `AiRepositoryImpl` (`Dio` + cache in-memory + batas 20 request/sesi).
   - **Presentation:** `AiChatNotifier` (`NotifierProvider`) dengan mekanisme *local fallback* berbasis data pengumuman.

---

## Arsitektur & Aliran Data

```text
AiChatPage (UI)
   │
   ▼
AiChatNotifier (State + Local Fallback)
   │
   ▼
AskCampusAssistant (Validasi + Sanitasi PII)
   │
   ▼
AiRepository (Interface di Domain)
   ▲
   │
AiRepositoryImpl (Cache + Rate Limit + Dio HTTPS) ──► Gemini API
   │
   └──► AiKeyStore (FlutterSecureStorage)
```

---

## Tabel Risiko & Mitigasi Privasi / Biaya

| Risiko | Mitigasi yang Diterapkan di Kode |
|---|---|
| **Kebocoran API Key** | API key tidak di-hardcode di kode sumber atau Git; disimpan di `FlutterSecureStorage` (`AiKeyStore`) dan tidak pernah di-log. |
| **Bocor Data Pribadi (PII)** | `AskCampusAssistant.sanitizeSensitiveData()` otomatis menyensor pola NIK 16 digit dan nomor HP (`+62`/`08`) sebelum dikirim ke AI API; konteks hanya berisi ringkasan pengumuman publik. |
| **Biaya Melonjak / Spam** | `AiRepositoryImpl` menerapkan in-memory `_responseCache` untuk pertanyaan berulang serta batas `maxRequestsPerSession = 20`. |
| **API Error / Offline / Tanpa Key** | Menampilkan banner informasi ramah dan langsung beralih ke `_buildLocalFallback()` berbasis pencarian pengumuman lokal. |

---

## Cara Menjalankan

```powershell
cd 07-week-7-clean-architecture\campus_notify
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter run
```

---

## Hasil Verifikasi Mesin & Screenshot

- `dart format --output=none --set-exit-if-changed lib test`: **Lolos (0 perubahan dibutuhkan)**
- `flutter analyze`: **`No issues found!` (0 error, 0 warning, 0 info)**
- `flutter test`: **18 test lulus semua (`All tests passed!`)**, termasuk [`test/ai_assistant_test.dart`](../07-week-7-clean-architecture/campus_notify/test/ai_assistant_test.dart) dan [`test/widget_test.dart`](../07-week-7-clean-architecture/campus_notify/test/widget_test.dart).
- Grep sterilitas `domain/` & `core/`: **0 hasil** (`DOM_MATCHES=0`).

| Kondisi Uji | Screenshot |
|---|---|
| Entry point Asisten AI di Beranda | [`screenshots/home-ai-entry.png`](screenshots/home-ai-entry.png) |
| Chat Asisten AI (mode fallback lokal aktif) | [`screenshots/ai-chat-response.png`](screenshots/ai-chat-response.png) |
| Dialog pengaturan API Key (Secure Storage) | [`screenshots/ai-apikey-dialog.png`](screenshots/ai-apikey-dialog.png) |

---

## Refleksi

1. **Fitur AI mana yang Anda integrasikan dan mengapa?**
   Saya mengintegrasikan **Chat Asisten Kampus** berbasis LLM (Gemini API) karena mahasiswa sering membutuhkan jawaban cepat mengenai jadwal UTS, beasiswa, dan perubahan ruang kuliah tanpa harus membaca seluruh daftar pengumuman satu per satu.
2. **Bagaimana Anda melindungi privasi pengguna saat menggunakan AI API?**
   API key disimpan di `FlutterSecureStorage` (bukan di kode), konteks yang dikirim ke AI hanya ringkasan pengumuman umum (tanpa data akun mahasiswa), dan `AskCampusAssistant` menyensor pola NIK serta nomor telepon sebelum request dikirim.
3. **Fallback apa yang Anda sediakan jika layanan AI error?**
   Jika API key belum diisi, kuota habis, atau jaringan bermasalah, `AiChatNotifier` menampilkan notifikasi status dan otomatis menjalankan `_buildLocalFallback()` yang mencocokkan kata kunci pertanyaan dengan data pengumuman lokal.
4. **Satu hal yang Anda pelajari tentang UX fitur AI di mobile?**
   Pengguna mobile membutuhkan *quick-prompt chips* agar tidak perlu mengetik panjang, indikator loading yang jelas, dan respons *graceful fallback* sehingga aplikasi tetap berguna meskipun layanan AI sedang offline.
