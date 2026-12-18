# AI Feature Integration Log — Week 10 (Campus AI Assistant)

Dokumen ini mencatat perancangan **System Prompt**, **User Prompt**, **Konteks**, **Output Awal AI**, serta verifikasi keamanan/fallback untuk fitur **Asisten AI Kampus** (`ai_assistant`).

---

## 1. Prompt Design (System Prompt & User Prompt)

### System Prompt (di `AiRepositoryImpl`)
```text
Kamu adalah asisten kampus yang ramah untuk mahasiswa.
Jawab dalam Bahasa Indonesia secara ringkas (maksimal 3 kalimat).
Jangan pernah meminta atau menampilkan data pribadi sensitif.
```

### Contoh User Prompt + Konteks Anonim
```text
Konteks pengumuman kampus:
- [Perkuliahan] Jadwal Kuliah Berubah: Kelas Pemrograman Mobile pindah ke Ruang A2 jam 13.00.
- [Kemahasiswaan] Pengumuman Beasiswa Prestasi: Pendaftaran beasiswa prestasi akademik dibuka hingga akhir bulan.
- [Akademik] Jadwal Ujian Tengah Semester: Pelaksanaan UTS semester ganjil dimulai pekan depan. Cek ruang ujian di SIAKAD.

Pertanyaan: Jadwal UTS?
```

---

## 2. Prompt Pengembangan & Output Awal AI

### Prompt Pengembangan ke AI Coding Assistant
```text
Peran: Senior Flutter developer
Konteks: campus_notify (Clean Architecture: presentation -> domain <- data, Riverpod 3, Dio, FlutterSecureStorage)
Tugas: Tambahkan fitur Chat Asisten Kampus (AiRepository, AiRepositoryImpl ke Gemini API, AskCampusAssistant use case, AiChatPage).
Batas:
- API Key disimpan di FlutterSecureStorage (tidak di-hardcode).
- Sensor data sensitif (NIK 16 digit / nomor telepon) sebelum dikirim ke API.
- Sediakan cache in-memory, batas request per sesi, dan fallback lokal offline jika API key belum ada atau server gagal.
```

### Verifikasi & Perbaikan Manual dari Output Awal AI
1. **Model Gemini & Endpoint:** Draf awal memakai `gemini-pro` (sudah deprecated). Diperbarui ke `gemini-2.5-flash:generateContent` dengan `system_instruction` terpisah.
2. **Privasi & Sanitasi Input:** Menambahkan `AskCampusAssistant.sanitizeSensitiveData()` untuk menyensor pola NIK 16 digit (`[NIK_DISENSOR]`) dan nomor HP (`[TELEPON_DISENSOR]`) sebelum memanggil `AiRepository.ask(...)`, dan membuktikannya dengan unit test di `test/ai_assistant_test.dart`.
3. **Fallback Offline:** Saat API key belum diatur atau terjadi `NetworkFailure`, `AiChatNotifier` otomatis membangun jawaban berbasis data pengumuman lokal (`SearchAnnouncements.filter`) agar UX tetap responsif dan informatif.
