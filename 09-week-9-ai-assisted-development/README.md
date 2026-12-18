# #09 | AI-Assisted Development / Vibe Coding — Campus Notify

Penambahan fitur **pencarian judul & kategori pengumuman + empty state** pada proyek **Campus Notify** (`07-week-7-clean-architecture/campus_notify`) menggunakan siklus *AI-Assisted Development* (*Prompt → Generate → Verify → Test → Refactor → Explain*).

---

## Fitur yang Ditambahkan

- **Use Case Pencarian (`SearchAnnouncements`):** Filter *case-insensitive* pada judul dan kategori pengumuman, tetap menjaga urutan terbaru di [`search_announcements.dart`](../07-week-7-clean-architecture/campus_notify/lib/features/announcements/domain/usecases/search_announcements.dart).
- **State Pencarian (Riverpod 3):** `AnnouncementQueryNotifier` (`NotifierProvider`) dan `filteredAnnouncementsProvider` di [`announcements_providers.dart`](../07-week-7-clean-architecture/campus_notify/lib/features/announcements/presentation/providers/announcements_providers.dart).
- **Search Bar & Empty State Kontekstual:** `TextField` pencarian + tombol clear (`X`) dan pesan khusus ketika query tidak menemukan hasil di [`home_page.dart`](../07-week-7-clean-architecture/campus_notify/lib/features/announcements/presentation/pages/home_page.dart).

---

## Prompt Inti (5 Slot)

Prompt lengkap (Peran, Konteks, Tugas, Batas, Output) beserta catatan halusinasi dan tabel terima/tolak saran AI terdokumentasi di [`docs/ai-log.md`](docs/ai-log.md).

---

## Stack Teknologi & Cara Menjalankan

- **Flutter** (Dart `^3.13.2`), **Riverpod** (`^3.5.0`), **GoRouter**, **Dio**, **Firebase Messaging**, **Flutter Local Notifications**.

```powershell
cd 07-week-7-clean-architecture\campus_notify
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter run
```

---

## Hasil Verifikasi Mesin & Uji Manual

- `dart format --output=none --set-exit-if-changed lib test`: **Lolos (0 perubahan dibutuhkan)**
- `flutter analyze`: **`No issues found!` (0 error, 0 warning, 0 info)**
- `flutter test`: **13 test lulus semua (`All tests passed!`)**, termasuk [`test/search_announcements_test.dart`](../07-week-7-clean-architecture/campus_notify/test/search_announcements_test.dart) dan [`test/widget_test.dart`](../07-week-7-clean-architecture/campus_notify/test/widget_test.dart).
- Grep sterilitas `domain/` & `core/`: **0 hasil** (`DOM_MATCHES=0`).

### Screenshot Uji Manual (3 Query)

| Kondisi Uji | Query | Screenshot |
|---|---|---|
| Semua pengumuman (query kosong) | `""` | [`screenshots/search-all.png`](screenshots/search-all.png) |
| Query cocok (*case-insensitive*) | `"beasiswa"` | [`screenshots/search-match.png`](screenshots/search-match.png) |
| Query tidak cocok (*empty state*) | `"zzz"` | [`screenshots/search-empty.png`](screenshots/search-empty.png) |

---

## Refleksi

1. **Satu halusinasi AI apa yang Anda temukan dan bagaimana membuktikannya?**
   AI mengusulkan `StateProvider` (API Riverpod versi lama) dan melakukan filter *case-sensitive* langsung di dalam `HomePage.build()`. Masalah ini dibuktikan dengan mengecek `pubspec.yaml` (`flutter_riverpod: ^3.5.0`) serta menulis unit test *case-insensitive* di `test/search_announcements_test.dart`.
2. **Prompt mana yang paling membantu dan apa yang Anda ubah?**
   Prompt 5-slot yang menyertakan versi `flutter_riverpod: ^3.5.0`, kontrak `AnnouncementRepository`, dan larangan menaruh logika di widget. Perubahan terpenting adalah membatasi ruang lingkup hanya satu fitur kecil + menyertakan syarat test sukses & gagal.
3. **Satu refactor apa yang Anda lakukan pada kode AI?**
   Memindahkan logika filter dari widget ke `SearchAnnouncements.filter(...)` di layer `domain/usecases/` serta mengganti `StateProvider` menjadi `NotifierProvider` (`AnnouncementQueryNotifier`).
4. **Keputusan terima/tolak mana yang paling sulit?**
   Menolak saran AI menambahkan `rxdart` + `debounceTime` untuk input pencarian: meskipun terasa "lebih canggih", untuk daftar lokal di memori hal itu menambah dependensi baru tanpa manfaat nyata (*over-engineering*).
