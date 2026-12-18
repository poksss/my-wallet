# 5–7. Technology Stack Evaluation, System Architecture, dan Folder Structure

Dokumen ini mengevaluasi *baseline technology stack*, membandingkan alternatif teknis yang relevan, menetapkan arsitektur **Clean Architecture ringan + Feature-based** yang bebas *overengineering*, serta mendefinisikan struktur folder proyek Flutter.

---

## 5. Technology Stack Evaluation

### 5.1 Evaluasi Baseline Stack

| Komponen | Teknologi Baseline | Status | Evaluasi Teknis & Rekomendasi |
|---|---|---|---|
| **Framework & Bahasa** | Flutter + Dart (Dart 3.x) | **Sesuai (Adopsi)** | Ideal untuk aplikasi Android dengan UI modern, performa 60 fps, dukungan grafik custom, serta fitur Dart 3 (*sealed classes*, *records*, *pattern matching*) yang mengurangi kebutuhan *boilerplate* package tambahan. |
| **Architecture** | Clean Architecture ringan + Feature-based | **Sesuai (Adopsi)** | Cocok untuk aplikasi modular dengan 7 domain bisnis. Pembagian *feature-first* menjaga file terkait tetap berdekatan, sementara pemisahan Presentation–Domain–Data memudahkan *unit testing* logika finansial. |
| **State Management** | Riverpod (`flutter_riverpod`) | **Sesuai (Adopsi)** | Mendukung *compile-time safety*, reaktivitas langsung dengan `Stream` dari Drift (`StreamProvider` / `AsyncNotifier`), injeksi dependency bersih tanpa `BuildContext`, serta sangat mudah di-override pada unit/widget test. **Catatan anti-overengineering**: Gunakan `Notifier` / `AsyncNotifier` standar atau `riverpod_annotation` secara konsisten — pilih satu gaya saja agar tim tidak kebingungan. |
| **Routing** | GoRouter (`go_router`) | **Sesuai (Adopsi)** | Mendukung `StatefulShellRoute.indexedStack` untuk menjaga state 5 tab Bottom Navigation, *nested navigation* untuk detail halaman, serta *redirect guard* yang sangat bersih untuk mengarahkan pengguna ke layar Lock Screen (PIN/Biometric) saat sesi terkunci. |
| **Database & ORM** | SQLite + Drift (`drift`, `drift_dev`) | **Sesuai (Adopsi)** | Pilihan terbaik untuk data finansial relasional di Flutter. Drift menyediakan *type-safe SQL*, *reactive streams* (`watch()`), *transactions*, *SQL views*, *custom indexes*, dan *schema migration testing* yang sangat matang. |
| **Database Encryption** | Evaluasi SQLCipher (`sqlcipher_flutter_libs`) | **Wajib Evaluasi & Rekomendasi Adopsi** | SQLite standar (`sqlite3_flutter_libs`) **tidak terenkripsi**. Lihat analisis mendalam pada Bagian 5.2. |
| **Charts** | `fl_chart` | **Sesuai (Adopsi)** | Ringan, 100% open-source (MIT), mendukung Pie/Donut Chart (Expense Breakdown), Bar Chart (Income vs Expense), dan Line Chart (Net Worth & Spending Trends) dengan animasi halus dan kustomisasi tinggi. |
| **Date & Number Formatting** | `intl` | **Sesuai (Adopsi)** | Standar ekosistem Flutter untuk pemformatan mata uang Rupiah (`NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0)`) dan tanggal Bahasa Indonesia. |
| **Unique Identifier** | `uuid` | **Sesuai (Adopsi)** | Cocok untuk ID lintas tabel dan menjamin tidak ada bentrok ID saat *backup/restore*. **Rekomendasi**: Gunakan **UUID v7** (berbasis timestamp, didukung oleh package `uuid` v4+) atau UUID v4. UUID v7 unggul karena berurutan secara kronologis (*time-ordered*), sehingga indeks B-Tree SQLite lebih efisien dibanding UUID v4 acak. |
| **Code Generation** | `build_runner` | **Sesuai (Adopsi Terkendali)** | Dibutuhkan oleh `drift_dev`. Batasi penggunaannya hanya untuk Drift (dan opsional `riverpod_generator` bila dipilih). Hindari menumpuk terlalu banyak generator (misal `freezed` + `json_serializable` + `injectable`) jika Dart 3 *immutable class* + manual `toJson/fromJson` lebih cepat dikompilasi dan mudah dibaca. |
| **Data Backup** | JSON Export / Import + Android SAF | **Sesuai (Adopsi)** | JSON bersifat *human-inspectable*, mudah divalidasi skema, dan portabel lintas versi migrasi DB. Untuk akses file yang patuh aturan Scoped Storage Android 10+, gunakan `file_picker` / `file_selector` atau integrasi SAF (`saf_util` / platform channel ringan). |
| **Report Export** | CSV (`csv`) | **Sesuai (Adopsi)** | Package `csv` standar membantu escaping koma, tanda kutip, dan baris baru pada catatan transaksi secara aman (RFC 4180). |
| **Authentication & Secure Storage** | `local_auth` + `flutter_secure_storage` + `cryptography` | **Sesuai (Lengkapi dengan `cryptography`)** | `local_auth` menangani Android BiometricPrompt. `flutter_secure_storage` menyimpan kunci enkripsi DB & hash PIN di Android Keystore. Tambahkan package `cryptography` (atau `pointycastle`) untuk PBKDF2-HMAC-SHA256 / Argon2id (PIN hashing) dan AES-256-GCM (enkripsi file backup JSON). |

