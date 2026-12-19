# Laporan Optimasi Performa — Week 11 (Campus Notify)

Dokumen ini merangkum **baseline**, **optimasi yang diterapkan**, **alasan teknis**, serta **hasil verifikasi** pada proyek `campus_notify`.

---

## 1. Perbandingan Before vs After

| Aspek | Sebelum Optimasi (Week 10) | Sesudah Optimasi (Week 11) |
|---|---|---|
| **Rendering Daftar Pengumuman (`HomePage`)** | `ListView` + `Column` (`for` loop eager) | `CustomScrollView` + `SliverList.separated` (*lazy rendering*) + `RefreshIndicator` |
| **Isolasi Rebuild (`HomePage` & `AiChatPage`)** | Satu `build()` besar memicu rebuild menyeluruh saat mengetik search atau toggling | Widget dipecah (`_StatusHeaderCard`, `_TopicSubscriptionTile`, `_AnnouncementSearchBar`, `_QuickPromptBar`, `_ChatBubble`) dengan `const` constructor + `ref.watch(...select(...))` + `RepaintBoundary` |
| **Caching Repository (`AnnouncementRepositoryImpl`)** | Selalu fetch ulang setiap dipanggil (`cacheHitCount = 0`) | TTL Cache (`5 menit`) + `forceRefresh` + fallback *stale-while-revalidate* saat `DioException` |
| **Konfigurasi Jaringan (`api_client.dart`)** | Tanpa timeout & header kompresi | `connectTimeout: 10s`, `receiveTimeout: 15s`, dan header `Accept-Encoding: gzip` |

---

## 2. Optimasi yang Diterapkan

1. **Const Constructor, Ekstraksi Widget & `RepaintBoundary`:**
   - Memecah `HomePage` menjadi `_StatusHeaderCard` (dibungkus `RepaintBoundary`), `_TopicSubscriptionTile`, `_AiAssistantEntryButton`, `_AnnouncementSearchBar`, `_AnnouncementsSliverBody`, dan `_AnnouncementTile`.
   - Memecah `AiChatPage` menjadi `_QuickPromptBar`, `_ChatMessageList` (dibungkus `RepaintBoundary`), dan `_ChatBubble`.
2. **Riverpod `.select(...)`:**
   - `_AnnouncementSearchBar` hanya me-watch `announcementQueryProvider.select((q) => q.isNotEmpty)`.
   - `AiChatPage` memisahkan watch untuk `hasApiKey`, `notice`, `isLoading`, dan `messages` sehingga perubahan `isLoading` tidak me-rebuild seluruh bubble chat.
3. **Lazy Loading dengan `CustomScrollView` + `SliverList.separated`:**
   - Item pengumuman hanya di-build saat mendekati viewport.
4. **Repository TTL Cache + Stale-While-Revalidate:**
   - Diimplementasikan di `AnnouncementRepositoryImpl` (`cacheTtl = Duration(minutes: 5)`) dengan parameter `forceRefresh` untuk *pull-to-refresh*.

---

## 3. Hasil Verifikasi

- **`flutter test` (`test/performance_optimization_test.dart`):**
  - Panggilan kedua `fetchAnnouncements()` dalam rentang 2 menit menghasilkan **`cacheHitCount == 1`** dan **`fetchFromSourceCount == 1`** (tidak melakukan fetch ulang).
  - Panggilan setelah TTL kedaluwarsa (6 menit) atau `forceRefresh: true` memicu fetch baru (`fetchFromSourceCount` bertambah).
- **`dart format --output=none --set-exit-if-changed lib test`:** Lolos (`0 changed`).
- **`flutter analyze`:** **`No issues found!`**.
- **Catatan DevTools Profiling:** Untuk melihat Flame Chart FPS & Memory snapshot secara visual, jalankan `flutter run --profile` pada perangkat/emulator lalu buka **Flutter DevTools → Performance / Memory**.
