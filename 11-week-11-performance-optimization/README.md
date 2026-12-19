# #11 | Optimasi Performa — Campus Notify

Optimasi performa pada proyek **Campus Notify** (`07-week-7-clean-architecture/campus_notify`) meliputi isolasi widget rebuild (*const constructor*, ekstraksi widget, `RepaintBoundary`, `Riverpod select`), *lazy loading* (`CustomScrollView` + `SliverList.separated`), *pull-to-refresh*, kompresi `gzip` di Dio, serta **TTL cache (*stale-while-revalidate*)** di repository.

---

## Optimasi yang Diterapkan

1. **Lazy List & Pull-to-Refresh (`HomePage`):** Mengganti `ListView` + `Column` eager menjadi `CustomScrollView` + `SliverList.separated` yang terhubung dengan `RefreshIndicator` (`forceRefresh: true`).
2. **Isolasi Rebuild (`HomePage` & `AiChatPage`):** Memecah widget statis menjadi widget `const`, membungkus area berulang dengan `RepaintBoundary`, dan memakai `ref.watch(...select(...))` agar perubahan query/loading tidak memicu rebuild menyeluruh.
3. **Repository TTL Cache & Kompresi Gzip (`AnnouncementRepositoryImpl` & `api_client.dart`):** Menyimpan cache pengumuman selama 5 menit (`cacheTtl`), mengembalikan data stale sebagai fallback saat `DioException`, serta menambahkan header `Accept-Encoding: gzip` dan timeout.

---

## Cara Menjalankan & Verifikasi

```powershell
cd 07-week-7-clean-architecture\campus_notify
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter run --profile
```

### Hasil Pemeriksaan Mesin

- `dart format --output=none --set-exit-if-changed lib test`: **Lolos (0 perubahan dibutuhkan)**
- `flutter analyze`: **`No issues found!` (0 error, 0 warning, 0 info)**
- `flutter test`: **20 test lulus semua (`All tests passed!`)**, termasuk [`test/performance_optimization_test.dart`](../07-week-7-clean-architecture/campus_notify/test/performance_optimization_test.dart).

---

## Dokumentasi & Screenshot

- [`docs/performance-findings.md`](docs/performance-findings.md) — Temuan audit performa sebelum optimasi.
- [`docs/performance-report.md`](docs/performance-report.md) — Perbandingan before/after, teknik yang diterapkan, dan hasil verifikasi.
- [`screenshots/after-optimize-home.png`](screenshots/after-optimize-home.png) — Tampilan `HomePage` setelah optimasi (`CustomScrollView` + `SliverList.separated`).

---

## Refleksi

1. **Optimasi mana yang memberikan dampak terbesar dan mengapa?**
   Kombinasi **Repository TTL Cache** dan **isolasi rebuild dengan widget terpisah + `select()`**, karena cache menghilangkan I/O/delay berulang saat data masih segar, sedangkan pemecahan widget mencegah subtree berat ikut di-rebuild setiap kali pengguna mengetik di search bar.
2. **Bagaimana Anda memverifikasi bahwa optimasi benar-benar bekerja (bukan placebo)?**
   Dengan pengujian objektif: `test/performance_optimization_test.dart` membuktikan `cacheHitCount == 1` dan `fetchFromSourceCount == 1` saat dipanggil ulang dalam TTL, serta pemeriksaan `SliverList.separated` + `flutter analyze` dan `flutter test` yang semuanya hijau.
3. **Trade-off apa yang Anda hadapi (misalnya kompleksitas kode vs performa)?**
   Memecah `HomePage` dan `AiChatPage` menjadi banyak widget kecil (`_StatusHeaderCard`, `_AnnouncementSearchBar`, `_ChatBubble`, dll.) membuat jumlah kelas bertambah, namun tiap kelas menjadi jauh lebih mudah dibaca dan dirawat.
4. **Kapan sebaiknya optimasi premature dihindari?**
   Saat aplikasi masih berupa prototipe awal atau hanya menampilkan beberapa item statis di mana bottleneck nyata belum terukur oleh profiling atau test.
