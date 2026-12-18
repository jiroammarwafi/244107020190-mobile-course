# AI Code Review vs Keputusan Final — Week 08

Dokumen ini mencatat hasil **AI Challenge** pada Jobsheet #08: menggunakan AI sebagai *reviewer* awal pada Pull Request `fix/code-hygiene-and-ci`, lalu memverifikasi setiap temuan secara manual.

---

## 1. Prompt AI Reviewer yang Digunakan

```text
Review PR Flutter ini sebagai senior Flutter dev.
Konteks: feature-first Clean Architecture (presentation -> domain <- data),
Riverpod, GoRouter, SQLite + Dio.
Fokus: kebenaran, arsitektur, dan test. Abaikan style.
Berikan 5 temuan teratas + level (blocker/saran)
+ alasan + usulan potongan kode perbaikan.
```

---

## 2. Tabel 5 Temuan AI vs Verifikasi & Keputusan Final

| No | Level | Temuan & Usulan AI | Hasil Verifikasi Manual | Keputusan Final | Alasan Teknis |
|---|---|---|---|---|---|
| **1** | **Blocker** | `HomePage` langsung merender `Column` saat `data: (items)` tanpa menangani `items.isEmpty`, sehingga pengguna melihat area kosong tanpa informasi jika API mengembalikan list kosong. | **Terbukti Benar** (terlihat di `home_page.dart` sebelum PR; bisa direproduksi dengan `_FakeAnnouncementRepo(items: [])`). | **Diterima & Diperbaiki** | Menambahkan kondisi `items.isEmpty` dengan teks informatif serta widget test khusus di `test/widget_test.dart`. |
| **2** | **Saran** | Konstruktor `AnnouncementRepositoryImpl` dan `AuthRepositoryImpl` memicu info `prefer_initializing_formals` di `flutter analyze`, berisiko mengganggu strict CI lint. | **Terbukti Benar** (dibuktikan langsung oleh output `flutter analyze` sebelum perbaikan). | **Diterima & Diperbaiki** | Diubah menjadi `{required this._dio}` dan `{required this._tokenStore}` agar output `flutter analyze` bersih dari lint tersebut. |
| **3** | **Saran** | `AnnouncementRepositoryImpl` masih memakai `_mockPayload` statis; AI mengusulkan agar `fetchAnnouncements()` segera memanggil `_dio.get('/announcements')` tanpa fallback. | **Ditolak** | **Ditolak** | Backend kampus (`https://example-campus-api.test`) belum aktif. Jika langsung diganti ke `_dio.get(...)` tanpa backend nyata, aplikasi akan selalu gagal dengan `NetworkFailure` saat demo emulator. |
| **4** | **Saran** | AI menyarankan memindahkan `registerBackgroundPushHandler()` ke dalam `PushRepository` agar `main.dart` tidak mengimpor `push_repository_impl.dart`. | **Ditolak** | **Ditolak** | `FirebaseMessaging.onBackgroundMessage(...)` **wajib** menerima fungsi top-level beranotasi `@pragma('vm:entry-point')` (bukan method kelas/instance), dan `main.dart` memang bertindak sebagai *composition root* aplikasi. |
| **5** | **Saran** | Tambahkan pengecekan `dart format` dan `flutter test` ke GitHub Actions workflow agar tidak hanya mengandalkan pengecekan manual di lokal. | **Terbukti Benar** | **Diterima & Diperbaiki** | Menambahkan `.github/workflows/ci.yml` yang menjalankan `dart format --output=none --set-exit-if-changed lib test`, `flutter analyze`, dan `flutter test`. |
