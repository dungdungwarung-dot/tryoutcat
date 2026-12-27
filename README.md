# Tryout CAT SKD CPNS

Aplikasi latihan SKD CPNS bergaya ujian CAT, dengan login peserta yang dikelola admin (database Supabase).
**Bukan aplikasi resmi BKN atau KemenPANRB.**

## Fitur
- Kuis kilat TWK, TIU, TKP: 5 soal, 30 detik per soal, bisa dijeda
- 20 rangkuman materi TWK, TIU, dan TKP di halaman depan
- 4 paket simulasi (110 soal, 100 menit) dan latihan per subtes
- Nilai, ambang batas, pembahasan, dan riwayat nilai
- Login peserta dibuat admin di `admin.html`; soal tersimpan di database

## Penilaian
| Subtes | Soal | Maksimal | Ambang umum | Bobot |
|---|---|---|---|---|
| TWK | 30 | 150 | 65 | benar 5, salah/kosong 0 |
| TIU | 35 | 175 | 80 | benar 5, salah/kosong 0 |
| TKP | 45 | 225 | 166 | 1–5, kosong 0 |

Paket D mengulang satu soal TKP dari Paket A.

## Pemasangan database (sekali saja)
1. Buat akun dan proyek baru di supabase.com.
2. Buka **SQL Editor**, tempel isi `database.sql`, **ganti `GantiSandiIni123`**, lalu **Run**.
3. Buka **Project Settings → API**, salin Project URL dan kunci anon/publishable ke `config.js`.
4. Buka `admin.html`, login sebagai `admin`, unggah `soal.json`, lalu tambahkan peserta.

**Jangan unggah `soal.json` ke GitHub.** Simpan di komputer Anda.

## Publikasi dengan GitHub Pages
1. Buat repositori baru di GitHub.
2. Pilih **Add file → Upload files**, unggah isi folder ini kecuali `soal.json`, lalu **Commit changes**.
3. Buka **Settings → Pages**. Pada **Source** pilih **Deploy from a branch**, lalu branch `main` dan folder `/ (root)`.
4. Tunggu beberapa menit. Alamatnya `https://USERNAME.github.io/NAMA-REPO/`.

## Kredit dan hak cipta
Soal, pembahasan, dan rangkuman materi: **Yudi Pilato**. Hak atas materi tersebut tetap pada pemiliknya.
