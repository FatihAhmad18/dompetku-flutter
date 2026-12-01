# DompetKu (Flutter + Provider)

**DompetKu** adalah aplikasi manajemen keuangan pribadi dan keluarga berbasis **Flutter & Dart**, menggunakan **Provider (`ChangeNotifier`)** untuk manajemen state, **SQLite (`sqflite`)** untuk penyimpanan lokal offline, serta pembagian anggaran berbasis rumus ekonomi (**50/30/20** untuk mode Pribadi dan **60/20/20** untuk mode Keluarga).

> **Tagline:** *"Atur uangmu, prioritaskan kebutuhanmu."*

---

## Pemenuhan 4 Aspek Proyek

| Aspek | Bukti Implementasi |
|---|---|
| **1. Analisis Kebutuhan Sistem** | [docs/ANALISIS_KEBUTUHAN_SISTEM.md](docs/ANALISIS_KEBUTUHAN_SISTEM.md) — Aktor, 10 Kebutuhan Fungsional (`FR-01`–`FR-10`), 6 Non-Fungsional (`NFR-01`–`NFR-06`), Diagram Use Case, & ERD 7 tabel SQLite. |
| **2. Teori & Praktik Pemrograman Dart** | OOP immutable models (`copyWith`/`toMap`/`fromMap`), null safety, `async`/`await`, `Future`, extension methods, enum berparameter (`AllocationStrategy`, `ReportPeriod`), dan perhitungan bilangan bulat Rupiah bebas galat pembulatan. |
| **3. Implementasi Flutter & State Management** | Arsitektur **Provider** (`AuthProvider`, `HomeProvider`, `TransactionProvider`, `BudgetProvider`, `ReportsProvider`, `ProfileProvider`, `ThemeProvider`) dengan `MultiProvider`, Material 3 custom `ThemeExtension`, CustomPainter donut chart, serta 5 layar utama + Form Transaksi. |
| **4. Praktik Pengujian Sistem** | Pengujian otomatis dengan `flutter test` (unit test logika/utilitas, database SQLite in-memory via `sqflite_common_ffi`, Provider test, dan Widget test) serta skenario Black-Box Testing di [docs/DOKUMEN_PENGUJIAN_SISTEM.md](docs/DOKUMEN_PENGUJIAN_SISTEM.md). |

---

## Struktur Direktori

```text
lib/
├── core/
│   ├── theme/          # Palet warna semantik & tema Terang/Gelap Material 3
│   └── utils/          # CurrencyUtils, AppDateUtils, CategoryHelpers, FinancialAllocationEngine
├── data/
│   ├── local/          # DatabaseHelper (7 tabel SQLite) & PreferencesService (SharedPreferences)
│   ├── models/         # Model data OOP (User, Category, Transaction, MonthlyBudget, BudgetAllocation, SavingGoal, NotificationPreference)
│   └── repositories/   # FintechRepository
├── providers/          # ChangeNotifier Providers (Auth, Home, Transaction, Budget, Reports, Profile, Theme)
├── screens/            # Splash, Onboarding, MainScreen, Home, Transaction, AddEditTransaction, Budget, Reports, Profile
├── widgets/            # RupiahText, TransactionItemCard
└── main.dart
```

---

## Cara Menjalankan & Menguji

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```
