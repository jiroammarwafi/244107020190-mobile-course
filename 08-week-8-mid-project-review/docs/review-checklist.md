# Mid-Project Review Checklist & Git Hygiene — Week 08

Dokumen ini berisi hasil audit riwayat Git (Praktikum 1), simulasi perbaikan pesan commit, checklist kesiapan tengah semester (Praktikum 3), serta template Pull Request dan Peer Review (Praktikum 2).

---

## 1. Audit Riwayat Git (`git log` & `git branch -a`)

Hasil pemeriksaan sebelum penerapan Git Flow:
- **Temuan 1:** Seluruh commit sebelumnya (`979faf1`, `4c42cc5`, `8804961`, `5f49e39`, `8fb5a78`) dilakukan langsung ke branch `main`, belum ada branch `develop` maupun `feature/*` / `fix/*`.
- **Temuan 2:** Beberapa pesan commit tidak mengikuti format *Conventional Commits* (`tipe(scope): deskripsi`) dan kurang menjelaskan konteks perubahan.
- **Tindak Lanjut:** Membuat branch `develop` dari `main`, lalu membuat branch kerja `fix/code-hygiene-and-ci` untuk perubahan terukur (< 300 baris) sebelum membuka PR ke `develop`.

### Tabel Rewrite 3 Pesan Commit Lama → Conventional Commits

| Commit Lama | Pesan Lama | Pesan Baru (Conventional Commits) | Alasan Perbaikan |
|---|---|---|---|
| `8fb5a78` | `kredensial` | `chore(firebase): add android google-services config template` | Menjelaskan tipe (`chore`), scope (`firebase`), dan objek konfigurasi yang ditambahkan tanpa sekadar satu kata |
| `4c42cc5` | `finish js 6` | `feat(fcm): implement 3-state deep link and auth push tests` | Menjelaskan fitur nyata yang selesai (deep link FCM di 3 state + unit test auth/push) |
| `979faf1` | `finish js 7` | `refactor(arch): migrate campus_notify to feature-first clean architecture` | Menjelaskan bahwa commit tersebut adalah refactor arsitektur (`refactor(arch)`) beserta target proyeknya |

---

## 2. Checklist Kesiapan Tengah Semester (Mid Review)

| Kriteria Kesiapan | Status | Bukti |
|---|---|---|
| Struktur feature-first Clean Architecture (`presentation -> domain <- data`) | Terpenuhi | `07-week-7-clean-architecture/campus_notify/lib/features/{auth,announcements,notifications}` |
| Hasil 3 grep sterilitas layer (presentation & domain) | Terpenuhi | `PRES_MATCHES=0` dan `DOM_MATCHES=0` |
| Static analysis (`flutter analyze`) bersih | Terpenuhi | 0 error, `prefer_initializing_formals` sudah diperbaiki |
| Formatter (`dart format --output=none --set-exit-if-changed lib test`) | Terpenuhi | Exit code `0` |
| Unit & Widget test hijau (`flutter test`) | Terpenuhi | Seluruh test (`GetAnnouncements`, `LoginUser`, `AnnouncementPage`, `HomePage`) lulus |
| GitHub Actions CI (`.github/workflows/ci.yml`) aktif | Terpenuhi | Menjalankan `dart format`, `flutter analyze`, dan `flutter test` pada setiap PR |
| README, dokumentasi `docs/`, dan screenshot lengkap | Terpenuhi | Tersedia di Week 6, Week 7, dan Week 8 |

---

## 3. Template Pull Request (`fix/code-hygiene-and-ci` → `develop`)

```markdown
Judul: fix(quality): perbaiki lint analyzer, empty-state HomePage, dan tambah CI

Masalah:
- `flutter analyze` masih memunculkan 2 info `prefer_initializing_formals` pada repository impl.
- `HomePage` belum menampilkan pesan empty-state saat daftar pengumuman kosong.
- Belum ada GitHub Actions CI untuk menolak PR yang gagal format/analyze/test.

Solusi:
- Mengubah konstruktor `AnnouncementRepositoryImpl` dan `AuthRepositoryImpl` ke initializing formal (`this._dio`, `this._tokenStore`).
- Menambahkan empty-state UI di `HomePage` beserta widget test di `test/widget_test.dart`.
- Menambahkan `.github/workflows/ci.yml` (format + analyze + test).

Cara uji:
1. `cd 07-week-7-clean-architecture/campus_notify`
2. `dart format --output=none --set-exit-if-changed lib test`
3. `flutter analyze`
4. `flutter test`

Closes #1
```

---

## 4. Checklist Peer Review (Untuk Pasangan Reviewer)

- [ ] **Kebenaran (min. 2 temuan):** Cek null safety, state loading/error/empty, dan edge case.
- [ ] **Arsitektur (min. 1 temuan):** Pastikan tidak ada import lintas layer (`domain` bebas Flutter/Dio/Firebase; `presentation` tidak instansiasi repository langsung).
- [ ] **Test (min. 1 temuan):** Pastikan skenario sukses, gagal (`Failure`), dan empty state teruji.
- [ ] **Keterbacaan (min. 1 saran):** Gunakan pola komentar **observasi → dampak → usulan konkret**.
- [ ] **Keputusan Akhir:** `Approve` / `Request changes`.
