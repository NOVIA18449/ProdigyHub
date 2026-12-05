# Prodigy Hub

Aplikasi manajemen akademi musik dengan Flutter sebagai frontend dan Laravel REST API sebagai backend. Project menyediakan tiga role utama: Instructor, Student, dan Parent.

## Struktur project

```text
ProdigyHub/
├── lib/                 # Flutter application
├── android/             # Android runner
├── web/                 # Web runner
└── backend/             # Laravel REST API
```

## Prasyarat

- Flutter SDK yang kompatibel dengan batas SDK pada `pubspec.yaml`
- PHP 8.2 atau lebih baru
- Composer
- MySQL

## Menjalankan backend

1. Masuk ke folder backend:

   ```bash
   cd backend
   ```

2. Install dependency:

   ```bash
   composer install
   ```

3. Buat file environment lokal:

   ```bash
   cp .env.example .env
   ```

   Pada Windows PowerShell, gunakan `Copy-Item .env.example .env`.

4. Atur koneksi database pada `backend/.env` sesuai konfigurasi MySQL lokal.
5. Buat application key:

   ```bash
   php artisan key:generate
   ```

6. Jalankan migrasi hanya jika database yang dituju memang siap diinisialisasi:

   ```bash
   php artisan migrate
   ```

7. Jalankan API:

   ```bash
   php artisan serve
   ```

Secara default server Laravel tersedia di `http://127.0.0.1:8000`.

## Menjalankan Flutter

Dari root project:

```bash
flutter pub get
flutter analyze
flutter run
```

Sesuaikan `baseUrl` API di `lib/core/api_service.dart` dengan target perangkat:

- Android Emulator: `http://10.0.2.2:8000/api`
- Windows/Desktop atau web pada komputer yang sama: `http://127.0.0.1:8000/api`
- Perangkat fisik: gunakan alamat IP LAN komputer yang menjalankan Laravel.

Pastikan perangkat dan komputer berada pada jaringan yang sama jika memakai perangkat fisik.

## Fitur utama

- Autentikasi dan navigasi berdasarkan role.
- Dashboard dan halaman kerja Instructor, Student, dan Parent.
- Jadwal kursus, materi, presensi, dan evaluasi.
- Ruang konsultasi Student–Instructor.
- Invoice dan simulasi pembayaran.

## Keamanan repository

- Jangan commit `backend/.env`, token, password, file database lokal, `vendor/`, atau hasil build.
- Gunakan `backend/.env.example` sebagai template tanpa kredensial.
- Jangan gunakan data pribadi atau kredensial demo pada repository publik.

## Catatan status

Repository ini merupakan snapshot kode project yang disiapkan untuk version control. Jalankan `flutter analyze`, test Flutter, dan test Laravel pada mesin pengembangan sebelum menyatakan build atau seluruh alur integrasi lulus.