---

### 5.2 Evaluasi Khusus: Database Encryption (SQLite Standar vs SQLCipher + Drift)

SQLite bawaan (`sqlite3_flutter_libs`) **menyimpan seluruh tabel, saldo, dan catatan transaksi dalam bentuk teks biasa (*plaintext*)**. Meskipun Android memiliki app sandboxing dan *File-Based Encryption (FBE)* di level sistem operasi, data tetap rentan apabila:
- Perangkat memiliki akses root atau bootloader terbuka.
- Pengguna atau sistem melakukan ekstraksi direktori aplikasi saat perangkat *unlocked*.
- Konfigurasi Android Auto Backup (`android:allowBackup="true"`) tanpa sengaja menyalin file `.db` plaintext ke cloud Google.

#### Perbandingan Opsi Enkripsi yang Kompatibel dengan Drift

| Kriteria | Opsi A: SQLite Standar (`sqlite3_flutter_libs`) | Opsi B: SQLCipher (`sqlcipher_flutter_libs`) + Drift | Opsi C: Enkripsi Kolom Aplikasi (Field-Level) |
|---|---|---|---|
| **Keamanan Data-at-Rest** | Rendah (file `.db` plaintext) | **Tinggi (AES-256-CBC full page encryption + HMAC-SHA512 integrity)** | Sedang (metadata, skema, tanggal, nominal numerik tidak bisa di-`SUM` / diindeks jika terenkripsi) |
| **Kompatibilitas Drift** | Native langsung | **Didukung resmi oleh dokumentasi Drift** (`openCipherOnAndroid` + `PRAGMA key`) | Rumit; merusak query SQL agregasi (`SUM`, `GROUP BY`, `ORDER BY`) |
| **Dampak Ukuran APK** | Baseline (~1–2 MB native lib) | Tambahan ~2–4 MB per ABI (wajar untuk aplikasi finansial) | Minimal |
| **Dampak Performa** | Baseline | Overhead ~5–15% pada I/O disk; untuk skala single-user (< 50 ribu baris) tetap < 10 ms | Sangat berat untuk pencarian & agregasi di memori |
| **Kompleksitas Implementasi** | Sangat rendah | Rendah–Sedang (cukup konfigurasi `DatabaseConnection` + manajemen key di `flutter_secure_storage`) | Sangat tinggi |

