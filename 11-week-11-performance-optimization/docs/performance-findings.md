# Temuan Masalah Performa (Baseline Audit) — Week 11

Dokumen ini mencatat hasil audit performa pada `campus_notify` (kondisi akhir Minggu 10) sebelum diterapkan optimasi.

---

## Temuan Masalah

1. **Widget Rebuild Berlebih pada `HomePage` & `AiChatPage`:**
   - Pada `HomePage`, `ref.watch(filteredAnnouncementsProvider)`, `ref.watch(announcementQueryProvider)`, dan `ref.watch(fcmTokenPreviewProvider)` berada di satu `build()` root. Setiap perubahan query pencarian atau state topik menyebabkan seluruh `Card` status token dan tombol ikut di-rebuild.
   - Pada `AiChatPage`, `ref.watch(aiChatProvider)` menyebabkan `AppBar`, `ActionChip`, dan seluruh `ListView.builder` ikut di-rebuild saat status `isLoading` atau `notice` berubah.
2. **List Eager (`Column` di dalam `ListView`) pada `HomePage`:**
   - Daftar pengumuman dirender menggunakan `Column(children: [for (...) ListTile(...)])` di dalam `ListView`. Jika jumlah pengumuman bertambah besar, seluruh item langsung di-build sekaligus (*eager*), bukan secara *lazy*.
3. **Request Berulang Tanpa Cache di `AnnouncementRepositoryImpl` & Payload Kompresi:**
   - `fetchAnnouncements()` selalu mengeksekusi simulasi I/O setiap kali dipanggil (`ref.invalidate`), tanpa cache TTL maupun mekanisme *stale-while-revalidate*.
   - `Dio` di `api_client.dart` belum menetapkan timeout eksplisit dan header `Accept-Encoding: gzip`.
