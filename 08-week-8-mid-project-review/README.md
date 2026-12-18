# #08 | Mid Project Review & Code Review — Campus Notify

Laporan evaluasi paruh semester, penerapan **Git Flow**, **GitHub Actions CI**, **Code Review**, dan verifikasi mutu pada proyek **Campus Notify** (`07-week-7-clean-architecture/campus_notify`).

---

## Status Kesiapan Paruh Semester

Fondasi aplikasi **Campus Notify** hingga Minggu 8 telah memenuhi seluruh kriteria kesiapan tengah semester:
- **Autentikasi & Keamanan (Week 6):** Login dengan `flutter_secure_storage`, auto-refresh token pada HTTP `401`, dan route guard `GoRouter`.
- **FCM & Deep Linking (Week 6):** Izin notifikasi, lifecycle token (`getToken`, `onTokenRefresh`), topic broadcast `pengumuman-kampus`, dan navigasi `/pengumuman/:id` di 3 app state.
- **Clean Architecture (Week 7):** Pemisahan `feature-first` (`auth`, `announcements`, `notifications`) dengan arah dependensi `presentation -> domain <- data` (0 pelanggaran grep).
- **Hygiene & CI (Week 8):** Branching `develop` + `fix/code-hygiene-and-ci`, formatter rapi, `flutter analyze` bersih dari error, test hijau, serta workflow CI otomatis di `.github/workflows/ci.yml`.

---

## Peta Branch, Issue & Pull Request

| Komponen | Nama / Target | Keterangan |
|---|---|---|
| **Protected Branch** | `main` | Branch rilis stabil (tidak ada commit langsung) |
| **Integration Branch** | `develop` | Target default semua Pull Request |
| **Working Branch** | `fix/code-hygiene-and-ci` | Perbaikan kecil (< 300 baris): lint, empty-state `HomePage`, test, dan CI |
| **CI Workflow** | [`.github/workflows/ci.yml`](../.github/workflows/ci.yml) | Otomatis menjalankan format, analyze, dan test pada setiap PR |

---

## Stack Teknologi & Cara Menjalankan

- **Flutter** (Dart SDK `^3.13.2`), **Riverpod**, **GoRouter**, **Dio**, **Flutter Secure Storage**, **Firebase Messaging**, **Flutter Local Notifications**.

```powershell
cd 07-week-7-clean-architecture\campus_notify
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

---

## Bukti Mesin Hijau (Static Analysis, Format & Test)

- `dart format --output=none --set-exit-if-changed lib test`: **Lolos (0 perubahan dibutuhkan)**
- `flutter analyze`: **0 error** (lint `prefer_initializing_formals` telah dibersihkan)
- `flutter test`: **8 test lulus semua** (`GetAnnouncements`, `LoginUser`, `Core format`, `AnnouncementPage`, dan `HomePage` empty-state)

---

## Dokumentasi Pendukung

- [`docs/review-checklist.md`](docs/review-checklist.md) — Audit riwayat Git, rewrite 3 commit konvensional, checklist kesiapan mid-review, template PR, dan checklist peer review.
- [`docs/ai-review-vs-keputusan.md`](docs/ai-review-vs-keputusan.md) — Prompt AI Reviewer, 5 temuan AI, verifikasi manual, dan alasan penolakan/penerimaan.

---

## Refleksi

1. **Apa beda LGTM buta dengan approve yang bertanggung jawab? Apa risikonya bagi tim?**
   *LGTM buta* menyetujui PR tanpa mengecek kode, menjalankan test, atau memverifikasi arsitektur; risikonya adalah bug tersembunyi, pelanggaran dependency rule, dan technical debt yang menumpuk di `develop`. *Approve yang bertanggung jawab* dilakukan setelah reviewer memeriksa logika, memastikan test/CI hijau, dan memvalidasi kesesuaian arsitektur.
2. **Kapan komentar wajib berstatus *request changes*, dan kapan cukup saran?**
   Status *request changes* wajib diberikan jika ada bug kebenaran (null/error path tidak ditangani), kebocoran secret/keamanan, pelanggaran dependency rule (misalnya `domain` mengimpor `Flutter`/`Dio`), atau test yang hilang/gagal. Komentar cukup berupa *saran* jika hanya menyangkut penamaan variabel minor atau alternatif gaya penulisan yang tidak memengaruhi kebenaran.
3. **Bagian mana dari review AI yang Anda tolak atau sederhanakan, dan mengapa?**
   Saya menolak saran AI untuk memaksa pemanggilan `_dio.get('/announcements')` tanpa fallback karena server kampus masih mock, serta menolak memindahkan `registerBackgroundPushHandler()` ke method kelas karena FCM mewajibkan fungsi top-level beranotasi `@pragma('vm:entry-point')`. Detailnya ada di [`docs/ai-review-vs-keputusan.md`](docs/ai-review-vs-keputusan.md).
4. **Satu hal konkret yang Anda perbaiki setelah review — apa dampaknya?**
   Menambahkan penanganan *empty state* pada `HomePage` beserta widget test-nya, serta mengaktifkan `.github/workflows/ci.yml`. Dampaknya, UI tetap informatif saat data kosong dan setiap PR berikutnya otomatis terjaga kualitas format, analisis statis, serta test-nya.