#### Keputusan & Rekomendasi Arsitektur (ADR-001)
- **Rekomendasi**: **Adopsi Opsi B (`sqlcipher_flutter_libs` + `drift`)**.
- **Catatan Penting Integrasi**:
  1. Jangan menyertakan `sqlite3_flutter_libs` dan `sqlcipher_flutter_libs` secara bersamaan karena konflik native library (`libsqlite3.so`). Gunakan `sqlcipher_flutter_libs` saja bersama package `sqlite3` Dart.
  2. Nonaktifkan Android Auto Backup bawaan (`android:allowBackup="false"`, `android:fullBackupContent="false"`) agar file database tidak tersalin tanpa kontrol dan agar tidak terjadi *mismatch* kunci Keystore saat ganti HP.
  3. **Inisialisasi sejak Phase 1 (Project Foundation)**: Konfigurasikan `sqlcipher_flutter_libs` + kunci acak 256-bit dari Android Keystore sejak awal agar aplikasi tidak perlu melakukan migrasi berisiko dari file plaintext ke database terenkripsi di Phase 5. (Sementara UI PIN Lock dan Biometric diimplementasikan di Phase 5).
  4. Untuk *unit/integration test* di lingkungan VM desktop (tanpa Android Keystore), gunakan `NativeDatabase.memory()` (SQLite in-memory standar) melalui abstraksi `QueryExecutor` yang sama, sehingga seluruh test berjalan cepat tanpa emulator.

---

### 5.3 Evaluasi Keputusan Teknis Lainnya (Perbandingan Alternatif)

#### A. State Management: Riverpod vs BLoC
- **Riverpod**: Minim boilerplate, sangat ergonomis untuk menggabungkan beberapa `Stream` Drift (misal `accountsStream` + `assetsStream` + `liabilitiesStream` → `netWorthProvider`), mudah diuji.
- **BLoC**: Sangat terstruktur untuk tim besar, tetapi membutuhkan banyak kelas Event/State per fitur sehingga cenderung *overengineering* untuk aplikasi personal single-user.
- **Keputusan**: Tetap gunakan **Riverpod**.

#### B. Immutable Models & Error Handling: Dart 3 Native vs `freezed` + `dartz`/`fpdart`
- **Opsi 1 (`freezed` + `fpdart`)**: Populer pada proyek enterprise, tetapi memperlambat `build_runner` secara signifikan dan menambah kurva abstraksi (`Either<Failure, T>`) yang sering tidak diperlukan pada aplikasi offline tanpa HTTP layer.
- **Opsi 2 (Dart 3 Native + Custom `AppException` / `Result<T>` sealed class ringan)**: Lebih cepat dikompilasi, nol dependency tambahan, mudah dipahami developer maupun AI coding agent.
- **Keputusan**: Gunakan **Dart 3 `sealed class`** untuk error/result state dan kelas entity immutable sederhana (`const` constructor + `copyWith` + `==`/`hashCode`). Hanya jalankan `build_runner` untuk `drift_dev` (dan `riverpod_generator` bila tim menyepakati).

---

## 6. System Architecture

Aplikasi menerapkan **Clean Architecture Ringan + Feature-Based Modularization**. Tujuan utamanya adalah memisahkan aturan bisnis finansial (yang harus 100% akurat dan mudah diuji) dari detail UI Flutter dan detail query SQLite, **tanpa** menciptakan lapisan abstraksi berlebihan yang hanya meneruskan pemanggilan fungsi (*pass-through boilerplate*).

### 6.1 Diagram Arsitektur Sistem

