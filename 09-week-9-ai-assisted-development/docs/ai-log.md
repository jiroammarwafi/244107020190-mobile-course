# AI-Assisted Development Log — Week 09 (Search Announcements)

Dokumen ini mencatat siklus lengkap **AI-Assisted Development** (*Prompt → Generate → Verify → Test → Refactor → Explain*) untuk penambahan fitur **pencarian pengumuman + empty state** pada `07-week-7-clean-architecture/campus_notify`.

---

## 1. Prompt Inti (Formula 5 Slot)

```text
Peran: Senior Flutter developer
Konteks:
- Proyek: campus_notify (Clean Architecture feature-first: presentation -> domain <- data)
- Stack: flutter_riverpod (^3.5.0), go_router, dio, firebase_messaging
- Kontrak domain: AnnouncementRepository.fetchAnnouncements()
- Token/API key diganti TOKEN_PLACEHOLDER (tidak menempel secret)
Tugas:
Tambahkan fitur pencarian judul & kategori pengumuman + empty state pada HomePage.
Batas:
- Jangan ubah struktur layer atau dependency rule (domain bebas Flutter/Dio/Firebase).
- Jangan memanggil Dio/Repository langsung dari widget.
- Kode ringkas dan terpecah per layer.
Output:
- SearchAnnouncements use case di domain/usecases/
- Provider query + filteredAnnouncementsProvider di presentation/providers/
- Search bar + empty state di HomePage
- Unit test (search sukses, case-insensitive, tak cocok, failure) + widget test empty state
```

---

## 2. Output Awal AI & Halusinasi/Bug yang Ditemukan

Pada draf awal yang dihasilkan AI, ditemukan **2 masalah nyata** saat diverifikasi terhadap `pubspec.yaml` dan test:

### A. Halusinasi API Package Kadaluarsa (`StateProvider` di Riverpod 3)
- **Temuan AI:** AI mengusulkan `final announcementQueryProvider = StateProvider<String>((ref) => '');`.
- **Bukti Verifikasi:** `pubspec.yaml` memakai `flutter_riverpod: ^3.5.0`. Di Riverpod v3, `StateProvider` tidak lagi menjadi API utama yang direkomendasikan di package inti (digantikan `NotifierProvider`).
- **Perbaikan Manual:** Menggantinya dengan `AnnouncementQueryNotifier extends Notifier<String>` dan `NotifierProvider<AnnouncementQueryNotifier, String>(AnnouncementQueryNotifier.new)`.

### B. Bug Logika Case-Sensitive & Pencampuran Layer
- **Temuan AI:** Draf awal melakukan `items.where((e) => e.title.contains(query))` langsung di dalam `HomePage.build()`.
- **Bukti Reproduksi / Test:**
  1. Jika pengguna mengetik `"beasiswa"` sedangkan judul adalah `"Pengumuman Beasiswa Prestasi"`, hasil kosong (case-sensitive bug).
  2. Logika filter berada di widget, bukan di `domain/usecases/`.
- **Perbaikan Manual:** Memindahkan logika ke fungsi murni `SearchAnnouncements.filter(items, query)` (dengan `.trim().toLowerCase()`) di `lib/features/announcements/domain/usecases/search_announcements.dart`, lalu membuktikannya dengan `test/search_announcements_test.dart`.

---

## 3. Tabel AI Code Review: Terima vs Tolak

| No | Saran AI Reviewer | Level | Keputusan | Alasan Teknis & Bukti |
|---|---|---|---|---|
| **1** | Tambahkan empty state khusus saat query pencarian tidak cocok, bukan menampilkan pesan `"Belum ada pengumuman kampus saat ini."` | **Blocker** | **Diterima** | Jika pengguna mengetik `"zzz"`, pesan `"Belum ada pengumuman"` menyesatkan karena datanya ada, hanya tidak cocok. Dibuktikan dengan widget test di `test/widget_test.dart`. |
| **2** | Pindahkan `SearchAnnouncements.filter` ke `domain/usecases/search_announcements.dart` agar bisa diuji tanpa Riverpod/widget. | **Saran** | **Diterima & Di-refactor** | Sesuai *dependency rule* Clean Architecture; diuji murni di `test/search_announcements_test.dart`. |
| **3** | Tambahkan package `rxdart` + `debounceTime(300ms)` untuk setiap ketikan search di `HomePage`. | **Saran** | **Ditolak** | *Over-engineering* untuk 3–20 item lokal di memori; menambah dependensi baru (`rxdart`) tidak sepadan. Cukup `Notifier` sinkron di `filteredAnnouncementsProvider`. |

---

## 4. Keputusan Per File

| File | Keputusan | Keterangan |
|---|---|---|
| `lib/features/announcements/domain/usecases/search_announcements.dart` | **Terima + Refactor** | Use case + fungsi statis murni `filter` (murni Dart, 0 import Flutter/Dio/Firebase). |
| `lib/features/announcements/presentation/providers/announcements_providers.dart` | **Terima + Perbaiki API** | Memakai `NotifierProvider` (Riverpod 3) menggantikan `StateProvider`. |
| `lib/features/announcements/presentation/pages/home_page.dart` | **Terima + Tambah Empty State** | Menambahkan `TextField` + tombol clear + pesan empty state kontekstual. |
| `test/search_announcements_test.dart` & `test/widget_test.dart` | **Terima** | 4 unit test search + 1 widget test integrasi filter & empty state. |
