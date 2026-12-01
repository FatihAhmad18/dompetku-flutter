# Analisis Kebutuhan Sistem — DompetKu (Versi Flutter)

> **Tagline:** *"Atur uangmu, prioritaskan kebutuhanmu."*

---

## 1. Deskripsi Umum & Tujuan Sistem

**DompetKu** adalah aplikasi mobile pencatatan dan perencanaan keuangan pribadi serta keluarga berbasis **Flutter & Dart** dengan penyimpanan lokal **SQLite (`sqflite`)** dan manajemen state **Provider (`ChangeNotifier`)**. Aplikasi ini membantu pengguna mengelola arus kas bulanan secara terstruktur menggunakan pendekatan pembagian anggaran ekonomi (**50/30/20** untuk mode Pribadi dan **60/20/20** untuk mode Keluarga) serta perhitungan **batas pengeluaran harian (*daily spending limit*)** secara otomatis.

### Tujuan Sistem
1. Mempermudah pencatatan pemasukan dan pengeluaran harian secara offline dan responsif.
2. Membagi anggaran bulanan ke setiap kategori secara proporsional berdasarkan profil pengguna (Pribadi atau Keluarga) maupun secara manual.
3. Memberikan kontrol pengeluaran harian secara real-time melalui batas belanja harian (*dynamic* atau *fixed daily limit*).
4. Menyediakan ringkasan laporan arus kas, proporsi kategori, dan target tabungan (*saving goals*).

---

## 2. Identifikasi Aktor (Pengguna)

| Aktor | Peran & Hak Akses |
|---|---|
| **Pengguna (Pribadi / Keluarga)** | Aktor tunggal pada aplikasi lokal. Mengatur profil dan mode pengelolaan (Pribadi/Keluarga), menentukan pendapatan awal dan anggaran, mencatat/mengubah/menghapus transaksi, memantau laporan, serta mengelola target tabungan dan preferensi tampilan/notifikasi. |

---

## 3. Kebutuhan Fungsional (*Functional Requirements*)

| Kode | Nama Fitur | Deskripsi Kebutuhan |
|---|---|---|
| **FR-01** | **Splash & Deteksi Sesi** | Sistem menampilkan splash screen singkat lalu memeriksa status onboarding pengguna dari database lokal & `SharedPreferences`; jika sudah selesai onboarding, arahkan ke **Beranda**, jika belum, arahkan ke **Onboarding**. |
| **FR-02** | **Onboarding & Inisialisasi Anggaran** | Pengguna mengisi nama, pendapatan awal (`Rp`), memilih mode pengelolaan (**Pribadi** `50/30/20` atau **Keluarga** `60/20/20`), memilih kategori pengeluaran yang dikelola, dan memilih metode alokasi (**Otomatis** dengan rumus ekonomi atau **Manual**). Sistem langsung mencatat transaksi pemasukan awal bila nominal > 0. |
| **FR-03** | **Dashboard Beranda** | Menampilkan sapaan waktu natural, total saldo bersih, total pemasukan & pengeluaran bulan aktif, tombol sembunyikan/tampilkan nominal saldo, kartu **Batas hari ini & Sisa anggaran**, grafik donut progres anggaran bulan ini, 3 pengeluaran kategori terbesar, serta 5 transaksi terbaru. |
| **FR-04** | **Manajemen Transaksi (CRUD)** | Pengguna dapat menambah, mengedit, dan menghapus transaksi bertipe **Pemasukan** atau **Pengeluaran** lengkap dengan nominal, kategori, nama opsional (otomatis terisi nama kategori jika dikosongkan), tanggal, dan tag anggota keluarga (*Bersama*, *Suami*, *Istri*, *Anak*) saat Mode Keluarga aktif. |
| **FR-05** | **Pencarian & Filter Transaksi** | Pengguna dapat mencari transaksi berdasarkan judul/kategori/catatan, memfilter menurut jenis (*Semua*, *Pemasukan*, *Pengeluaran*), rentang tanggal, kategori, serta tag anggota keluarga (pada Mode Keluarga). |
| **FR-06** | **Manajemen Anggaran Bulanan** | Pengguna dapat melihat perbandingan anggaran vs realisasi per kategori, mengubah alokasi anggaran per kategori, menambah/mengedit/menghapus kategori kustom, memilih batas harian **Dinamis** (`Sisa Anggaran / Sisa Hari`) atau **Tetap** (*Fixed*), serta menerapkan pembagian anggaran otomatis (*Smart Allocation*). |
| **FR-07** | **Rollover Anggaran Bulanan** | Saat memasuki bulan baru (`yyyy-MM`) dan alokasi bulan aktif belum ada, sistem otomatis membuat anggaran bulanan dan alokasi kategori berdasarkan pendapatan profil pengguna. |
| **FR-08** | **Laporan & Analitik Keuangan** | Menampilkan total pemasukan, total pengeluaran, estimasi tabungan bersih, rasio tabungan, daftar proporsi pengeluaran per kategori, dan perbandingan alokasi anggaran vs realisasi pengeluaran. |
| **FR-09** | **Target Tabungan (*Saving Goals*)** | Pengguna dapat membuat target tabungan, menambah setoran progres tabungan, serta menghapus target yang sudah tidak diperlukan. |
| **FR-10** | **Pengaturan Profil & Reset Data** | Pengguna dapat memperbarui nama, pendapatan bulanan, berpindah antara mode Pribadi/Keluarga, mengganti tema (Terang/Gelap/Sistem), mengatur preferensi notifikasi, dan menghapus/reset seluruh data lokal untuk mengulang onboarding. |