```mermaid
flowchart TD
    subgraph Presentation["Presentation Layer (Flutter UI + Riverpod)"]
        UI["Screens & Widgets"]
        CTRL["Controllers / AsyncNotifiers & StreamProviders"]
        ROUTER["GoRouter + Auth Guard"]
    end

    subgraph Domain["Domain Layer (Pure Dart - Zero Flutter/SQLite Dependency)"]
        ENT["Entities (Account, Transaction, Budget, Asset, Liability, Goal)"]
        UC["Use Cases / Domain Services (CashFlow, NetWorth, Balance, Transfer, Budget)"]
        REPO_C["Repository Contracts (Abstract Interfaces)"]
    end

    subgraph Data["Data Layer (Drift + Local OS Adapters)"]
        REPO_I["Repository Implementations"]
        DAO["Drift DAOs & Local Data Sources"]
        MAP["Mappers (Drift Row <-> Domain Entity)"]
        SEC_BKP["Security, Keystore & SAF Backup/CSV Adapters"]
    end

    subgraph Infra["Local Infrastructure (Android Device)"]
        DB["Encrypted SQLite (SQLCipher)"]
        KS["Android Keystore (flutter_secure_storage)"]
        BIO["Android BiometricPrompt (local_auth)"]
        SAF["Android Storage Access Framework (JSON / CSV)"]
    end

    ROUTER --> UI
    UI --> CTRL
    CTRL --> UC
    CTRL --> REPO_C
    UC --> REPO_C
    UC --> ENT
    REPO_I -. implements .-> REPO_C
    REPO_I --> DAO
    REPO_I --> MAP
    REPO_I --> SEC_BKP
    DAO --> DB
    SEC_BKP --> KS
    SEC_BKP --> BIO
    SEC_BKP --> SAF
```

### 6.2 Tanggung Jawab Setiap Layer

#### 1. Presentation Layer (`features/<feature>/presentation/`)
- **Screens**: Halaman penuh yang terhubung ke route GoRouter, menyusun layout utama, menangani loading/error/empty state.
- **Widgets**: Komponen UI spesifik fitur (misal `NetWorthSummaryCard`, `TransactionListTile`, `BudgetProgressBar`).
- **Providers**: Definisi provider Riverpod yang mengekspos data reaktif (`StreamProvider`, `FutureProvider`, atau `Provider` untuk derived UI state).
- **Controllers**: `AsyncNotifier` / `Notifier` yang menangani aksi pengguna (submit form transaksi, hapus rekening, eksekusi backup/restore), validasi input UI, serta transisi state (idle → loading → success/error).
- **Batasan**: Dilarang menulis query SQL/Drift atau rumus finansial kompleks langsung di dalam Widget.

#### 2. Domain Layer (`features/<feature>/domain/`)
- **Entities**: Objek bisnis murni Dart (`Account`, `Transaction`, `Category`, `Budget`, `Asset`, `Liability`, `FinancialGoal`, `NetWorthSummary`) tanpa anotasi database atau import `package:flutter`.
- **Repository Contracts**: Interface abstrak (misal `TransactionRepository`, `AccountRepository`) yang mendefinisikan operasi baca/tulis berbasis Entity dan `Stream`.
- **Use Cases / Domain Calculators**:
  - **Aturan Anti-Overengineering**: Jangan membuat Use Case "kosong" hanya untuk membungkus satu panggilan CRUD sederhana seperti `GetAccountByIdUseCase` jika tidak ada logika bisnis di dalamnya — Controller boleh memanggil `Repository Contract` secara langsung untuk query baca sederhana!
  - **Wajib menggunakan Use Case / Domain Service** untuk operasi yang memiliki validasi bisnis, perhitungan finansial, atau koordinasi lintas entitas, misalnya:
    - `CreateOrUpdateTransactionUseCase` (validasi nominal > 0, aturan transfer `account != toAccount`, konsistensi tipe kategori).
    - `CalculateNetWorthUseCase` (agregasi Liquid Assets + Other Assets − Liabilities, anti *double-counting*).
    - `CalculateBudgetProgressUseCase` (persentase pemakaian, status overspending, penanganan batas = 0).
    - `RecordLiabilityPaymentUseCase` (koordinasi pengurangan utang + opsional pembuatan transaksi keluar).
    - `RecordGoalContributionUseCase` (koordinasi kontribusi target + opsional transfer rekening).
    - `GenerateFinancialReportUseCase` (perhitungan cash flow, savings rate, tren bulanan/tahunan).
    - `ExportBackupUseCase` & `RestoreBackupUseCase` (validasi skema, checksum, enkripsi/dekripsi).

