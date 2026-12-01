# Dokumen Pengujian Sistem — DompetKu (Flutter)

Dokumen ini mencatat strategi pengujian, cakupan pengujian otomatis (`flutter test`), serta skenario pengujian **Black-Box Testing** untuk memastikan seluruh fitur **DompetKu (Flutter + Provider)** berjalan sesuai kebutuhan sistem.

---

## 1. Metode Pengujian yang Diterapkan

| Lapisan Pengujian | Tujuan | Berkas Pengujian |
|---|---|---|
| **Unit Testing (Logika & Utilitas Dart)** | Memverifikasi pemformatan Rupiah, parser input, perhitungan tanggal/periode, dan rumus alokasi ekonomi 50/30/20 serta 60/20/20. | `test/currency_date_utils_test.dart`, `test/financial_allocation_engine_test.dart` |
| **Database & Repository Integration Testing** | Memverifikasi skema 7 tabel SQLite (`sqflite`), seeding kategori, perhitungan agregat bulanan, rollover anggaran, dan wipe data menggunakan `sqflite_common_ffi` in-memory. | `test/repository_sqlite_test.dart` |
| **State Management (`Provider`) Testing** | Memverifikasi reaktivitas `ChangeNotifier` pada `TransactionProvider`, `BudgetProvider`, `ReportsProvider`, dan `ProfileProvider`. | `test/providers_test.dart` |
| **Widget & UI Testing** | Memverifikasi interaksi pengguna langsung di UI Flutter (`OnboardingScreen`, `HomeScreen`, `TransactionScreen`, `AddEditTransactionScreen`, `BudgetScreen`, `ReportsScreen`, `ProfileScreen`, `TransactionItemCard`). | `test/widget_test.dart` |
| **Black-Box Functional Testing** | Pengujian fungsional end-to-end berdasarkan input & output antarmuka tanpa melihat detail implementasi internal. | Tabel Skenario Bagian 2 di bawah |

---

## 2. Tabel Skenario Pengujian Black-Box

