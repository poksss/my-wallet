# 15–18. Implementation Roadmap, MVP Scope, Acceptance Criteria, & Technical Risks

Dokumen ini membagi pengembangan aplikasi ke dalam **6 fase bertahap**, memisahkan dengan tegas ruang lingkup **MVP (P0)** dari pengembangan pasca-MVP (**P1**) dan lanjutan (**P2**), menetapkan *Acceptance Criteria* menyeluruh, serta merangkum risiko teknis dan rekomendasi mitigasinya.

---

## 15. Implementation Roadmap

### Ringkasan Prioritas
- **P0 (MVP)**: Fitur esensial agar aplikasi dapat langsung digunakan sehari-hari untuk mencatat transaksi, mengelola rekening, memantau ringkasan dashboard, dan mencadangkan data secara aman.
- **P1 (Post-MVP / Full v1.0)**: Fitur manajemen keuangan menyeluruh (Budget, Assets & Liabilities, Financial Goals, Recurring Transactions, Reports & Analytics lengkap, CSV Export, PIN/Biometric Lock, Encrypted & Automatic Backup).
- **P2 (Future Enhancements)**: Fitur lanjutan setelah v1.0 stabil (Split Transactions, Custom Payday Cycle, Multi-Year Comparative Analytics, Advanced Recurring Rules).

---

### Phase 1: Project Foundation *(Prioritas: P0)*

- **Tujuan**: Membangun fondasi proyek Flutter yang bersih, arsitektur modular, database lokal Drift terenkripsi SQLCipher, sistem tema Light/Dark, dan kerangka navigasi 5 tab.
- **Fitur yang Dikerjakan**:
  - Scaffolding proyek Flutter (Android only, minSdk 26) & konfigurasi lint/analysis.
  - Setup database Drift + SQLCipher (`sqlcipher_flutter_libs`) dengan DEK otomatis di Android Keystore (`flutter_secure_storage`), `PRAGMA foreign_keys = ON`, dan `WAL mode`.
  - Pembuatan seluruh skema tabel v1 (13 tabel + view `v_account_balances`) dan seed kategori bawaan (*default categories*).
  - Setup Riverpod, GoRouter (`StatefulShellRoute.indexedStack` 5 tab: Home, Activity, Accounts, Insights, Settings), Theme (Light/Dark + `tabularFigures`), dan utilitas inti (`CurrencyFormatter`, `DateUtils`, `FinancialMath`).