#### 3. Data Layer (`features/<feature>/data/`)
- **Models / Mappers**: Konversi antara class baris hasil generate Drift (`AccountRow`, `TransactionRow`) dengan Domain Entity, serta serialisasi JSON untuk modul Backup/Restore.
- **Data Sources (Drift DAOs)**: Mengelompokkan query SQLite spesifik fitur (`AccountsDao`, `TransactionsDao`, `BudgetsDao`, dsb.) termasuk query agregasi, filter, pagination, dan operasi atomik (`database.transaction(...)`).
- **Repository Implementations**: Mengimplementasikan kontrak Domain, mengelola pemetaan data, dan menerjemahkan error teknis SQLite (seperti constraint violation) menjadi domain exception yang bermakna.

#### 4. Core Layer (`core/`)
- **Database**: Definisi `AppDatabase` (Drift), registrasi tabel, konfigurasi koneksi SQLCipher, `PRAGMA foreign_keys = ON`, seed data kategori default, dan strategi migrasi skema.
- **Router**: Konfigurasi `GoRouter`, definisi rute konstanta, shell route 5 tab Bottom Navigation, dan auth lock redirect.
- **Theme**: Konfigurasi Material 3 untuk Light Mode & Dark Mode, color tokens semantik (income hijau, expense merah, warning amber, neutral), dan tipografi dengan `FontFeature.tabularFigures()`.
- **Constants & Utilities**: Formatter Rupiah (`CurrencyFormatter`), formatter tanggal (`DateFormatter`), validator form, pembantu perhitungan tanggal periode (awal/akhir bulan).
- **Shared Widgets**: Komponen lintas fitur (`MoneyText`, `EmptyStateView`, `ConfirmDialog`, `PeriodSelector`, `AppCard`, `AmountInputField`).

### 6.3 Strategi Reaktivitas Data (Offline-First Reactive Flow)
Karena seluruh data berada di SQLite lokal, Drift menyediakan metode `.watch()` yang otomatis memancarkan data baru setiap kali tabel terkait mengalami `INSERT`, `UPDATE`, atau `DELETE`.
- Alur: `Drift DAO watch()` → `Repository Stream<List<Entity>>` → `Riverpod StreamProvider` → `UI ConsumerWidget`.
- Keuntungan: Saat pengguna menambah atau mengedit transaksi di tab *Activity*, saldo pada tab *Accounts*, ringkasan *Dashboard*, dan progres *Budget* langsung terbarui secara otomatis tanpa perlu *manual refresh* atau sinkronisasi state manual yang rawan bug!

---

## 7. Folder Structure

Struktur folder berikut dirancang agar mudah dinavigasi, konsisten antar fitur, dan siap menjadi blueprint bagi developer maupun AI coding agent saat fase implementasi dimulai:

