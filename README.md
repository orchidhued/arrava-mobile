# arrava_mobile

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Presensi, Absensi Mentor, dan Kelas

Fitur tersedia melalui tab **Presensi** untuk admin. Guru masuk ke halaman presensi
yang hanya menyediakan riwayat sesi siswa dan check-in absensi mentor; menu kelola
kelas dan administrasi sesi tidak ditampilkan untuk guru.

- Riwayat presensi siswa memakai `GET /sesi-riwayat` dengan rentang minggu/bulan dan
  filter hari.
- Admin dapat membuat, melihat, menutup, dan melihat rekap sesi mentor melalui
  `/attendance/sessions`.
- Guru dapat check-in dengan QR atau token dan melihat riwayat pribadinya melalui
  `/attendance/check-in` dan `/attendance/my-records`.
- Admin mengelola kelas melalui `/kelas`. Kelas wajib memiliki jenjang, tingkat
  kelas, dan setidaknya satu guru. Peserta mengikuti tingkat kelas yang dipilih.
- Tanggal dan waktu kelas dikirim dalam format `YYYY-MM-DD` dan `HH:mm` sebagai
  waktu WIB, tanpa konversi berdasarkan zona waktu perangkat.

API menggunakan base URL dan autentikasi dari `ApiConstants` dan `ApiClient`.
Scanner meminta izin kamera pada platform terkait; input token manual tetap tersedia
jika kamera tidak bisa digunakan.
