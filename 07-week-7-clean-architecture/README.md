# #07 | Clean Architecture — Campus Notify

Refactoring proyek **Campus Notify** (dari Minggu 6) menjadi arsitektur **Clean Architecture (*feature-first*)** dengan pemisahan layer `presentation`, `domain`, dan `data` serta *dependency injection* menggunakan Riverpod.

---

## Tujuan

1. Memisahkan tanggung jawab (*Separation of Concerns*) dan menerapkan prinsip **SOLID** di Flutter.
2. Memastikan aturan dependensi (**dependency rule**): `presentation` → `domain` ← `data`, sehingga `domain` & `core` 100% murni Dart tanpa dependensi Flutter, Dio, atau Firebase.
3. Memisahkan *Entity* (bisnis murni) dari *Model* (mapping JSON/Map) serta memisahkan kontrak *Repository* (`domain`) dari implementasinya (`data`).
4. Memungkinkan unit test domain (`GetAnnouncements`, `LoginUser`) berjalan cepat menggunakan *fake repository* tanpa jaringan atau database sungguhan.

---

## Audit Layer Project Lama (Praktikum 1)

| File Lama (Week 6) | Layer Sebelumnya | Masalah yang Ditemukan | Perbaikan di Week 7 |
|---|---|---|---|
| `lib/pages/home_page.dart` | Presentation | Daftar pengumuman masih di-hardcode di UI; token & topik langsung memanggil fungsi global `push_service.dart` | Dipindah ke `features/announcements/presentation/pages/home_page.dart`, data diambil dari `announcementsProvider` & `pushRepositoryProvider` |
| `lib/data/auth_repository.dart` | Data (+kontrak tercampur) | Interface dan implementasi masih menyatu dalam satu kelas konkret | Dipecah menjadi `AuthRepository` (`domain`) dan `AuthRepositoryImpl` (`data`) |
| `lib/providers/auth_provider.dart` | Presentation (state) | Belum ada pemisahan use case dan masih mengandalkan instance konkret langsung | Diwiring lewat `auth_providers.dart` memakai abstraksi `AuthRepository` & use case `LoginUser` |
| `lib/messaging/push_service.dart` | Campuran | Fungsi global top-level tercampur langsung dengan Firebase & `flutter_local_notifications` | Dipecah menjadi `PushRepository` (`domain`) dan `PushRepositoryImpl` (`data`) |

---

## Diagram Layer & Arah Dependensi

```text
presentation (pages, Riverpod providers/notifiers, GoRouter)
      │
      ▼  bergantung ke (abstraksi & entity)
   domain (entities, repository interfaces, use cases, core/failures)
      ▲
      │  mengimplementasikan kontrak
    data (models, repository impls, Dio, FlutterSecureStorage, Firebase)
```

---

## Struktur Folder Feature-First

```text
07-week-7-clean-architecture/
├── campus_notify/
│   ├── lib/
│   │   ├── core/
│   │   │   ├── failures.dart
│   │   │   └── format.dart
│   │   ├── features/
│   │   │   ├── announcements/
│   │   │   │   ├── data/
│   │   │   │   │   ├── datasources/ (api_client.dart, api_errors.dart)
│   │   │   │   │   ├── models/announcement_model.dart
│   │   │   │   │   └── repositories/announcement_repository_impl.dart
│   │   │   │   ├── domain/
│   │   │   │   │   ├── entities/announcement.dart
│   │   │   │   │   ├── repositories/announcement_repository.dart
│   │   │   │   │   └── usecases/get_announcements.dart
│   │   │   │   └── presentation/
│   │   │   │       ├── pages/ (home_page.dart, announcement_page.dart)
│   │   │   │       └── providers/announcements_providers.dart
│   │   │   ├── auth/
│   │   │   │   ├── data/ (datasources/token_store.dart, models/auth_session_model.dart, repositories/auth_repository_impl.dart)
│   │   │   │   ├── domain/ (entities/auth_session.dart, repositories/auth_repository.dart, usecases/login_user.dart)
│   │   │   │   └── presentation/ (pages/login_page.dart, providers/auth_providers.dart)
│   │   │   └── notifications/
│   │   │       ├── data/repositories/push_repository_impl.dart
│   │   │       ├── domain/repositories/push_repository.dart
│   │   │       └── presentation/providers/push_providers.dart
│   │   ├── main.dart
│   │   └── routes.dart
│   └── test/
│       ├── get_announcements_test.dart
│       ├── login_user_test.dart
│       └── widget_test.dart
├── docs/
│   └── ai-challenge.md
├── screenshots/
│   ├── after-announcement.png
│   ├── after-home.png
│   ├── before-announcement.png
│   └── before-home.png
└── README.md
```