```text
lib/
├── main.dart                                  # Entry point, inisialisasi binding, locale id_ID, ProviderScope
├── app.dart                                   # MaterialApp.router, ThemeMode watcher, Lifecycle Lock Listener
│
├── core/
│   ├── constants/
│   │   ├── app_constants.dart                 # Konversi default, versi schema backup, batas PIN retry
│   │   └── default_categories.dart            # Seed kategori bawaan Income & Expense
│   ├── database/
│   │   ├── app_database.dart                  # Drift @DriftDatabase, daftar tabel/DAO, schemaVersion & migration
│   │   ├── app_database.g.dart                # Generated by drift_dev
│   │   ├── database_connection.dart           # Factory NativeDatabase + SQLCipher PRAGMA key + foreign_keys ON
│   │   ├── tables/                            # Definisi tabel Drift (1 file per tabel inti/kelompok)
│   │   │   ├── accounts_table.dart
│   │   │   ├── categories_table.dart
│   │   │   ├── transactions_table.dart
│   │   │   ├── budgets_table.dart
│   │   │   ├── recurring_transactions_table.dart
│   │   │   ├── assets_table.dart
│   │   │   ├── asset_valuations_table.dart
│   │   │   ├── liabilities_table.dart
│   │   │   ├── liability_payments_table.dart
│   │   │   ├── financial_goals_table.dart
│   │   │   ├── goal_contributions_table.dart
│   │   │   ├── net_worth_snapshots_table.dart
│   │   │   └── app_settings_table.dart
│   │   └── views/
│   │       └── account_balances_view.dart     # Derived balance SQL view/query terpusat
│   ├── error/
│   │   └── app_exception.dart                 # Sealed/base domain exceptions (Validation, Integrity, Backup, Auth)
│   ├── providers/
│   │   └── core_providers.dart                # Provider AppDatabase, SecureStorage, LocalAuth, ThemeMode, PrivacyMode
│   ├── router/
│   │   ├── app_router.dart                    # GoRouter + StatefulShellRoute (5 tabs) + Lock redirect
│   │   └── route_names.dart                   # Konstanta path dan nama rute
│   ├── theme/
│   │   ├── app_colors.dart                    # Palet warna Light & Dark + Semantic Finance Colors
│   │   ├── app_typography.dart                # Skala tipografi + tabular figures helper
│   │   └── app_theme.dart                     # ThemeData light() & dark()
│   ├── utils/
│   │   ├── currency_formatter.dart            # Format IDR integer (Rp 1.250.000, compact Rp 1,5 jt) + privacy mask
│   │   ├── date_utils.dart                    # Rentang tanggal harian/bulanan/tahunan, konversi epoch ms & ISO date
│   │   └── financial_math.dart                # Pure helper rasio aman (safePercentage, savingsRate, MoM delta)
│   └── widgets/
│       ├── app_card.dart                      # Container kartu konsisten
│       ├── amount_text.dart                   # Widget teks nominal dengan warna semantik & privacy mask
│       ├── amount_input_field.dart            # Input nominal Rupiah dengan pemisah ribuan otomatis (integer only)
│       ├── confirm_dialog.dart                # Dialog konfirmasi destruktif standar
│       ├── empty_state_view.dart              # Tampilan kosong informatif + CTA
│       └── period_selector.dart               # Pemilih periode (Harian / Bulanan / Tahunan)
│
└── features/
    ├── dashboard/                             # Tab 1: Home
    │   ├── domain/
    │   │   ├── entities/dashboard_summary.dart
    │   │   └── usecases/get_dashboard_summary_usecase.dart
    │   └── presentation/
    │       ├── providers/dashboard_providers.dart
    │       ├── screens/dashboard_screen.dart
    │       └── widgets/
    │           ├── net_worth_header_card.dart
    │           ├── cash_flow_summary_row.dart
    │           ├── expense_breakdown_card.dart
    │           ├── income_vs_expense_chart_card.dart
    │           ├── budget_highlight_card.dart
    │           └── recent_transactions_card.dart
    │
    ├── transactions/                          # Tab 2: Activity + Form Transaksi & Kategori & Recurring
    │   ├── data/
    │   │   ├── datasources/
    │   │   │   ├── transactions_dao.dart
    │   │   │   ├── categories_dao.dart
    │   │   │   └── recurring_transactions_dao.dart
    │   │   ├── mappers/transaction_mapper.dart
    │   │   └── repositories/
    │   │       ├── transaction_repository_impl.dart
    │   │       └── category_repository_impl.dart
    │   ├── domain/
    │   │   ├── entities/
    │   │   │   ├── transaction_entity.dart
    │   │   │   ├── category_entity.dart
    │   │   │   ├── transaction_filter.dart
    │   │   │   └── recurring_transaction_entity.dart
    │   │   ├── repositories/
    │   │   │   ├── transaction_repository.dart
    │   │   │   └── category_repository.dart
    │   │   └── usecases/
    │   │       ├── save_transaction_usecase.dart
    │   │       ├── delete_transaction_usecase.dart
    │   │       └── process_due_recurring_usecase.dart
    │   └── presentation/
    │       ├── controllers/transaction_form_controller.dart
    │       ├── providers/transaction_providers.dart
    │       ├── screens/
    │       │   ├── activity_screen.dart
    │       │   ├── transaction_form_screen.dart
    │       │   ├── transaction_detail_screen.dart
    │       │   ├── categories_screen.dart
    │       │   └── recurring_transactions_screen.dart
    │       └── widgets/
    │           ├── transaction_filter_sheet.dart
    │           ├── transaction_date_group.dart
    │           └── transaction_tile.dart
    │
    ├── accounts/                              # Tab 3: Accounts (Rekening & Dompet)
    │   ├── data/
    │   │   ├── datasources/accounts_dao.dart
    │   │   ├── mappers/account_mapper.dart
    │   │   └── repositories/account_repository_impl.dart
    │   ├── domain/
    │   │   ├── entities/account_entity.dart
    │   │   ├── repositories/account_repository.dart
    │   │   └── usecases/toggle_account_status_usecase.dart
    │   └── presentation/
    │       ├── controllers/account_form_controller.dart
    │       ├── providers/account_providers.dart
    │       ├── screens/
    │       │   ├── accounts_screen.dart
    │       │   ├── account_detail_screen.dart
    │       │   └── account_form_screen.dart
    │       └── widgets/account_card.dart
    │
    ├── budgets/                               # Diakses dari Home & Insights
    │   ├── data/
    │   │   ├── datasources/budgets_dao.dart
    │   │   └── repositories/budget_repository_impl.dart
    │   ├── domain/
    │   │   ├── entities/budget_entity.dart
    │   │   ├── entities/budget_progress.dart
    │   │   ├── repositories/budget_repository.dart
    │   │   └── usecases/calculate_budget_progress_usecase.dart
    │   └── presentation/
    │       ├── controllers/budget_controller.dart
    │       ├── providers/budget_providers.dart
    │       ├── screens/
    │       │   ├── budgets_screen.dart
    │       │   └── budget_history_screen.dart
    │       └── widgets/budget_progress_tile.dart
    │
    ├── net_worth/                             # Assets, Liabilities & Net Worth Snapshots
    │   ├── data/
    │   │   ├── datasources/
    │   │   │   ├── assets_dao.dart
    │   │   │   ├── liabilities_dao.dart
    │   │   │   └── net_worth_snapshots_dao.dart
    │   │   └── repositories/net_worth_repository_impl.dart
    │   ├── domain/
    │   │   ├── entities/
    │   │   │   ├── asset_entity.dart
    │   │   │   ├── asset_valuation_entity.dart
    │   │   │   ├── liability_entity.dart
    │   │   │   ├── liability_payment_entity.dart
    │   │   │   └── net_worth_snapshot_entity.dart
    │   │   ├── repositories/net_worth_repository.dart
    │   │   └── usecases/
    │   │       ├── calculate_net_worth_usecase.dart
    │   │       ├── update_asset_valuation_usecase.dart
    │   │       ├── record_liability_payment_usecase.dart
    │   │       └── capture_net_worth_snapshot_usecase.dart
    │   └── presentation/
    │       ├── controllers/net_worth_controller.dart
    │       ├── providers/net_worth_providers.dart
    │       ├── screens/
    │       │   ├── assets_liabilities_screen.dart
    │       │   ├── asset_detail_screen.dart
    │       │   ├── asset_form_screen.dart
    │       │   ├── liability_detail_screen.dart
    │       │   └── liability_form_screen.dart
    │       └── widgets/
    │
    ├── goals/                                 # Financial Goals & Contributions
    │   ├── data/
    │   │   ├── datasources/goals_dao.dart
    │   │   └── repositories/goal_repository_impl.dart
    │   ├── domain/
    │   │   ├── entities/
    │   │   │   ├── financial_goal_entity.dart
    │   │   │   └── goal_contribution_entity.dart
    │   │   ├── repositories/goal_repository.dart
    │   │   └── usecases/record_goal_contribution_usecase.dart
    │   └── presentation/
    │       ├── controllers/goal_controller.dart
    │       ├── providers/goal_providers.dart
    │       ├── screens/
    │       │   ├── goals_screen.dart
    │       │   ├── goal_detail_screen.dart
    │       │   └── goal_form_screen.dart
    │       └── widgets/goal_progress_card.dart
    │
    ├── insights/                              # Tab 4: Insights (Reports & Analytics + Hub ke Budgets/Goals/Assets)
    │   ├── domain/
    │   │   ├── entities/financial_report.dart
    │   │   └── usecases/generate_financial_report_usecase.dart
    │   └── presentation/
    │       ├── providers/insights_providers.dart
    │       ├── screens/
    │       │   ├── insights_screen.dart
    │       │   ├── monthly_report_screen.dart
    │       │   └── yearly_report_screen.dart
    │       └── widgets/
    │
    ├── security/                              # PIN Lock, Biometric, Key Management, Lifecycle Lock
    │   ├── data/
    │   │   ├── datasources/secure_storage_datasource.dart
    │   │   ├── services/pin_hasher_service.dart
    │   │   └── repositories/security_repository_impl.dart
    │   ├── domain/
    │   │   ├── entities/security_config.dart
    │   │   └── repositories/security_repository.dart
    │   └── presentation/
    │       ├── controllers/app_lock_controller.dart
    │       ├── screens/
    │       │   ├── lock_screen.dart
    │       │   └── pin_setup_screen.dart
    │       └── widgets/pin_pad_widget.dart
    │
    ├── backup/                                # JSON Backup/Restore, Backup Encryption, Auto-Backup, CSV Export
    │   ├── data/
    │   │   ├── datasources/saf_file_datasource.dart
    │   │   ├── serializers/backup_json_serializer.dart
    │   │   ├── serializers/csv_report_serializer.dart
    │   │   ├── services/backup_crypto_service.dart
    │   │   └── repositories/backup_repository_impl.dart
    │   ├── domain/
    │   │   ├── entities/backup_payload.dart
    │   │   ├── entities/backup_validation_result.dart
    │   │   ├── repositories/backup_repository.dart
    │   │   └── usecases/
    │   │       ├── export_backup_usecase.dart
    │   │       ├── restore_backup_usecase.dart
    │   │       └── export_csv_report_usecase.dart
    │   └── presentation/
    │       ├── controllers/backup_controller.dart
    │       └── screens/backup_restore_screen.dart
    │
    └── settings/                              # Tab 5: Settings
        ├── data/
        │   ├── datasources/app_settings_dao.dart
        │   └── repositories/settings_repository_impl.dart
        ├── domain/
        │   ├── entities/app_settings_entity.dart
        │   └── repositories/settings_repository.dart
        └── presentation/
            ├── providers/settings_providers.dart
            └── screens/settings_screen.dart

test/
├── unit/                                      # Unit test domain logic, formulas, formatters, serializers
├── integration/                               # Integration test Drift in-memory DB, CRUD, transactions, backup/restore
├── migration/                                 # Drift schema migration tests antar versi
└── fixtures/                                  # Builder data uji & sample JSON backup valid/korup
```

### 6.4 Aturan Ketergantungan (Dependency Rules)
1. `domain` **tidak boleh** mengimpor `presentation`, `data`, `drift`, maupun `flutter/material.dart`.
2. `presentation` hanya boleh bergantung pada `domain` dan `core` (dan memanggil implementasi konkret hanya melalui Riverpod `Provider` di composition root).
3. `data` boleh bergantung pada `domain` dan `core/database`.
4. Komunikasi antar-fitur (misal `dashboard` membaca data `accounts`, `transactions`, `budgets`, `net_worth`) dilakukan melalui **Domain Entities / Repository Contracts / Riverpod Providers**, bukan dengan mengakses DAO milik fitur lain secara langsung.