---

## 4. Kebutuhan Non-Fungsional (*Non-Functional Requirements*)

| Kode | Kategori | Spesifikasi |
|---|---|---|
| **NFR-01** | **Kegunaan (*Usability*)** | Antarmuka berbahasa Indonesia dengan format mata uang Rupiah (`Rp 1.000.000`), pemisah ribuan otomatis saat mengetik nominal, serta konfirmasi dialog sebelum aksi destruktif (hapus transaksi/kategori/reset data). |
| **NFR-02** | **Keandalan & Offline-First** | Seluruh data transaksi, anggaran, kategori, dan profil tersimpan persisten di database lokal SQLite sehingga aplikasi 100% berfungsi tanpa koneksi internet. |
| **NFR-03** | **Integritas & Akurasi Perhitungan** | Perhitungan nominal menggunakan tipe integer (`int` 64-bit di Dart) untuk mencegah error pembulatan floating-point, serta alokasi otomatis memastikan jumlah seluruh alokasi kategori tepat 100% dari pendapatan yang dialokasikan. |
| **NFR-04** | **Kinerja (*Performance*)** | Perubahan transaksi atau anggaran langsung memperbarui state UI secara reaktif melalui `Provider` (`ChangeNotifier`) tanpa perlu restart aplikasi. |
| **NFR-05** | **Portabilitas & Arsitektur** | Dibangun dengan **Flutter & Dart** (null safety aktif) memakai arsitektur terstruktur (`models`, `data/local`, `repositories`, `providers`, `screens`, `widgets`) agar mudah dipelihara dan diuji. |
| **NFR-06** | **Keterujian (*Testability*)** | Logika perhitungan anggaran, utilitas tanggal/mata uang, repository SQLite (`sqflite_common_ffi`), Provider, dan widget UI utama harus dapat diuji secara otomatis menggunakan `flutter test`. |

---

## 5. Diagram Use Case