| ID | Modul / Fitur | Skenario Uji | Data Uji / Input | Hasil yang Diharapkan | Status |
|---|---|---|---|---|---|
| **TC-01** | **Splash Screen** | Aplikasi dibuka pertama kali (belum onboarding) | Data user kosong | Sistem menampilkan Splash Screen lalu otomatis berpindah ke halaman Onboarding. | Terverifikasi |
| **TC-02** | **Onboarding** | Submit form dengan pendapatan `Rp 0` atau kosong | Nama: `"Fatih"`, Pendapatan: `0` | Sistem menolak proses simpan dan menampilkan pesan error `"Masukkan nominal pendapatan lebih dari Rp 0"`. | Terverifikasi |
| **TC-03** | **Onboarding** | Pilih mode Pribadi vs Keluarga | Switch `"Pribadi"` → `"Keluarga"` | Ringkasan rumus berubah dari `"Pribadi 50/30/20"` ke `"Keluarga 60/20/20"` dan seluruh kategori kebutuhan terpilih otomatis. | Terverifikasi |
| **TC-04** | **Onboarding** | Simpan setup awal dengan pendapatan valid | Nama: `"Fatih"`, Pendapatan: `10.000.000`, Otomatis | User tersimpan, alokasi anggaran tercipta senilai `Rp 10.000.000`, transaksi awal pemasukan dibuat, dan diarahkan ke Beranda. | Terverifikasi |
| **TC-05** | **Beranda (Dashboard)** | Sembunyikan / tampilkan saldo | Tekan ikon mata pada kartu hero | Nominal saldo, pemasukan, pengeluaran, batas harian, dan sisa anggaran tersamarkan menjadi `Rp •••••••` dan kembali normal saat ditekan lagi. | Terverifikasi |
| **TC-06** | **Tambah Transaksi** | Simpan transaksi tanpa mengisi nominal | Jenis: Pengeluaran, Nominal: `0` | Validasi mencegah penyimpanan dan menampilkan error `"Nominal transaksi harus lebih besar dari Rp 0"`. | Terverifikasi |
| **TC-07** | **Tambah Transaksi** | Simpan pengeluaran dengan nama transaksi dikosongkan | Nominal: `250.000`, Kategori: `"Makanan & Minuman"`, Anggota: `"Suami"` | Transaksi tersimpan dengan judul otomatis `"Makanan & Minuman"` dan tag `"Suami"`. | Terverifikasi |
| **TC-08** | **Riwayat Transaksi** | Pencarian dan filter berdasarkan jenis / anggota | Cari `"makan"`, Filter `"Pengeluaran"`, Anggota `"Suami"` | Daftar hanya menampilkan transaksi yang cocok serta memperbarui ringkasan Total Masuk & Total Keluar. | Terverifikasi |
| **TC-09** | **Hapus Transaksi** | Menghapus salah satu item transaksi dari daftar | Tekan ikon tempat sampah lalu klik `"Hapus"` | Dialog konfirmasi muncul; setelah dikonfirmasi, transaksi terhapus dan saldo Beranda berkurang/bertambah sesuai tipe transaksi. | Terverifikasi |
| **TC-10** | **Manajemen Anggaran** | Terapkan Alokasi Otomatis (Rumus Ekonomi) | Klik tombol `"Alokasi Otomatis"` | Seluruh kategori aktif menerima pembagian proporsional 50/30/20 atau 60/20/20 dengan total tepat 100% anggaran. | Terverifikasi |
| **TC-11** | **Manajemen Anggaran** | Mengubah mode Batas Harian ke Tetap (*Fixed*) | Nonaktifkan switch Dinamis, isi `Rp 150.000` | Limit harian berhenti mengikuti sisa hari dan menampilkan `Rp 150.000` per hari. | Terverifikasi |
| **TC-12** | **Manajemen Anggaran** | Tambah & hapus kategori kustom | Tambah `"Sedekah"` anggaran `Rp 500.000`, lalu hapus | Kategori muncul di daftar dengan progres bar 0%, dan hilang kembali beserta alokasinya saat dihapus. | Terverifikasi |
| **TC-13** | **Manajemen Anggaran** | Navigasi antar bulan | Tekan panah kiri (`<`) di navigator bulan | Data anggaran berpindah ke bulan sebelumnya, label `"Ketuk untuk bulan ini"` muncul untuk kembali cepat. | Terverifikasi |
| **TC-14** | **Laporan Keuangan** | Ganti periode laporan | Pilih `"Minggu Ini"`, `"Bulan Ini"`, `"Bulan Lalu"`, `"Tahun Ini"` | Total pemasukan, pengeluaran, tabungan bersih, grafik batang tren, dan proporsi kategori diperbarui sesuai rentang waktu. | Terverifikasi |
| **TC-15** | **Laporan Keuangan** | Ekspor data transaksi ke CSV | Klik `"Ekspor CSV"` | Format CSV dengan header `Tanggal,Judul,Kategori,Jenis,Nominal,Catatan` disalin ke clipboard dengan notifikasi berhasil. | Terverifikasi |
| **TC-16** | **Profil & Mode** | Ganti mode dari Pribadi ke Keluarga | Pilih kartu `"Keluarga"` di halaman Profil | Mode berubah menjadi `Family`, alokasi anggaran dihitung ulang ke rasio 60/20/20, dan tag anggota muncul di form & filter transaksi. | Terverifikasi |
| **TC-17** | **Target Tabungan** | Tambah target, setor tabungan, dan hapus target | Target `"Dana Darurat"` `Rp 5.000.000`, setor `Rp 500.000` | Progres persentase meningkat otomatis sesuai setoran dan target terhapus saat ikon hapus diklik. | Terverifikasi |
| **TC-18** | **Reset Data** | Menghapus seluruh data & mengulang onboarding | Tekan `"Reset Semua Data & Ulang Onboarding"` lalu konfirmasi | Seluruh tabel user/transaksi/anggaran dibersihkan, kategori bawaan di-seed ulang, dan aplikasi kembali ke Onboarding. | Terverifikasi |

---

## 3. Cara Menjalankan Pengujian Otomatis

```bash
flutter analyze
flutter test
```