- **Technical Tasks**:
  1. Inisialisasi proyek Flutter dan konfigurasi `AndroidManifest.xml` (`allowBackup="false"`, tanpa izin `INTERNET` pada release).
  2. Menambahkan baseline dependencies sesuai evaluasi di [03-architecture.md](file:///c:/Personal/wall/MyWallet/docs/03-architecture.md).
  3. Menulis 13 definisi tabel Drift, indeks, constraint, dan view `v_account_balances`, lalu verifikasi codegen `build_runner`.
  4. Membuat `DatabaseConnection` factory (SQLCipher di Android, `NativeDatabase.memory()` untuk test).
  5. Membangun `core/theme`, `core/utils`, `core/widgets` dasar (`AmountText`, `AmountInputField`, `AppCard`, `EmptyStateView`).
  6. Membangun shell 5 tab Bottom Navigation dengan placeholder screen.
- **Dependencies**: Tidak ada (fase awal).
- **Acceptance Criteria**:
  - Aplikasi dapat dibuild dan dijalankan di Android (API 26+) dalam Light & Dark mode.
  - File database lokal terbukti terenkripsi SQLCipher (tidak dapat dibuka sebagai SQLite plaintext).
  - Seluruh 13 tabel dan kategori bawaan berhasil terbentuk pada peluncuran pertama.
  - Navigasi 5 tab berfungsi mulus dengan state terjaga.
- **Output yang Diharapkan**: Fondasi aplikasi berjalan, database Drift terenkripsi siap pakai, dan kerangka test in-memory berfungsi.
- **Estimasi Kompleksitas**: **Sedang** (± 4–6 hari kerja).

---

### Phase 2: Core Financial Management *(Prioritas: P0)*

- **Tujuan**: Menghadirkan fungsionalitas inti pencatatan keuangan harian yang akurat: manajemen rekening, transaksi (Income, Expense, Transfer), kategori, filter, dan pencarian.
- **Fitur yang Dikerjakan**:
  - **Accounts & Wallets** (P0): CRUD rekening, Opening Balance, derived Current Balance, Account Detail + histori per rekening, aktif/nonaktif rekening, flag `include_in_net_worth`.
  - **Transaction Management** (P0): Tambah/Edit/Hapus transaksi (Income, Expense, Transfer + opsi biaya admin), riwayat transaksi berkelompok per tanggal, filter (rentang tanggal, kategori, rekening, jenis), pencarian teks, soft warning saldo negatif.
  - **Category Management** (P0): CRUD kategori custom & arsip kategori.
- **Technical Tasks**:
  1. Implementasi `AccountsDao`, `CategoriesDao`, `TransactionsDao`, mappers, dan repository implementations.
  2. Implementasi Domain Use Cases: `SaveTransactionUseCase`, `DeleteTransactionUseCase`, `ToggleAccountStatusUseCase` beserta unit test & integration test in-memory.
  3. Implementasi UI layar `Accounts`, `AccountDetail`, `AccountForm`, `Activity`, `TransactionForm`, `TransactionDetail`, `TransactionFilterSheet`, dan `Categories`.
  4. Integrasi reactive `StreamProvider` Riverpod agar setiap perubahan transaksi otomatis memperbarui saldo di semua tab.
- **Dependencies**: Phase 1 selesai.
- **Acceptance Criteria**:
  - Seluruh aturan bisnis transaksi (Income, Expense, Transfer, anti transfer ke rekening sama, update/delete transaksi lama) terverifikasi lewat unit & integration test.
  - Saldo rekening selalu identik dengan rumus `Opening + Income - Expense + Transfer In - Transfer Out`.
  - Filter kombinasi dan pencarian bekerja responsif pada dataset uji ribuan transaksi.
- **Output yang Diharapkan**: Aplikasi sudah fungsional untuk pencatatan transaksi harian dan manajemen multi-rekening secara offline.
- **Estimasi Kompleksitas**: **Tinggi** (± 7–10 hari kerja).

---

### Phase 3: Dashboard & Analytics *(Prioritas: P0 untuk Dashboard Inti, P1 untuk Analitik & Reports Lengkap)*

- **Tujuan**: Menyajikan visibilitas kondisi keuangan secara cepat di Dashboard (Home) serta analitik mendalam dan ekspor laporan di tab Insights.
- **Fitur yang Dikerjakan**:
  - **Dashboard Inti (P0)**: Kartu Total Net Worth & Total Account Balance, ringkasan Income / Expense / Monthly Cash Flow bulan berjalan, Expense Breakdown Donut Chart, Recent Transactions, Privacy Mode toggle.
  - **Dashboard Lanjutan (P1)**: Selector periode Harian/Bulanan/Tahunan, grafik Income vs Expense, kartu Budget Progress Highlight, mini-chart Net Worth History.
  - **Reports & Analytics (P1)**: Monthly Financial Report, Yearly Financial Report, Income & Expense Analysis dengan *drill-down*, Spending Trends (6–12 bulan), Savings Rate, Net Worth Trends, dan **CSV Report Export** via SAF.
- **Technical Tasks**:
  1. Menulis query agregasi terindeks di `TransactionsDao` untuk periode harian/bulanan/tahunan dan breakdown kategori.
  2. Implementasi `GetDashboardSummaryUseCase` dan `GenerateFinancialReportUseCase` + unit test edge cases (Income = 0, Expense > Income, MoM dari 0).
  3. Integrasi `fl_chart` untuk Donut Chart, Grouped Bar Chart, dan Line Chart dengan format sumbu Ringkas (`Rp 1,5 jt`) dan tooltip interaktif.
  4. Implementasi `CsvReportSerializer` + SAF export untuk transaksi dan laporan bulanan.
- **Dependencies**: Phase 2 selesai (bagian Budget Highlight & Net Worth Trends di P1 terhubung setelah Phase 4 selesai).
- **Acceptance Criteria**:
  - Seluruh metrik Dashboard & Reports tidak pernah memasukkan transaksi `transfer` ke dalam Income/Expense.
  - Grafik tetap terbaca rapi pada layar kecil (360dp) dalam Light maupun Dark mode, termasuk saat data kosong.
  - File CSV hasil ekspor terbuka dengan benar di Excel / Google Sheets tanpa kolom bergeser.
- **Output yang Diharapkan**: Dashboard eksekutif (Home) dan pusat analitik & laporan (Insights) yang akurat.
- **Estimasi Kompleksitas**: **Tinggi** (± 6–9 hari kerja; P0 inti ± 3 hari, P1 lengkap ± 4–6 hari).

---

### Phase 4: Financial Planning *(Prioritas: P1)*

- **Tujuan**: Melengkapi transformasi aplikasi menjadi *Personal Finance Management Dashboard* utuh melalui Budget Management, Assets & Liabilities (Net Worth penuh), Financial Goals, dan Recurring Transactions.
- **Fitur yang Dikerjakan**:
  - **Budget Management (P1)**: Monthly Overall Budget, Category Budget, Budget Progress, Overspending Indicator, Budget History, dan salin budget bulan lalu.
  - **Assets & Liabilities (P1)**: CRUD Assets non-likuid, Asset Valuation & Asset History (`asset_valuations`), CRUD Liabilities, Pembayaran Liabilitas sebagian/lunas (`liability_payments` + opsi transaksi rekening atomik), dan perekaman otomatis/manual `net_worth_snapshots`.
  - **Financial Goals (P1)**: CRUD Target Tabungan, pencatatan Kontribusi (`goal_contributions` + opsi transfer ke `linked_account_id`), Progress Tracking, dan Riwayat Pencapaian.
  - **Recurring Transactions (P1)**: CRUD jadwal transaksi berulang dan *startup catch-up engine* idempoten.
- **Technical Tasks**:
  1. Implementasi DAOs & Repositories untuk `budgets`, `assets`, `asset_valuations`, `liabilities`, `liability_payments`, `financial_goals`, `goal_contributions`, `net_worth_snapshots`, dan `recurring_transactions`.
  2. Implementasi Use Cases atomik: `CalculateBudgetProgressUseCase`, `CalculateNetWorthUseCase`, `UpdateAssetValuationUseCase`, `RecordLiabilityPaymentUseCase`, `RecordGoalContributionUseCase`, `CaptureNetWorthSnapshotUseCase`, dan `ProcessDueRecurringUseCase`.
  3. Implementasi layar UI untuk Budgets, Assets & Liabilities, Goals, dan Recurring Transactions serta menyambungkan highlight-nya ke Dashboard & Insights.
- **Dependencies**: Phase 2 & Phase 3 inti selesai.
- **Acceptance Criteria**:
  - Terbukti **0% double counting** antara Accounts, Assets, dan Financial Goals pada perhitungan Total Assets dan Net Worth.
  - Valuasi *backdated* tidak menimpa `current_value` terbaru.
  - Pembayaran pokok liabilitas dari rekening menghasilkan $\Delta \text{Net Worth} = 0$ (kas turun = utang turun), sedangkan porsi bunga menurunkan Net Worth.
  - Catch-up transaksi berulang aman dari duplikasi dan menangani tanggal 29/30/31 dengan benar.
- **Output yang Diharapkan**: Seluruh 7 modul fungsional utama (A–G) berjalan terintegrasi penuh.
- **Estimasi Kompleksitas**: **Tinggi** (± 9–12 hari kerja).

---

### Phase 5: Security & Data Protection *(Prioritas: P0 untuk Manual Backup/Restore Dasar, P1 untuk Security & Backup Lengkap)*

- **Tujuan**: Menjamin privasi akses aplikasi dan ketahanan data jangka panjang tanpa backend melalui autentikasi lokal, lifecycle locking, dan sistem backup/restore terenkripsi.
- **Fitur yang Dikerjakan**:
  - **Manual JSON Backup & Restore Dasar (P0 — dikerjakan lebih awal agar tersedia pada MVP)**: Export/Import JSON via Android SAF, validasi skema + checksum SHA-256, dan *atomic restore* dengan rollback.
  - **PIN Lock & Biometric Auth (P1)**: Setup/Ubah PIN 6 digit (PBKDF2-HMAC-SHA256 + salt), *brute-force cooldown*, integrasi Android BiometricPrompt (`local_auth`).
  - **App Lifecycle Locking & Screen Privacy (P1)**: Auto-lock saat kembali dari background dengan grace period terkonfigurasi, pengecualian SAF/Biometric dialog, dan `FLAG_SECURE`.
  - **Encrypted Backup & Automatic Local Backup (P1)**: Enkripsi file backup AES-256-GCM dengan passphrase pengguna, Automatic Local Backup berkala via SAF folder persisten + rotasi 5–7 file terbaru, dan Backup Payload Migrator.
- **Technical Tasks**:
  1. Implementasi `BackupJsonSerializer`, `BackupCryptoService` (AES-256-GCM + PBKDF2), `SafFileDatasource`, dan `RestoreBackupUseCase` (6-step validation pipeline + pre-restore safety snapshot).
  2. Implementasi `PinHasherService`, `SecureStorageDatasource`, `AppLockController`, GoRouter auth redirect guard, dan `WidgetsBindingObserver` lifecycle lock.
  3. Implementasi `LockScreen`, `PinSetupScreen`, `SecuritySettings`, dan `BackupRestoreScreen`.
  4. Konfigurasi `FLAG_SECURE` di `MainActivity.kt` Android (dapat di-toggle dari Flutter via MethodChannel ringan atau plugin stabil).
- **Dependencies**: Phase 1 & Phase 2 selesai untuk Backup dasar (P0); Phase 4 selesai untuk Backup penuh 13 tabel & Security lengkap (P1).
- **Acceptance Criteria**:
  - Seluruh skenario edge case backup/restore (`EC-07` s.d. `EC-11`) lulus automated test.
  - File backup terenkripsi tidak dapat dibaca tanpa passphrase yang benar dan menolak file yang diubah 1 byte.
  - Aplikasi terkunci otomatis setelah background timeout dan tidak menampilkan saldo pada Android App Switcher saat `FLAG_SECURE` aktif.
- **Output yang Diharapkan**: Sistem keamanan dan ketahanan data setara aplikasi finansial produksi.
- **Estimasi Kompleksitas**: **Sedang–Tinggi** (± 6–8 hari kerja; P0 manual backup ± 2–3 hari, P1 penuh ± 4–5 hari).

---

### Phase 6: Testing, Hardening, & Release *(Prioritas: P0 untuk Rilis MVP, P1 untuk Rilis v1.0)*

- **Tujuan**: Memverifikasi stabilitas menyeluruh, performa pada dataset besar, kesiapan migrasi database, serta menyiapkan build rilis Android (APK/AAB) yang siap dipakai harian.
- **Fitur & Kegiatan**:
  - Melengkapi seluruh cakupan Unit, Integration, Migration, dan Edge Case Testing sesuai [08-testing-strategy.md](file:///c:/Personal/wall/MyWallet/docs/08-testing-strategy.md).
  - Stress & performance test dengan dataset sintetis 10.000 transaksi pada perangkat Android nyata/emulator.
  - Audit UI/UX (Light/Dark mode, font scaling 1.3×, layar 360dp, empty/error states).
  - Audit keamanan rilis (cek `AndroidManifest.xml` final bebas `INTERNET`, `allowBackup="false"`, inspeksi file `.db` terenkripsi, obfuscation/R8 ProGuard rules untuk SQLCipher & `local_auth`).
  - Pembuatan signed release APK/AAB untuk instalasi pribadi.
- **Technical Tasks**:
  1. Menjalankan benchmark query & frame rendering Flutter DevTools.
  2. Menambahkan `drift_dev` schema snapshot v1 dan template migration test.
  3. Mengonfigurasi `proguard-rules.pro` agar R8 tidak menghapus class native SQLCipher / biometric.
  4. Eksekusi *User Acceptance Testing (UAT)* skenario penggunaan 1 bulan penuh.
- **Dependencies**: Phase 1–5 (atau Phase 1–3 + Backup P0 jika merilis MVP terlebih dahulu).
- **Acceptance Criteria**:
  - 100% test suite lulus, 0 error/warning `flutter analyze`, coverage domain ≥ 85%.
  - Startup < 1,5 detik dan agregasi 10.000 transaksi < 100 ms.
  - Release build APK berhasil diinstal, backup-uninstall-reinstall-restore berjalan 100% sukses tanpa kehilangan data.
- **Output yang Diharapkan**: Release APK/AAB stabil siap digunakan harian di perangkat Android pengguna.
- **Estimasi Kompleksitas**: **Sedang** (± 4–5 hari kerja).

---

### Ringkasan Matriks Prioritas Fitur (P0 / P1 / P2)

| Prioritas | Cakupan Fitur |
|---|---|
| **P0 (MVP)** | Fondasi Flutter + Drift + SQLCipher; CRUD Rekening & Saldo Derived; CRUD Transaksi (Income, Expense, Transfer + Biaya Admin); Filter & Pencarian Transaksi; CRUD Kategori; Dashboard Inti (Net Worth/Balance, Cash Flow Bulanan, Expense Breakdown, Recent Transactions); Light/Dark Mode; Manual JSON Backup & Restore tervalidasi via SAF. |
| **P1 (v1.0 Lengkap)** | Budget Management (Overall, Category, Progress, Overspending, History); Assets & Liabilities + Asset History + Liability Payments + Net Worth Snapshots; Financial Goals & Contributions; Recurring Transactions; Reports & Analytics (Monthly, Yearly, Spending Trends, Savings Rate, Net Worth Trends); CSV Export; PIN Lock + Biometric + Auto-Lock + `FLAG_SECURE`; Encrypted Backup (AES-256-GCM) + Automatic Local Backup; Privacy Mode. |
| **P2 (Lanjutan)** | Split Transactions (`transaction_splits` Schema v2); Custom Payday Cycle (siklus gajian selain tgl 1); Perbandingan Analitik Multi-Tahun; Multi-Currency opsional. |

---

## 16. MVP Scope

Agar aplikasi dapat segera dipakai secara nyata tanpa menunggu seluruh fitur perencanaan lanjutan selesai, **MVP Scope** dibatasi secara disiplin hanya pada fitur **P0**:

### Masuk dalam MVP (In-Scope)
1. Pengelolaan Rekening & Dompet (Bank, E-Wallet, Cash, Savings, Opening Balance, Derived Current Balance, Arsip).
2. Pencatatan & Riwayat Transaksi penuh (Income, Expense, Transfer, Edit, Hapus, Filter tanggal/kategori/rekening, Pencarian, Kategori custom & default).
3. Dashboard Ringkas (Total Account Balance / Net Worth awal, Income, Expense, Monthly Cash Flow, Expense Breakdown per kategori, Recent Transactions).
4. Keamanan penyimpanan lokal (Database SQLCipher terenkripsi sejak hari pertama) dan **Manual JSON Backup & Restore** via SAF agar data MVP aman saat upgrade atau ganti perangkat.
5. Dukungan Light Mode & Dark Mode serta format Rupiah integer yang konsisten.

### Ditunda ke Pasca-MVP (Out-of-Scope MVP → P1/P2)
- Budget Management (P1).
- Assets & Liabilities non-likuid + Net Worth Snapshots (P1).
- Financial Goals & Contributions (P1).
- Recurring Transactions (P1).
- Monthly/Yearly Detailed Reports, Spending Trends, & CSV Export (P1).
- PIN Lock UI, Biometric Auth, Auto-Lock, Encrypted Backup Passphrase, & Automatic Local Backup (P1 — **wajib ditambahkan sebelum pemakaian jangka panjang jika perangkat sering diakses orang lain**).
- Split Transaction & Custom Payday Cycle (P2).

> **Alasan Pemisahan MVP**: Skema database v1 sudah mencakup seluruh 13 tabel sejak Phase 1, sehingga penambahan modul P1 pada Phase 3–5 **tidak memerlukan perombakan database** dan data transaksi harian yang sudah dicatat sejak MVP tetap 100% utuh dan langsung terhubung ke Budget, Reports, dan Net Worth.

---

## 17. Acceptance Criteria (Master Checklist)

Aplikasi dinyatakan memenuhi spesifikasi produksi v1.0 apabila seluruh kriteria berikut terpenuhi:

1. **Akurasi Finansial**:
   - Seluruh nilai uang disimpan dan dihitung menggunakan 64-bit integer Rupiah (0 kasus *floating-point rounding error*).
   - Saldo setiap rekening selalu cocok 100% dengan riwayat transaksinya setelah operasi tambah, edit, hapus, transfer, dan restore.
   - Tidak ada *double counting* antara Accounts, Assets, dan Financial Goals; Transfer tidak pernah masuk ke Income/Expense.
2. **Kelengkapan Modul**:
   - Seluruh 7 modul utama (Dashboard, Transactions, Accounts, Budgets, Assets & Liabilities, Financial Goals, Reports & Analytics) berfungsi penuh tanpa koneksi internet.
3. **Keamanan & Privasi**:
   - File `.db` terenkripsi SQLCipher dengan kunci di Android Keystore; `allowBackup="false"`; tidak ada izin `INTERNET` pada release build.
   - PIN Lock, Biometric, brute-force cooldown, auto-lock background, dan `FLAG_SECURE` berjalan sesuai spesifikasi.
4. **Backup & Ketahanan Data**:
   - Siklus penuh **Export Backup (SAF) → Uninstall Aplikasi → Install Ulang → Restore Backup** mengembalikan 100% data dan angka finansial secara identik.
   - File backup korup, passphrase salah, atau skema tidak valid ditolak tanpa merusak data lokal eksisting.
5. **Kualitas Teknis & UX**:
   - Seluruh unit, integration, migration, dan edge case test lulus 100%; `flutter analyze` bersih.
   - Aplikasi responsif (< 1,5 detik cold start, < 100 ms agregasi 10.000 transaksi) dan nyaman dibaca di Light & Dark Mode.

---

## 18. Technical Risks & Recommendations

| ID | Risiko Teknis | Dampak | Probabilitas | Strategi Mitigasi & Rekomendasi |
|---|---|---|---|---|
| **RISK-01** | **Konflik Native Library `sqlite3_flutter_libs` vs `sqlcipher_flutter_libs`** | Tinggi (Crash saat runtime / DB gagal terbuka) | Sedang | Pastikan `sqlite3_flutter_libs` **tidak** terpasang langsung maupun sebagai transitive dependency yang konflik. Uji release build APK (dengan R8/shrinkResources aktif) pada perangkat fisik `arm64-v8a` sejak Phase 1. |
| **RISK-02** | **Kegagalan / Reset Android Keystore pada Beberapa Vendor ROM Android** | Tinggi (DEK tidak terbaca → DB tidak dapat dibuka) | Rendah–Sedang | Gunakan konfigurasi `flutter_secure_storage` yang teruji pada Android 8–15, nonaktifkan `android:allowBackup`, dan tangani `PlatformException` Keystore secara eksplisit dengan layar pemulihan dari Backup SAF (bukan crash diam-diam). |
| **RISK-03** | **Izin Persistable URI Android SAF Terputus Saat Update/Restart OS** | Sedang (Automatic Local Backup gagal menulis) | Sedang | Selalu cek validitas izin URI sebelum auto-backup; jika izin dicabut OS, tampilkan banner non-intrusif di Settings untuk memilih ulang folder SAF tanpa mengganggu operasional pencatatan harian. |
| **RISK-04** | **Penurunan Performa Query & Grafik Saat Transaksi Tumbuh > 20.000 Baris** | Sedang (Dashboard lambat / UI lag) | Rendah–Sedang | Terapkan seluruh composite & partial indexes yang dirancang di [04-database-design.md](file:///c:/Personal/wall/MyWallet/docs/04-database-design.md), gunakan pagination (`LIMIT/OFFSET` atau *keyset pagination*) pada tab Activity, dan jalankan `NativeDatabase.createInBackground` agar query SQLite berjalan di background isolate (tidak memblokir UI thread). |
| **RISK-05** | **Perubahan Skema Database Merusak Kompatibilitas Backup Lama** | Tinggi (User gagal restore backup lama) | Sedang | Jadikan penambahan `BackupMigrationStep` dan automated test restore-dari-fixture-v1 sebagai syarat wajib setiap kali `schemaVersion` Drift dinaikkan. |
| **RISK-06** | **Overengineering & Overhead `build_runner`** | Sedang (Development melambat & kode sulit dirawat) | Sedang | Batasi `build_runner` hanya untuk `drift_dev`. Hindari layer abstraksi kosong (*pass-through use cases*) dan hindari menumpuk generator yang tidak esensial. |
| **RISK-07** | **Ketidakkonsistenan Zona Waktu pada Tanggal Transaksi & Budget** | Sedang (Transaksi jam 00:30 WIB meleset ke bulan lalu di UTC) | Sedang | Patuhi aturan penyimpanan di [04-database-design.md](file:///c:/Personal/wall/MyWallet/docs/04-database-design.md): rentang filter harian/bulanan selalu dihitung dari batas waktu lokal (`DateTime(year, month, 1)` lokal dikonversi ke epoch ms UTC), sedangkan tanggal kalender murni disimpan sebagai `YYYY-MM-DD`. |

### Rekomendasi Eksekusi untuk Developer / AI Coding Agent
1. **Ikuti urutan fase secara disiplin**: Jangan melompat ke UI dashboard kompleks sebelum unit & integration test `AccountsDao`, `TransactionsDao`, dan `v_account_balances` lulus 100%.
2. **Aktifkan `NativeDatabase.createInBackground()`** di Drift sejak Phase 1 agar enkripsi SQLCipher dan agregasi tidak pernah memblokir *main UI isolate*.
3. **Sediakan seeder data dummy (khusus mode debug)** untuk menguji tampilan grafik, pagination 10.000 transaksi, dan performa sebelum rilis.
4. **Gunakan dokumen di folder `docs/` ini sebagai Single Source of Truth**: Setiap perubahan pada nama tabel, kolom, atau formula selama development wajib segera disinkronkan kembali ke dokumen perencanaan agar arsitektur tetap terjaga.