```mermaid
flowchart LR
    User(["👤 Pengguna<br/>(Pribadi / Keluarga)"])

    subgraph DompetKu["Aplikasi DompetKu (Flutter)"]
        UC1["UC-01: Setup Awal & Pilih Mode"]
        UC2["UC-02: Lihat Ringkasan Beranda"]
        UC3["UC-03: Catat, Edit & Hapus Transaksi"]
        UC4["UC-04: Cari & Filter Riwayat Transaksi"]
        UC5["UC-05: Kelola Anggaran & Smart Allocation"]
        UC6["UC-06: Atur Kategori Kustom"]
        UC7["UC-07: Lihat Laporan Keuangan"]
        UC8["UC-08: Kelola Target Tabungan"]
        UC9["UC-09: Ubah Profil, Tema & Reset Data"]
    end

    User --> UC1
    User --> UC2
    User --> UC3
    User --> UC4
    User --> UC5
    User --> UC6
    User --> UC7
    User --> UC8
    User --> UC9
```

---

## 6. Diagram Relasi Entitas (*Entity Relationship Diagram / ERD*)

```mermaid
erDiagram
    USERS {
        int id PK
        string fullName
        string email
        string passwordHash
        string profileMode "Personal | Family"
        int dependentsCount
        int monthlyIncome
        int additionalIncome
        string budgetPeriod
        int isCompletedOnboarding "0 | 1"
    }

    CATEGORIES {
        int id PK
        string name
        string iconName
        int isCustom "0 | 1"
        string priority "Essential | Secondary | Discretionary"
        int defaultBudgetAmount
    }

    TRANSACTIONS {
        int id PK
        string title
        int amount
        string type "Income | Expense"
        int categoryId FK
        string categoryName
        int dateMillis
        string monthYearKey "yyyy-MM"
        string notes
    }

    MONTHLY_BUDGETS {
        string monthYearKey PK "yyyy-MM"
        int totalIncome
        int isDynamicDailyLimit "0 | 1"
        int fixedDailyLimit
    }

    BUDGET_ALLOCATIONS {
        int id PK
        string monthYearKey FK
        int categoryId FK
        string categoryName
        int allocatedAmount
    }

    SAVING_GOALS {
        int id PK
        string title
        int targetAmount
        int currentAmount
        string targetDate
    }

    NOTIFICATION_PREFERENCES {
        int id PK
        int budgetAlertEnabled "0 | 1"
        int overspendingAlertEnabled "0 | 1"
        int dailyReminderEnabled "0 | 1"
    }

    CATEGORIES ||--o{ TRANSACTIONS : "mengkategorikan"
    CATEGORIES ||--o{ BUDGET_ALLOCATIONS : "dialokasikan_ke"
    MONTHLY_BUDGETS ||--o{ BUDGET_ALLOCATIONS : "memiliki_alokasi"
```

---

## 7. Alur Pembagian Anggaran Otomatis (*FinancialAllocationEngine*)

1. Menentukan strategi berdasarkan mode profil:
   - **Mode Pribadi (`Personal`)**: `50%` Kebutuhan Pokok, `30%` Keinginan & Gaya Hidup, `20%` Tabungan & Investasi (`RULE_50_30_20`).
   - **Mode Keluarga (`Family`)**: `60%` Kebutuhan Pokok, `20%` Keinginan & Gaya Hidup, `20%` Tabungan & Investasi (`FAMILY_60_20_20`).
   - **Fokus Menabung (`Frugal`)**: `40%` Kebutuhan Pokok, `20%` Keinginan & Gaya Hidup, `40%` Tabungan & Investasi (`SAVING_40_20_40`).
2. Membagi tiap pool kelompok secara proporsional berdasarkan bobot kategori aktif (misalnya *Makanan & Minuman*: 40, *Transportasi*: 15, *Listrik & Air*: 12, *Bensin & BBM*: 10, *Internet & Pulsa*: 8, *Pendidikan*: 5, *Kesehatan*: 5, *Hiburan & Gaya Hidup*: 65, *Lainnya*: 35, *Tabungan & Investasi*: 100).
3. Menormalkan sisa pembulatan bilangan bulat ke kategori pertama yang aktif sehingga **jumlah total seluruh alokasi = 100% dari pendapatan yang dialokasikan**.