---

## Cara Menjalankan & Verifikasi

```powershell
cd 07-week-7-clean-architecture\campus_notify
flutter pub get
flutter analyze
flutter test
flutter run
```

### Hasil Pemeriksaan Dependency Rule (3 Grep)

1. **Presentation steril dari data mentah** (`Dio(`, `openDatabase`, `FlutterSecureStorage`, `SharedPreferences.getInstance`, `jsonDecode`):
   - **0 hasil** (`PRES_MATCHES=0`)
2. **Domain & Core steril dari framework** (`package:flutter`, `package:dio`, `package:sqflite`, `package:firebase`):
   - **0 hasil** (`DOM_MATCHES=0`)
3. **Static Analysis & Unit/Widget Test**:
   - `flutter analyze`: bersih (0 error)
   - `flutter test`: seluruh unit test (`GetAnnouncements`, `LoginUser`, `format`) dan widget test (`AnnouncementPage`) lulus.
4. **Screenshot Before / After Refactor (`screenshots/`)**:
   - Beranda: [`before-home.png`](screenshots/before-home.png) → [`after-home.png`](screenshots/after-home.png)
   - Detail Pengumuman: [`before-announcement.png`](screenshots/before-announcement.png) → [`after-announcement.png`](screenshots/after-announcement.png)

---

## Refleksi

1. **Mengapa interface repository harus tinggal di `domain`, bukan di `data`? Apa yang rusak bila dibalik?**
   Karena prinsip *Dependency Inversion* mewajibkan layer bisnis (`domain`) tidak bergantung pada detail implementasi (`data`). Jika interface tinggal di `data`, maka `domain` harus mengimpor layer `data`, sehingga perubahan library HTTP/database di `data` berpotensi merusak `domain` dan membuat domain sulit diuji tanpa implementasi konkret.
2. **Kapan use case benar-benar dibutuhkan, dan kapan repository langsung ke notifier sudah cukup?**
   Use case dibutuhkan saat operasi menggabungkan lebih dari satu repository atau memiliki aturan bisnis khusus (misalnya validasi input di `LoginUser` atau pengurutan di `GetAnnouncements`). Untuk operasi pass-through 1 baris seperti `logout()` atau `subscribeTopic()`, memanggil repository langsung dari provider/notifier sudah cukup.
3. **Apa biaya over-engineering (use case per CRUD satu-baris) bagi tim kecil? Kapan biayanya sepadan?**
   Biayanya adalah bertambahnya jumlah file boilerplate yang harus dibuat dan dipelihara tanpa memberi nilai tambah logika, sehingga memperlambat pengembangan di tim kecil. Biayanya baru sepadan pada proyek besar/jangka panjang dengan banyak tim atau aturan bisnis kompleks yang sering berubah.
4. **Bagian mana dari usulan AI yang Anda tolak atau sederhanakan, dan mengapa?**
   Saya menolak pembuatan use case terpisah untuk setiap operasi 1-baris (seperti `Logout`, `SubscribeTopic`, `UnsubscribeTopic`) dan menolak penambahan package `get_it`, karena Riverpod `Provider` sudah mencukupi kebutuhan DI. Detail lengkapnya ada di [`docs/ai-challenge.md`](docs/ai-challenge.md).
