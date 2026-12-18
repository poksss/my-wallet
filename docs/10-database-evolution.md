# 10. Database Evolution & Long-Term Maintainability

> **Prinsip Utama**: *Update aplikasi tidak boleh berarti menghapus data pengguna dan memulai kembali dari awal.*

Aplikasi **Personal Finance Dashboard** dirancang untuk menyimpan catatan keuangan pribadi selama bertahun-tahun pada perangkat lokal tanpa backend. Oleh karena itu, evolusi skema database harus bersifat **aman, inkremental, dapat diuji secara otomatis, dan tidak pernah merusak atau menghapus data historis pengguna**.

Dokumen ini menjadi pedoman baku bagi developer maupun AI coding agent untuk mengelola evolusi database SQLite + Drift (terenkripsi SQLCipher) dalam jangka panjang.

---

## 1. Database Schema Version History

Setiap perubahan struktur database wajib menaikkan `schemaVersion` pada `AppDatabase` secara berurutan (`1 → 2 → 3 → ...`) dan dicatat pada tabel riwayat di bawah ini.

| Schema Version | App Version Target | Status | Tanggal | Ringkasan Struktur & Perubahan |
|---|---|---|---|---|
| **v1** | `1.0.0` (MVP & Full v1.0) | **Baseline Aktif (Planned)** | 2026-12-18 | Skema awal lengkap: **13 tabel** (`accounts`, `categories`, `transactions`, `budgets`, `recurring_transactions`, `assets`, `asset_valuations`, `liabilities`, `liability_payments`, `financial_goals`, `goal_contributions`, `net_worth_snapshots`, `app_settings`), **1 SQL View** (`v_account_balances`), seluruh *check constraints*, *partial unique indexes*, dan seed kategori bawaan. Lihat detail pada [04-database-design.md](file:///c:/Personal/wall/MyWallet/docs/04-database-design.md). |
| *v2 (Contoh Planned)* | *Pasca v1.0 (P2)* | *Belum Diimplementasi* | *TBD* | *Kandidat: penambahan kolom `is_split` pada `transactions` + tabel `transaction_splits` (Split Transaction) atau `transaction_attachments`.* |

### Konvensi Pencatatan Versi
- **Satu perubahan rilis produksi = minimal satu kenaikan integer `schemaVersion`**.
- **Dilarang mengubah skema versi yang sudah dirilis ke pengguna secara diam-diam** (*in-place schema edit*). Setelah v1 dipakai oleh data nyata, setiap perubahan tabel, indeks, constraint, atau SQL view wajib menjadi **v2**.
- Setiap versi skema wajib memiliki file *schema snapshot* JSON yang dihasilkan oleh `drift_dev schema dump` dan disimpan secara permanen di repository (misal `drift_schemas/drift_schema_v1.json`, `drift_schema_v2.json`, dst.) sebagai acuan *automated migration testing*.

---

## 2. Migration History

Tabel berikut mencatat setiap langkah migrasi beserta tingkat risikonya dan kebutuhan *pre-migration safety backup*.

| Dari → Ke | Jenis Operasi | Risiko Data | Pre-Migration Safety Backup | Ringkasan Langkah Migrasi & Validasi | Status |
|---|---|---|---|---|---|
| **0 → 1** | Initial `onCreate` | Rendah | Tidak perlu (DB baru) | Membuat 13 tabel, indeks, constraint, view `v_account_balances`, serta menyisipkan kategori default & `app_settings` awal. | **Baseline v1** |

### Template Entri Migration History (Wajib Diisi untuk v2 dan Seterusnya)
Setiap kali migrasi baru dibuat (`vN → v(N+1)`), developer wajib menambahkan entri pada tabel di atas dan melengkapi catatan ringkas:
- **Alasan perubahan**: Fitur atau kebutuhan bisnis pemicu migrasi.
- **Operasi DDL/DML**: Daftar `addColumn`, `createTable`, `createIndex`, `alterTable` (table rebuild), atau *backfill* data.
- **Dampak pada View / Trigger**: Apakah `v_account_balances` perlu di-recreate.
- **Dampak pada Backup JSON**: Penambahan `BackupMigrationStep(fromVersion: N, toVersion: N+1)` agar file backup versi lama tetap dapat di-restore.
- **Bukti Pengujian**: Nama file test pada `test/migration/migration_vN_to_vM_test.dart`.

---

## 3. Migration Strategy (Drift + SQLite + SQLCipher)

### 3.1 Prinsip Teknis Migrasi Wajib

1. **Drift `stepByStep` Incremental Migration**:
   - Gunakan `MigrationStrategy` dengan `onUpgrade: stepByStep(...)` yang digenerate oleh `drift_dev make-migrations`.
   - Migrasi **selalu dieksekusi berantai secara inkremental** (`v1 → v2 → v3 → v4`). Apabila pengguna memperbarui aplikasi langsung dari `v1` ke `v4` (melewati `v2` dan `v3`), Drift secara otomatis menjalankan langkah `1→2`, lalu `2→3`, lalu `3→4` secara berurutan.
2. **Larangan Menghapus / Membuat Ulang Database**:
   - **Dilarang keras** menggunakan strategi destruktif (menghapus file `.db`, `DROP TABLE` tanpa preservasi data, atau fallback `deleteAllTablesAndRecreate`) pada kode produksi saat terjadi update versi aplikasi.
3. **Strategi Additive-First (Aman & Non-Destruktif)**:
   - Prioritaskan perubahan bersifat **aditif**:
     - Menambah tabel baru (`m.createTable(...)`).
     - Menambah kolom baru yang **nullable** atau memiliki **`DEFAULT` value eksplisit** (`m.addColumn(...)`).
     - Menambah indeks baru (`m.createIndex(...)`).
   - Perubahan aditif tidak menyentuh baris data eksisting sehingga memiliki risiko kegagalan paling rendah.
4. **Prosedur Table Rebuild untuk Perubahan Non-Aditif**:
   - SQLite memiliki keterbatasan `ALTER TABLE` (misal mengubah `CHECK` constraint, mengubah tipe kolom, menambah/mengubah `FOREIGN KEY`, atau menghapus kolom yang berelasi).
   - Gunakan `m.alterTable(TableMigration(...))` milik Drift yang menerapkan pola standar SQLite **12-step safe table rebuild** (buat tabel temporer → salin seluruh data lama → hapus tabel lama → rename tabel temporer → buat ulang indeks & view).
   - **Wajib menonaktifkan dan memverifikasi Foreign Keys secara aman saat table rebuild**:
     1. Eksekusi `PRAGMA foreign_keys = OFF;` sebelum rebuild (di luar transaksi sesuai ketentuan SQLite).
     2. Jalankan table rebuild + migrasi data di dalam **satu SQLite transaction** atomik.
     3. Sebelum commit, jalankan `PRAGMA foreign_key_check;` — jika mengembalikan satu pun baris pelanggaran, batalkan transaksi (*rollback*).
     4. Aktifkan kembali `PRAGMA foreign_keys = ON;` pada akhir proses dan pada setiap `beforeOpen`.
5. **Pemeliharaan SQL View (`v_account_balances`)**:
   - Jika migrasi melakukan *table rebuild* pada `accounts` atau `transactions`, pastikan `v_account_balances` di-drop sebelum rebuild dan dibuat ulang (*recreate*) di akhir langkah migrasi agar definisi view tidak menunjuk ke tabel sementara/usang.
6. **Eksekusi Bersamaan dengan SQLCipher & WAL**:
   - Pada `beforeOpen`: urutan eksekusi wajib adalah (1) `PRAGMA key = '<DEK>';`, (2) `PRAGMA journal_mode = WAL;`, (3) `PRAGMA foreign_keys = ON;`, baru kemudian Drift menjalankan `onUpgrade` apabila `user_version < schemaVersion`.
   - Sebelum membuat salinan *pre-migration safety backup* (lihat Bagian 5), lakukan **`PRAGMA wal_checkpoint(TRUNCATE);`** agar seluruh transaksi tertunda di file `-wal` tergabung sempurna ke file `.db` utama.

### 3.2 Alur Eksekusi Migrasi Saat Aplikasi Dibuka

```mermaid
flowchart TD
    START["App Launch & Buka Koneksi SQLCipher"] --> CHECK_VER{"DB user_version < App schemaVersion?"}
    CHECK_VER -->|"Tidak (Versi Sama)"| READY["PRAGMA foreign_keys = ON -> Aplikasi Siap"]
    CHECK_VER -->|"DB Lebih Baru (Downgrade)"| BLOCK["Tolak Buka DB & Tampilkan Pesan Update Aplikasi"]
    CHECK_VER -->|"Ya (Perlu Upgrade)"| RISK{"Ada langkah migrasi berisiko (Table Rebuild / Data Transform)?"}
    RISK -->|"Ya"| SAFE_BKP["Checkpoint WAL + Buat Pre-Migration Safety Backup (Encrypted Copy)"]
    RISK -->|"Tidak (Additive Murni)"| RUN_MIG["Jalankan Drift stepByStep (vOld -> ... -> vNew)"]
    SAFE_BKP --> RUN_MIG
    RUN_MIG --> FK_CHK["Verifikasi PRAGMA foreign_key_check & Integritas View"]
    FK_CHK -->|"Sukses (0 Error)"| CLEAN["Update user_version, Hapus Safety Backup Temporer (atau arsip singkat)"]
    CLEAN --> READY
    FK_CHK -->|"Gagal / Exception"| ROLLBACK["Rollback Transaksi SQLite + Pulihkan dari Safety Backup jika perlu"]
    ROLLBACK --> RECOVERY_UI["Tampilkan Layar Recovery (Coba Lagi / Ekspor Log / Restore Backup SAF)"]
```

### 3.3 Workflow Standar Setiap Perubahan Skema (Checklist Developer / AI Agent)

Setiap kali fitur baru membutuhkan perubahan database, ikuti urutan wajib berikut:
1. Perbarui dokumentasi skema di [04-database-design.md](file:///c:/Personal/wall/MyWallet/docs/04-database-design.md) dan catat versi baru pada dokumen ini.
2. Ubah definisi tabel Drift pada `lib/core/database/tables/` dan naikkan `schemaVersion` sebesar `+1`.
3. Jalankan `dart run drift_dev schema dump` untuk menyimpan snapshot skema versi baru ke `drift_schemas/`.
4. Jalankan `dart run drift_dev make-migrations` untuk memperbarui helper migrasi bertahap.
5. Implementasikan logika migrasi inkremental (`fromNToM`) termasuk transformasi data atau `TableMigration` bila diperlukan.
6. Tambahkan `BackupMigrationStep(fromVersion: N, toVersion: M)` pada modul Backup/Restore agar file backup JSON versi lama tetap kompatibel.
7. Tulis dan jalankan **Migration Integration Test** (lihat Bagian 6) untuk `v(N) → v(N+1)` dan `v1 → v(N+1)`.
8. Pastikan seluruh test suite lulus 100% sebelum merge.

---

## 4. Data Compatibility Rules

Aturan kompatibilitas berikut menjamin bahwa data historis tetap bermakna, konsisten, dan dapat dibaca lintas versi aplikasi maupun lintas file backup JSON.

### 4.1 Aturan Perubahan Struktur Tabel & Kolom

| Jenis Perubahan | Aturan Wajib | Contoh Benar | Contoh Dilarang |
|---|---|---|---|
| **Tambah Kolom Baru** | Wajib `nullable` atau memiliki `DEFAULT` value yang valid secara bisnis untuk seluruh baris lama. | `ALTER TABLE transactions ADD COLUMN is_split INTEGER NOT NULL DEFAULT 0;` | Menambah kolom `NOT NULL` tanpa nilai default pada tabel berisi data lama. |
| **Ubah Makna / Rename Kolom** | Jangan langsung menghapus kolom lama tanpa menyalin nilainya. Gunakan `TableMigration` untuk menyalin nilai lama ke kolom baru dalam satu transaksi. | Salin `old_col` → `new_col` lalu verifikasi jumlah baris tetap sama. | Menghapus kolom lama dan membuat kolom kosong baru. |
| **Hapus Kolom (Deprecate First)** | Terapkan pendekatan dua langkah (*deprecate* dulu di 1 versi jika memungkinkan, baru *drop* pada migrasi berikutnya setelah dipastikan tidak dipakai dan sudah terbackup). | Berhenti menulis/membaca kolom lama di v2, bersihkan di v3. | Menghapus kolom yang masih menyimpan histori nominal/tanggal penting. |
| **Tambah Nilai Enum (`TEXT`)** | Nilai enum baru harus selalu kompatibel ke belakang; parser Dart wajib memiliki penanganan aman (*defensive parsing* / fallback) untuk nilai yang tidak terduga. | Menambah `'investment'` pada `accounts.type` tanpa mengubah `'bank'`, `'ewallet'`, `'cash'`, `'savings'`. | Mengganti string `'ewallet'` menjadi `'e_wallet'` tanpa migrasi `UPDATE` seluruh baris + update `BackupMigrationStep`. |
| **Nominal Uang (`INTEGER`)** | Seluruh nilai Rupiah eksisting tetap dalam satuan integer penuh (`minor_unit_exponent = 0`). Apabila kelak mendukung multi-mata uang, data IDR lama **tidak boleh** dikalikan atau diubah skalanya secara sembarangan tanpa metadata mata uang per rekening. | Menambahkan kolom `currency_code DEFAULT 'IDR'` yang secara eksplisit menyatakan skala 0 untuk IDR. | Mengubah tipe kolom `amount` dari `INTEGER` menjadi `REAL` (`double`). |
| **Format Tanggal** | Pertahankan konsistensi: timestamp event = epoch ms UTC (`INTEGER`), tanggal kalender murni = ISO `YYYY-MM-DD` (`TEXT`). | Semua tabel baru mengikuti konvensi yang sama. | Mencampur format tanggal lokal (`DD/MM/YYYY`) ke dalam kolom SQLite. |
| **Preferensi (`app_settings`)** | Key lama tidak boleh mengubah format JSON value secara tidak kompatibel tanpa migrasi parser; jika format berubah drastis, buat key baru atau migrasi nilai di `onUpgrade`. | Tambah key `'auto_backup_retention_count'` dengan fallback default `5` di kode. | Mengubah value `'auto_lock_seconds'` dari `'30'` menjadi objek JSON tanpa migrasi nilai lama. |

### 4.2 Kompatibilitas Database & Backup JSON (Forward vs Backward)

1. **Backward Compatibility (Wajib — Versi Baru Membaca Data Lama)**:
   - Aplikasi versi `vN` **wajib** mampu:
     - Meng-upgrade database lokal dari versi `v1 .. v(N-1)` ke `vN` tanpa kehilangan data.
     - Me-restore file backup JSON yang diekspor dari `db_schema_version = 1 .. (N-1)` melalui rantai `BackupMigrationStep` bertahap.
2. **Forward Compatibility Guard (Pengaman Versi Lebih Baru)**:
   - Aplikasi versi lama (`v1`) **dilarang** memaksa membuka database atau file backup dari versi lebih baru (`v2`). Sistem wajib mendeteksi `db_version > app_schema_version` dan menampilkan pesan ramah agar pengguna memperbarui aplikasi (mencegah korupsi skema).

---

## 5. Backup & Recovery Procedures (Khusus Evolusi Database)

Bagian ini melengkapi strategi backup umum pada [07-security-and-backup.md](file:///c:/Personal/wall/MyWallet/docs/07-security-and-backup.md) dengan fokus khusus pada **perlindungan saat migrasi database berlangsung**.

### 5.1 Pre-Migration Automated Safety Backup
Sebelum menjalankan migrasi yang mengandung risiko perubahan atau penghapusan struktur data (*table rebuild*, transformasi kolom nominal/relasi, atau penghapusan kolom):
1. **Trigger Otomatis**: Sistem memeriksa apakah rentang versi (`fromVersion → toVersion`) mengandung langkah bertanda `requiresPreMigrationBackup = true`.
2. **Eksekusi Checkpoint & Copy**:
   - Tutup query aktif dan jalankan `PRAGMA wal_checkpoint(TRUNCATE);`.
   - Salin file database terenkripsi (`mywallet_encrypted.db`) ke direktori internal sementara `pre_migration_backups/mywallet_v<fromVersion>_<timestamp>.db.bak` (tetap dalam keadaan terenkripsi SQLCipher dengan DEK yang sama — **tidak pernah** menulis salinan plaintext ke disk).
   - Verifikasi integritas ukuran file salinan (`copy.length == original.length && copy.length > 0`).
3. **Retensi Pasca-Migrasi**:
   - Jika migrasi sukses + `PRAGMA foreign_key_check` lulus + uji buka awal berhasil: pertahankan file `.db.bak` selama 1 sesi stabil (atau hingga aplikasi berhasil dibuka kembali dengan normal), lalu bersihkan otomatis agar tidak memboroskan storage perangkat.
4. **Rekomendasi Sebelum Major Update**:
   - Untuk update besar yang memperkenalkan perubahan skema signifikan, catatan rilis dan banner pada Settings menganjurkan pengguna melakukan **Manual Backup JSON ke SAF** terlebih dahulu sebagai jaring pengaman ganda di luar sandbox aplikasi.

### 5.2 Prosedur Recovery Apabila Migrasi Gagal

| Tingkat Kegagalan | Kondisi | Prosedur Pemulihan |
|---|---|---|
| **Level 1: Gagal di Dalam Transaksi Migrasi** | Exception terjadi saat `onUpgrade` (misal constraint violation atau bug transformasi data). | SQLite otomatis melakukan **`ROLLBACK` transaksi**. Database tetap berada pada `schemaVersion` lama dengan data utuh. Aplikasi menangkap error, mencatat log diagnostik lokal (tanpa data finansial sensitif), dan menampilkan **Layar Migration Recovery** (opsi: Coba Lagi / Ekspor Backup Darurat dari DB lama). |
| **Level 2: Crash / Mati Daya Saat Table Rebuild** | File `.db` berada dalam status tidak konsisten atau gagal `PRAGMA integrity_check`. | Saat aplikasi dibuka kembali dan mendeteksi keberadaan `pre_migration_backups/mywallet_v<old>.db.bak` yang valid, aplikasi menawarkan **Pemulihan Otomatis ke Snapshot Pre-Migration** (mengganti file korup secara atomik dengan `rename`) dan mengekspor JSON backup darurat sebelum mencoba migrasi ulang. |
| **Level 3: Database Korup Total & Tidak Ada Snapshot Internal** | Kerusakan storage fisik atau korupsi berat pada file `.db`. | Aplikasi menampilkan **Database Recovery Mode**: mengizinkan pengguna melakukan *reset database bersih* (schema terbaru) lalu langsung memandu alur **Restore dari File Backup SAF** (manual atau Automatic Local Backup terakhir). |

---

## 6. Migration Testing Strategy

Setiap kenaikan `schemaVersion` **wajib** memiliki *automated integration test* di folder `test/migration/` menggunakan `drift_dev` **`SchemaVerifier`** (menjalankan migrasi nyata di atas database SQLite in-memory yang dibuat langsung dari *schema snapshot* versi sebelumnya).

### 6.1 Matriks Pengujian Wajib untuk Setiap Migrasi (`vN → v(N+1)`)

| No | Aspek yang Diuji | Cara Verifikasi Konkret dalam Integration Test |
|---|---|---|
| **1** | **Upgrade Versi Berhasil** | Inisialisasi DB dari snapshot `vN` (`verifier.startAt(N)`), isi data fixture realistis di seluruh tabel terkait, lalu jalankan `verifier.migrateAndValidate(db, N + 1)`. Verifikasi `PRAGMA user_version == N + 1` dan skema akhir identik 100% dengan snapshot `v(N + 1)`. |
| **2** | **Data Transaksi Lama Tetap Tersedia** | Sebelum migrasi, simpan daftar ID, nominal, tanggal, tipe, dan catatan dari transaksi `income`, `expense`, dan `transfer` (termasuk data ekstrem: nominal miliaran, catatan kosong/karakter khusus). Setelah migrasi, verifikasi `COUNT(*)` dan isi seluruh field transaksi lama **100% identik**. |
| **3** | **Account Balance Tetap Akurat** | Hitung dan simpan map `{account_id: current_balance}` dari `v_account_balances` **sebelum** migrasi. Setelah migrasi selesai, query ulang `v_account_balances` dan pastikan saldo setiap rekening (termasuk rekening nonaktif & saldo negatif) **100% sama persis hingga Rupiah terakhir**. |
| **4** | **Relasi Antar Tabel Tidak Rusak** | Eksekusi `PRAGMA foreign_key_check;` pasca-migrasi dan assert hasilnya **kosong (0 pelanggaran)**. Verifikasi join antara `transactions ↔ accounts/categories`, `budgets ↔ categories`, `asset_valuations ↔ assets`, `liability_payments ↔ liabilities/transactions`, dan `goal_contributions ↔ financial_goals/transactions` tetap utuh. |
| **5** | **Data Baru Memiliki Nilai Default yang Benar** | Periksa seluruh baris lama pada tabel yang menerima kolom baru: pastikan kolom baru berisi nilai default yang ditetapkan (misal `is_split == 0`, `currency_code == 'IDR'`, atau `NULL` untuk kolom opsional). Uji juga insert baris baru pasca-migrasi dengan memanfaatkan nilai baru tersebut. |
| **6** | **Tidak Ada Duplikasi Data** | Assert jumlah baris (*row count*) tiap tabel sebelum vs sesudah migrasi tidak bertambah secara tak terduga (termasuk memastikan seed kategori bawaan tidak ter-insert ulang dua kali dan seluruh `UNIQUE` / *partial unique indexes* tetap aktif mencegah duplikasi). |
| **7** | **Aplikasi Dapat Dibuka & Beroperasi Penuh Pasca-Migrasi** | Jalankan seluruh query kritis DAO (`watchAccountsWithBalances()`, `watchRecentTransactions()`, `getDashboardSummary()`, `calculateNetWorth()`, `getBudgetProgress()`) serta lakukan 1 siklus CRUD baru (Insert + Update + Delete transaksi) di atas database hasil migrasi untuk memastikan tidak ada *runtime SQL error* atau *missing column/view*. |

### 6.2 Pengujian Multi-Hop & Cross-Version Backup
Selain menguji `v(N) → v(N+1)`:
- **Multi-Hop Migration Test**: Wajib menguji upgrade langsung dari **`v1 → v(Latest)`** (misal `v1 → v4`) menggunakan dataset fixture `v1` untuk memastikan pengguna yang jarang memperbarui aplikasi tetap aman.
- **Legacy JSON Backup Restore Test**: Simpan file fixture `test/fixtures/backup_v1_valid.json` secara permanen. Pada setiap versi skema baru, jalankan test restore dari fixture `v1` ke database `v(Latest)` dan verifikasi seluruh data + saldo tetap akurat.

---

## 7. Long-Term Database Design Evaluation (Kesiapan Fitur Masa Depan)

Evaluasi berikut memeriksa apakah rancangan **Schema v1** ([04-database-design.md](file:///c:/Personal/wall/MyWallet/docs/04-database-design.md)) sudah cukup bersih dan fleksibel untuk mengakomodasi 8 kebutuhan pengembangan jangka panjang **tanpa mengimplementasikannya sekarang** (menghindari *overengineering* pada MVP/v1.0).

| Fitur Masa Depan | Kesiapan Skema v1 Saat Ini | Evaluasi & Jalur Evolusi Inkremental (Tanpa Breaking Redesign) |
|---|---|---|
| **1. Transaction Attachments** *(Foto struk, invoice PDF)* | **Sangat Siap (100% Additive)** | **Rekomendasi desain**: Jangan menyimpan file gambar/PDF sebagai `BLOB` di dalam SQLite (akan membengkakkan ukuran DB, memperlambat SQLCipher page encryption, dan memperberat backup JSON). Cukup tambahkan tabel baru `transaction_attachments(id, transaction_id FK ON DELETE CASCADE, file_name, relative_path, mime_type, file_size_bytes, sha256_hash, created_at)` pada migrasi masa depan, sedangkan file biner disimpan terenkripsi di direktori lokal terpisah. Tabel `transactions` v1 (dengan UUID PK) sudah siap 100% tanpa ubahan kolom. |
| **2. Multiple Currencies** *(USD, SGD, JPY, selain IDR)* | **Siap dengan Jalur Migrasi Terencana** | **Evaluasi jujur terhadap `ASM-01`**: Pada v1 seluruh nominal adalah integer Rupiah (`IDR`, 0 desimal). Untuk berevolusi ke multi-currency tanpa merusak data IDR lama:<br>1) Tambah `currency_code TEXT NOT NULL DEFAULT 'IDR'` pada `accounts`, `assets`, `liabilities`, `financial_goals`, `budgets`.<br>2) Tambah tabel `currencies(code PK, symbol, minor_unit_exponent)` (IDR = `0`, USD = `2`, JPY = `0`) sehingga data IDR lama **tidak perlu dikonversi skalanya**.<br>3) Tambah kolom opsional pada `transactions`: `to_amount INTEGER` (untuk transfer lintas mata uang, misal IDR → USD), `exchange_rate_scaled INTEGER`, dan `base_currency_amount INTEGER` untuk agregasi Net Worth dalam *base currency* (`app_settings.currency_code`).<br>4) Tambah tabel `exchange_rates(base_currency, quote_currency, rate_date, rate_scaled)`.<br>Karena `app_settings` sudah menyiapkan key `'currency_code'` (default `'IDR'`) dan setiap entitas keuangan sudah terikat ke `account_id`, jalur evolusi ini sepenuhnya *additive* dan tidak merusak transaksi IDR lama. |
| **3. Advanced Asset Tracking** *(Beli/jual parsial, cost basis, dividen, depresiasi)* | **Siap (Additive di atas `assets` & `asset_valuations`)** | v1 sudah memisahkan master aset (`assets`) dari riwayat valuasi (`asset_valuations`) dan sudah menyediakan `quantity` & `unit_label`. Di masa depan, fitur beli/jual parsial atau *average cost basis* dapat ditambahkan melalui tabel anak `asset_transactions(id, asset_id FK, transaction_id FK nullable, action ['buy','sell','dividend','fee'], quantity_delta, price_per_unit, total_amount, executed_at)` tanpa mengubah riwayat `asset_valuations` yang sudah ada. |
| **4. Investment Portfolio** *(Ticker saham/reksa dana, kelas aset, target alokasi, rebalancing)* | **Siap (Ekstensi Opsional di atas `assets`)** | Tabel `assets` v1 sudah memiliki `category` (`gold`, `stock`, `mutual_fund`, `crypto`, dst.) dan `purchase_value` vs `current_value`. Untuk fitur portofolio lanjutan, cukup tambahkan kolom opsional (`ticker_symbol`, `broker_name`, `asset_class`) pada `assets` serta tabel baru `portfolio_allocation_targets(id, asset_class, target_percent_bps)` untuk analisis *rebalancing*. |
| **5. Financial Analytics** *(Forecasting, deteksi anomali, agregasi super cepat > 100k transaksi)* | **Sangat Siap** | Struktur `transactions` yang ternormalisasi dengan indeks `(type, transaction_date, category_id)` dan `net_worth_snapshots` sudah ideal sebagai *analytical source*. Jika di masa depan dataset melampaui ratusan ribu baris atau butuh *cash flow forecasting*, tabel cache turunan seperti `monthly_analytics_cache` dapat ditambahkan sebagai tabel *rebuildable* tanpa mengubah satu pun tabel transaksi inti. |
| **6. Recurring Transactions** *(Aturan jadwal kompleks, skip/postpone, histori eksekusi)* | **Sudah Dimodelkan di v1 & Mudah Diperluas** | v1 sudah memiliki `recurring_transactions` dan FK `transactions.recurring_id`. Pengembangan lanjutan (seperti *RRULE* / "hari kerja terakhir", penundaan satu kali, atau log jadwal yang di-skip) dapat ditambahkan secara aditif melalui kolom opsional `recurrence_rule TEXT NULL` pada `recurring_transactions` dan tabel `recurring_occurrences(id, recurring_id FK, scheduled_date, status ['pending','posted','skipped'], transaction_id FK)`. |
| **7. Financial Goals** *(Auto-allocation rule, milestone, target terhubung ke aset investasi)* | **Sudah Dimodelkan di v1 & Mudah Diperluas** | v1 sudah memisahkan `financial_goals` dan `goal_contributions` serta memiliki `linked_account_id`. Di masa depan dapat ditambahkan secara aditif: kolom `linked_asset_id TEXT NULL FK -> assets(id)` (jika target ditabung dalam bentuk emas/reksa dana), `priority INTEGER DEFAULT 0`, serta tabel `goal_milestones(id, goal_id FK, label, target_amount, reached_at)`. |
| **8. Advanced Reporting** *(Tags multi-dimensi, Custom Payday Cycle, Saved Reports)* | **Sangat Siap (100% Additive)** | • **Multi-Tags** (misal tag `#LiburanBali`, `#Reimburse` lintas kategori): tambahkan tabel `tags(id, name, color_hex)` dan tabel pivot `transaction_tags(transaction_id FK, tag_id FK)` tanpa menyentuh kolom `transactions.category_id`.<br>• **Custom Payday Cycle** (misal gajian tanggal 25): simpan preferensi `budget_cycle_start_day` di `app_settings` dan sesuaikan perhitungan batas `[start, end)` pada lapisan Domain/Query (tidak perlu mengubah data transaksi karena `transaction_date` tersimpan presisi hingga milidetik).<br>• **Saved Custom Reports**: tambahkan tabel `saved_reports(id, name, filter_json, chart_type, created_at)`. |

### Catatan Verifikasi Desain Saat Ini
Hasil evaluasi terhadap seluruh 8 area di atas menyimpulkan bahwa **Schema v1 tidak memiliki keputusan buntu (*dead-end design*)**:
- Penggunaan **UUID v7** sebagai PK di seluruh tabel bisnis memudahkan penambahan tabel relasi anak/pivot di masa depan.
- Pemisahan tegas antara `accounts` (likuid), `assets` (non-likuid), `liabilities`, dan `financial_goals` mencegah korupsi semantik saat fitur portofolio investasi dan multi-currency ditambahkan kelak.
- Penyimpanan `transaction_date` dalam UTC epoch ms dan tanggal kalender dalam `YYYY-MM-DD` membuat fitur *Custom Payday Cycle* dan analitik lintas zona waktu dapat diimplementasikan tanpa migrasi ulang data tanggal lama.
