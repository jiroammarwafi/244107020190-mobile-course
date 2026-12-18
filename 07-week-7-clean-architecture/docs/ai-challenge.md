# AI Challenge & Architectural Trade-Offs — Week 07 (Clean Architecture)

Dokumen ini mencatat hasil AI Challenge pada **Jobsheet #07: Clean Architecture** untuk refactoring `campus_notify` (dari struktur Week 6 menjadi *feature-first Clean Architecture*).

---

## 1. Prompt yang Digunakan

```text
Project Flutter saya: campus_notify (auth + FCM + daftar pengumuman).
Kondisi kini: folder lib/{data, providers, pages, messaging},
repository tercampur dengan implementasi, widget memanggil Dio langsung.
Tugas:
1. Usulkan struktur feature-first Clean Architecture
   (presentation/domain/data) untuk fitur auth + announcements.
2. Untuk tiap file lama, sebutkan tujuan barunya (pindah/pecah/hapus).
3. Tandai bagian yang over-engineering bila diterapkan ke CRUD sederhana,
   dan kapan use case benar-benar dibutuhkan vs repository langsung.
4. Tunjukkan wiring DI dengan Riverpod (tanpa package DI tambahan).
Jelaskan trade-off setiap keputusan.
```

---

## 2. Tabel Usulan AI vs Keputusan Final

| Aspek / Komponen | Usulan Awal AI | Keputusan Final | Alasan Teknis / Trade-off |
|---|---|---|---|
| **Fitur `auth` & `announcements`** | Membuat struktur lengkap `domain` (entity, repo interface, use case) + `data` + `presentation` untuk semua operasi | Diterapkan penuh untuk `auth` (`LoginUser`) dan `announcements` (`GetAnnouncements`) | `LoginUser` punya aturan validasi email/password; `GetAnnouncements` punya aturan sorting terbaru. Operasi tunggal seperti `logout()` dan `fetchAnnouncementById(id)` langsung memanggil `Repository` dari `Provider/Notifier` tanpa membuat use case 1-baris (*menghindari over-engineering*). |
| **Fitur `notifications` (FCM)** | Membuat entity & use case terpisah untuk `SubscribeTopic`, `UnsubscribeTopic`, `GetToken` | Menggunakan `PushRepository` (interface di `domain`) + `PushRepositoryImpl` (di `data`) langsung ke `push_providers.dart` | Operasi topik FCM adalah pass-through 1 baris ke SDK Firebase tanpa logika bisnis kompleks. Membuat 3 class use case hanya menambah boilerplate. |
| **Error Handling** | Melempar custom `Exception` dari data layer dan menangkap `try/catch` di widget | Memakai `sealed class Failure` di `lib/core/failures.dart` dan Dart *Record* `({T data, Failure? failure})` | Kegagalan menjadi eksplisit di signature kontrak domain; UI cukup menampilkan `failure.message` tanpa `try/catch` atau `DioException`. |
| **Dependency Injection** | Menambahkan package `get_it` + `injectable` | Menggunakan **Riverpod `Provider`** murni tanpa package tambahan | Aplikasi sudah memakai `flutter_riverpod`; memakai `Provider` menjaga DI tetap sederhana, reaktif, dan mudah di-`override` saat unit/widget test. |
| **Fungsi Utilitas (`formatDate`, `routeFromMessage`)** | Diletakkan di dalam `HomePage` / `routes.dart` | Diekstrak ke `lib/core/format.dart` sebagai fungsi Dart murni | Bisa di-unit test tanpa `WidgetTester` dan tanpa dependensi Firebase/Flutter. |

---

## 3. Pemetaan File Lama ke Struktur Baru

| File Lama (Week 6) | Tujuan Baru (Week 7) | Tindakan |
|---|---|---|
| `lib/data/token_store.dart` | `lib/features/auth/data/datasources/token_store.dart` | Dipindah ke datasource fitur `auth` |
| `lib/data/auth_repository.dart` | `lib/features/auth/domain/repositories/auth_repository.dart` + `.../data/repositories/auth_repository_impl.dart` | Dipecah menjadi kontrak (`domain`) dan implementasi (`data`) |
| `lib/data/api_client.dart` & `api_errors.dart` | `lib/features/announcements/data/datasources/` | Dipindah ke datasource fitur `announcements` |
| `lib/providers/auth_provider.dart` | `lib/features/auth/presentation/providers/auth_providers.dart` | Dipindah + wiring DI `LoginUser` |
| `lib/pages/login_page.dart` | `lib/features/auth/presentation/pages/login_page.dart` | Dipindah ke presentation fitur `auth` |
| `lib/pages/home_page.dart` & `announcement_page.dart` | `lib/features/announcements/presentation/pages/` | Dipindah + dibersihkan agar hanya membaca provider & `core/format.dart` |
| `lib/messaging/push_service.dart` | `lib/features/notifications/domain/repositories/push_repository.dart` + `.../data/repositories/push_repository_impl.dart` | Dipecah menjadi interface (`domain`) dan implementasi Firebase (`data`) |

---

## 4. Hasil Verifikasi Dependency Rule (3 Grep)

1. **Presentation steril dari data mentah** (`Dio(`, `openDatabase`, `FlutterSecureStorage`, `SharedPreferences.getInstance`, `jsonDecode`):
   - Hasil: **0 kecocokan** (`PRES_MATCHES=0`).
2. **Domain & Core steril dari framework** (`package:flutter`, `package:dio`, `package:sqflite`, `package:firebase`):
   - Hasil: **0 kecocokan** (`DOM_MATCHES=0`).
3. **Static analysis & Test**:
   - `flutter analyze` bersih (0 error) dan seluruh test lulus.
