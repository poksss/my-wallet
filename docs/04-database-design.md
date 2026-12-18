# 8–9. Database Design (SQLite + Drift) & Entity Relationship Diagram

Dokumen ini merancang skema basis data relasional lokal menggunakan **SQLite + Drift** (dengan dukungan enkripsi SQLCipher), meliputi konvensi tipe data, spesifikasi lengkap seluruh tabel, indeks, constraint, strategi integritas & migrasi, serta **Entity Relationship Diagram (ERD)**.

---

## 8. Database Schema

### 8.1 Konvensi & Prinsip Desain Database

1. **Penyimpanan Nominal Uang (Rupiah / IDR)**:
   - Seluruh kolom uang menggunakan **`INTEGER`** (SQLite 64-bit signed integer / Dart `Int64`/`int`).
   - Disimpan dalam satuan **Rupiah penuh** (contoh: `Rp 250.000` disimpan sebagai `250000`).
   - **Dilarang keras** menggunakan tipe `REAL` / `double` untuk menyimpan atau menjumlahkan uang guna mencegah *floating-point precision error*.
2. **Primary Key (`id`)**:
   - Seluruh entitas bisnis menggunakan `TEXT` berisi **UUID v7** (atau UUID v4) agar portabel saat *backup/restore* JSON dan bebas konflik *auto-increment sequence*.
   - Pengecualian: `app_settings` menggunakan `key TEXT PRIMARY KEY` (pola *key-value* bertipe).
3. **Representasi Tanggal & Waktu**:
   - **Timestamp Event** (`transaction_date`, `created_at`, `updated_at`, `completed_at`, `last_run_at`): `INTEGER` berupa **Unix epoch milliseconds UTC**. Optimal untuk *range query* (`BETWEEN`) dan sorting.
   - **Tanggal Kalender Murni** (`snapshot_date`, `target_date`, `valuation_date`, `payment_date`, `due_date`, `start_date`, `end_date`, `next_run_date`): `TEXT` format ISO-8601 **`YYYY-MM-DD`**. Aman dari pergeseran tanggal lintas zona waktu dan tetap mendukung perbandingan urutan (`>=`, `<=`, `ORDER BY`).
   - **Periode Bulan Budget**: `year INTEGER` + `month INTEGER` (`1..12`) agar query dan *unique constraint* deterministik.
4. **Boolean**:
   - Menggunakan `INTEGER` dengan nilai `0` (`false`) atau `1` (`true`) + `CHECK (col IN (0, 1))` (dipetakan otomatis oleh `BoolColumn` di Drift).
5. **Referential Integrity**:
   - Wajib mengeksekusi `PRAGMA foreign_keys = ON;` pada setiap pembukaan koneksi database (`beforeOpen` callback di Drift).
   - Menggunakan kebijakan `ON DELETE RESTRICT` pada entitas induk yang memiliki histori finansial (`accounts`, `categories`) agar data transaksi tidak pernah terhapus secara tidak sengaja; penonaktifan dilakukan via kolom `is_active = 0`.
6. **Derived Balance vs Stored Balance**:
   - Tabel `accounts` **tidak menyimpan** kolom redundant `current_balance`. Saldo rekening dihitung secara deterministik melalui **SQL View / Query terindeks** (`account_balances_view`) dari `opening_balance` + agregasi `transactions`.
   - Alasan: Untuk skala *single-user* (hingga 50.000+ transaksi), agregasi SQLite terindeks dieksekusi dalam < 10 ms dan menjamin **0% risiko saldo tidak sinkron (*balance drift*)** saat transaksi lama diedit, dihapus, atau saat *restore*.

---

### 8.2 Evaluasi Kelengkapan Tabel (11 Tabel Inti + Evaluasi Tambahan)

Selain 11 tabel inti yang ditetapkan, analisis kebutuhan fungsional mengidentifikasi kebutuhan berikut:

| Tabel Tambahan | Status | Alasan Teknis |
|---|---|---|
| `asset_valuations` | **Wajib (Masuk Schema v1)** | Modul E mensyaratkan **Asset History** dan penanganan **perubahan nilai aset**. Menyimpan hanya `current_value` pada tabel `assets` akan menimpa riwayat harga/valuasi masa lalu. |
| `liability_payments` | **Wajib (Masuk Schema v1)** | Modul E & Business Logic mensyaratkan **pembayaran sebagian liabilitas** secara transparan dan konsisten bila transaksi pembayaran dihapus/diedit. |
| `transaction_splits` | **Rencana Ekstensi (Schema v2 / P2)** | Modul B meminta kesiapan **Split Transaction** di masa mendatang. Belum dibuat di Schema v1 agar tidak *overengineering*, namun kolom `transactions.category_id` sudah dirancang untuk mendukung ekstensi ini (lihat Bagian 8.5). |

Total skema v1: **13 tabel** (11 tabel inti + 2 tabel riwayat pendukung) + **1 SQL View** (`v_account_balances`).

---

### 8.3 Spesifikasi Detail Setiap Tabel

#### 1. `accounts`
**Fungsi**: Menyimpan seluruh rekening dan dompet likuid pengguna (Bank Account, E-Wallet, Cash, Savings Account). Merupakan satu-satunya *source of truth* untuk **Liquid Assets**.

| Kolom | Tipe SQLite (Drift) | PK / FK | Nullability | Default | Keterangan & Constraint |
|---|---|---|---|---|---|
| `id` | `TEXT` (`text()`) | **PK** | Required | - | UUID v7 |
| `name` | `TEXT` (`text()`) | - | Required | - | Nama rekening (misal: "BCA Utama", "GoPay"). `CHECK(length(trim(name)) > 0)` |
| `type` | `TEXT` (`text()`) | - | Required | - | Enum: `'bank'`, `'ewallet'`, `'cash'`, `'savings'` |
| `opening_balance` | `INTEGER` (`integer()`) | - | Required | `0` | Saldo awal dalam Rupiah (boleh negatif untuk overdraft awal) |
| `icon` | `TEXT` (`text()`) | - | Nullable | `NULL` | Nama/kode ikon UI |
| `color_hex` | `TEXT` (`text()`) | - | Nullable | `NULL` | Kode warna hex (misal `'#1E88E5'`) |
| `include_in_net_worth` | `INTEGER` (`boolean()`) | - | Required | `1` | `1` = masuk kalkulasi Liquid Assets & Net Worth; `0` = dikecualikan |
| `is_active` | `INTEGER` (`boolean()`) | - | Required | `1` | `1` = aktif; `0` = arsip/nonaktif |
| `sort_order` | `INTEGER` (`integer()`) | - | Required | `0` | Urutan tampilan manual |
| `note` | `TEXT` (`text()`) | - | Nullable | `NULL` | Catatan opsional (misal 4 digit terakhir rekening) |
| `created_at` | `INTEGER` (`integer()`) | - | Required | - | Epoch ms UTC |
| `updated_at` | `INTEGER` (`integer()`) | - | Required | - | Epoch ms UTC |

- **Unique Constraint**: `UNIQUE(name COLLATE NOCASE)` — mencegah dua rekening dengan nama identik yang membingungkan.
- **Indexes**:
  - `idx_accounts_active_sort ON accounts(is_active, sort_order)`

---

#### 2. `categories`
**Fungsi**: Menyimpan kategori untuk transaksi `income` dan `expense` (termasuk kategori default sistem dan kategori custom pengguna).

| Kolom | Tipe SQLite (Drift) | PK / FK | Nullability | Default | Keterangan & Constraint |
|---|---|---|---|---|---|
| `id` | `TEXT` (`text()`) | **PK** | Required | - | UUID v7 (atau ID deterministik untuk kategori bawaan sistem) |
| `name` | `TEXT` (`text()`) | - | Required | - | Nama kategori (misal: "Makanan & Minuman", "Gaji") |
| `type` | `TEXT` (`text()`) | - | Required | - | Enum: `'income'`, `'expense'` |
| `icon` | `TEXT` (`text()`) | - | Required | `'category'` | Kode ikon kategori |
| `color_hex` | `TEXT` (`text()`) | - | Required | `'#607D8B'` | Kode warna kategori untuk grafik & badge |
| `is_system` | `INTEGER` (`boolean()`) | - | Required | `0` | `1` = kategori bawaan (misal "Pembayaran Utang", "Biaya Admin") |
| `is_active` | `INTEGER` (`boolean()`) | - | Required | `1` | `0` = diarsipkan agar histori transaksi tetap utuh |
| `sort_order` | `INTEGER` (`integer()`) | - | Required | `0` | Urutan tampilan |
| `created_at` | `INTEGER` (`integer()`) | - | Required | - | Epoch ms UTC |
| `updated_at` | `INTEGER` (`integer()`) | - | Required | - | Epoch ms UTC |

- **Unique Constraint**: `UNIQUE(type, name COLLATE NOCASE)` — nama kategori unik per tipe (boleh ada nama sama di income & expense bila diperlukan, tidak boleh duplikat di tipe sama).
- **Indexes**:
  - `idx_categories_type_active ON categories(type, is_active, sort_order)`

---

#### 3. `transactions`
**Fungsi**: Tabel inti yang mencatat seluruh arus kas masuk (`income`), keluar (`expense`), dan pemindahan dana antar rekening (`transfer`).

| Kolom | Tipe SQLite (Drift) | PK / FK | Nullability | Default | Keterangan & Constraint |
|---|---|---|---|---|---|
| `id` | `TEXT` (`text()`) | **PK** | Required | - | UUID v7 |
| `type` | `TEXT` (`text()`) | - | Required | - | Enum: `'income'`, `'expense'`, `'transfer'` |
| `amount` | `INTEGER` (`integer()`) | - | Required | - | Nominal Rupiah. `CHECK(amount > 0)` |
| `account_id` | `TEXT` (`text()`) | **FK** → `accounts(id)` (`ON DELETE RESTRICT`) | Required | - | Rekening terdampak (atau rekening asal pada `transfer`) |
| `to_account_id` | `TEXT` (`text()`) | **FK** → `accounts(id)` (`ON DELETE RESTRICT`) | Nullable | `NULL` | Rekening tujuan (wajib diisi HANYA jika `type = 'transfer'`) |
| `category_id` | `TEXT` (`text()`) | **FK** → `categories(id)` (`ON DELETE RESTRICT`) | Nullable | `NULL` | Wajib diisi untuk `income`/`expense`; `NULL` untuk `transfer` |
| `recurring_id` | `TEXT` (`text()`) | **FK** → `recurring_transactions(id)` (`ON DELETE SET NULL`) | Nullable | `NULL` | Referensi jika transaksi dihasilkan otomatis dari jadwal berulang |
| `transaction_date` | `INTEGER` (`integer()`) | - | Required | - | Waktu transaksi (Epoch ms UTC) |
| `note` | `TEXT` (`text()`) | - | Nullable | `NULL` | Catatan/deskripsi transaksi |
| `created_at` | `INTEGER` (`integer()`) | - | Required | - | Epoch ms UTC |
| `updated_at` | `INTEGER` (`integer()`) | - | Required | - | Epoch ms UTC |

- **Table Check Constraints**:
  ```sql
  CHECK (amount > 0)
  CHECK (
    (type = 'transfer' AND to_account_id IS NOT NULL AND to_account_id != account_id AND category_id IS NULL)
    OR
    (type IN ('income', 'expense') AND to_account_id IS NULL AND category_id IS NOT NULL)
  )
  ```
- **Indexes (Krusial untuk Performa)**:
  - `idx_transactions_date ON transactions(transaction_date DESC, created_at DESC)` — daftar riwayat utama & rentang tanggal.
  - `idx_transactions_account_type ON transactions(account_id, type, amount)` — kalkulasi saldo rekening (covering index).
  - `idx_transactions_to_account_type ON transactions(to_account_id, type, amount) WHERE to_account_id IS NOT NULL` — kalkulasi transfer masuk (partial index).
  - `idx_transactions_type_date_cat ON transactions(type, transaction_date, category_id)` — agregasi Dashboard, Budget Progress, dan Reports.
  - `idx_transactions_recurring_date ON transactions(recurring_id, transaction_date) WHERE recurring_id IS NOT NULL` — mencegah duplikasi eksekusi transaksi berulang.

---

#### 4. `budgets`
**Fungsi**: Menyimpan batas anggaran bulanan, baik anggaran keseluruhan bulan (*Monthly Overall Budget*, `category_id IS NULL`) maupun anggaran per kategori (*Category Budget*).

| Kolom | Tipe SQLite (Drift) | PK / FK | Nullability | Default | Keterangan & Constraint |
|---|---|---|---|---|---|
| `id` | `TEXT` (`text()`) | **PK** | Required | - | UUID v7 |
| `category_id` | `TEXT` (`text()`) | **FK** → `categories(id)` (`ON DELETE RESTRICT`) | Nullable | `NULL` | `NULL` = Monthly Overall Budget; terisi = Category Budget (harus kategori `'expense'`) |
| `year` | `INTEGER` (`integer()`) | - | Required | - | Tahun anggaran (misal `2026`). `CHECK(year >= 2000 AND year <= 2100)` |
| `month` | `INTEGER` (`integer()`) | - | Required | - | Bulan anggaran (`1..12`). `CHECK(month >= 1 AND month <= 12)` |
| `limit_amount` | `INTEGER` (`integer()`) | - | Required | - | Batas pengeluaran Rupiah. `CHECK(limit_amount > 0)` |
| `created_at` | `INTEGER` (`integer()`) | - | Required | - | Epoch ms UTC |
| `updated_at` | `INTEGER` (`integer()`) | - | Required | - | Epoch ms UTC |

- **Unique Constraints (Partial Unique Indexes — Solusi NULL di SQLite)**:
  > Pada SQLite, constraint `UNIQUE(category_id, year, month)` biasa tetap mengizinkan banyak baris dengan `category_id IS NULL` karena `NULL != NULL`. Oleh karena itu digunakan dua *partial unique index*:
  - `uq_budgets_overall_period ON budgets(year, month) WHERE category_id IS NULL`
  - `uq_budgets_category_period ON budgets(category_id, year, month) WHERE category_id IS NOT NULL`
- **Indexes**:
  - `idx_budgets_year_month ON budgets(year, month)`

---

#### 5. `recurring_transactions`
**Fungsi**: Menyimpan template jadwal transaksi berulang (misal gaji bulanan, tagihan internet, sewa kos) untuk otomatisasi pencatatan transaksi.

| Kolom | Tipe SQLite (Drift) | PK / FK | Nullability | Default | Keterangan & Constraint |
|---|---|---|---|---|---|
| `id` | `TEXT` (`text()`) | **PK** | Required | - | UUID v7 |
| `title` | `TEXT` (`text()`) | - | Required | - | Nama jadwal (misal "Tagihan Internet") |
| `type` | `TEXT` (`text()`) | - | Required | - | Enum: `'income'`, `'expense'`, `'transfer'` |
| `amount` | `INTEGER` (`integer()`) | - | Required | - | Nominal Rupiah. `CHECK(amount > 0)` |
| `account_id` | `TEXT` (`text()`) | **FK** → `accounts(id)` (`ON DELETE RESTRICT`) | Required | - | Rekening utama / asal |
| `to_account_id` | `TEXT` (`text()`) | **FK** → `accounts(id)` (`ON DELETE RESTRICT`) | Nullable | `NULL` | Rekening tujuan (khusus `'transfer'`) |
| `category_id` | `TEXT` (`text()`) | **FK** → `categories(id)` (`ON DELETE RESTRICT`) | Nullable | `NULL` | Kategori (khusus `'income'` / `'expense'`) |
| `frequency` | `TEXT` (`text()`) | - | Required | - | Enum: `'daily'`, `'weekly'`, `'monthly'`, `'yearly'` |
| `interval_count` | `INTEGER` (`integer()`) | - | Required | `1` | Kelipatan frekuensi (misal `2` untuk setiap 2 minggu). `CHECK(interval_count >= 1)` |
| `start_date` | `TEXT` (`text()`) | - | Required | - | ISO `YYYY-MM-DD` tanggal mulai jadwal |
| `end_date` | `TEXT` (`text()`) | - | Nullable | `NULL` | ISO `YYYY-MM-DD` opsional batas akhir |
| `next_run_date` | `TEXT` (`text()`) | - | Required | - | ISO `YYYY-MM-DD` jadwal eksekusi berikutnya |
| `auto_create` | `INTEGER` (`boolean()`) | - | Required | `1` | `1` = otomatis buat transaksi saat jatuh tempo; `0` = tunggu konfirmasi user |
| `is_active` | `INTEGER` (`boolean()`) | - | Required | `1` | `1` = aktif; `0` = dijeda/berhenti |
| `note` | `TEXT` (`text()`) | - | Nullable | `NULL` | Catatan bawaan untuk transaksi yang dihasilkan |
| `created_at` | `INTEGER` (`integer()`) | - | Required | - | Epoch ms UTC |
| `updated_at` | `INTEGER` (`integer()`) | - | Required | - | Epoch ms UTC |

- **Indexes**:
  - `idx_recurring_active_next ON recurring_transactions(is_active, next_run_date)`

---

#### 6. `assets`
**Fungsi**: Menyimpan **aset non-likuid, investasi, dan aset fisik** (Emas, Saham, Reksa Dana, Cryptocurrency, Kendaraan, Properti, Lainnya). **Tidak digunakan** untuk menyimpan rekening bank/e-wallet/tunai yang sudah ada di `accounts` guna mencegah *double counting*.

| Kolom | Tipe SQLite (Drift) | PK / FK | Nullability | Default | Keterangan & Constraint |
|---|---|---|---|---|---|
| `id` | `TEXT` (`text()`) | **PK** | Required | - | UUID v7 |
| `name` | `TEXT` (`text()`) | - | Required | - | Nama aset (misal "Emas Antam 10g", "Saham BBCA") |
| `category` | `TEXT` (`text()`) | - | Required | - | Enum: `'gold'`, `'stock'`, `'mutual_fund'`, `'crypto'`, `'vehicle'`, `'property'`, `'other'` |
| `purchase_value` | `INTEGER` (`integer()`) | - | Required | `0` | Nilai perolehan / modal awal (Rupiah). `CHECK(purchase_value >= 0)` |
| `current_value` | `INTEGER` (`integer()`) | - | Required | `0` | Nilai valuasi terkini (Rupiah), disinkronkan dari entri terbaru `asset_valuations`. `CHECK(current_value >= 0)` |
| `quantity` | `REAL` (`real()`) | - | Nullable | `NULL` | Jumlah unit opsional (misal `10.5` gram emas atau `0.05` BTC — hanya metadata unit, bukan uang) |
| `unit_label` | `TEXT` (`text()`) | - | Nullable | `NULL` | Satuan opsional (misal `'gram'`, `'lot'`, `'BTC'`, `'unit'`) |
| `acquired_date` | `TEXT` (`text()`) | - | Nullable | `NULL` | ISO `YYYY-MM-DD` tanggal perolehan |
| `include_in_net_worth` | `INTEGER` (`boolean()`) | - | Required | `1` | `1` = dihitung pada Other Assets & Net Worth |
| `is_active` | `INTEGER` (`boolean()`) | - | Required | `1` | `1` = masih dimiliki; `0` = sudah dijual/diarsipkan |
| `note` | `TEXT` (`text()`) | - | Nullable | `NULL` | Catatan aset |
| `created_at` | `INTEGER` (`integer()`) | - | Required | - | Epoch ms UTC |
| `updated_at` | `INTEGER` (`integer()`) | - | Required | - | Epoch ms UTC |

- **Indexes**:
  - `idx_assets_active_nw ON assets(is_active, include_in_net_worth, category)`

---

#### 7. `asset_valuations` *(Tabel Tambahan Pendukung Asset History)*
**Fungsi**: Menyimpan riwayat perubahan valuasi setiap aset dari waktu ke waktu (fitur **Asset History**).

| Kolom | Tipe SQLite (Drift) | PK / FK | Nullability | Default | Keterangan & Constraint |
|---|---|---|---|---|---|
| `id` | `TEXT` (`text()`) | **PK** | Required | - | UUID v7 |
| `asset_id` | `TEXT` (`text()`) | **FK** → `assets(id)` (`ON DELETE CASCADE`) | Required | - | Referensi aset |
| `valuation_amount` | `INTEGER` (`integer()`) | - | Required | - | Nilai taksiran aset pada tanggal tersebut (Rupiah). `CHECK(valuation_amount >= 0)` |
| `valuation_date` | `TEXT` (`text()`) | - | Required | - | ISO `YYYY-MM-DD` tanggal penilaian |
| `note` | `TEXT` (`text()`) | - | Nullable | `NULL` | Catatan perubahan valuasi |
| `created_at` | `INTEGER` (`integer()`) | - | Required | - | Epoch ms UTC |

- **Indexes**:
  - `idx_asset_valuations_asset_date ON asset_valuations(asset_id, valuation_date DESC, created_at DESC)`

---

#### 8. `liabilities`
**Fungsi**: Menyimpan daftar kewajiban / utang pengguna (Pinjaman, Cicilan, Kartu Kredit, Utang Pribadi).

| Kolom | Tipe SQLite (Drift) | PK / FK | Nullability | Default | Keterangan & Constraint |
|---|---|---|---|---|---|
| `id` | `TEXT` (`text()`) | **PK** | Required | - | UUID v7 |
| `name` | `TEXT` (`text()`) | - | Required | - | Nama kewajiban (misal "KPR Rumah", "Kartu Kredit Mandiri") |
| `type` | `TEXT` (`text()`) | - | Required | - | Enum: `'loan'`, `'installment'`, `'credit_card'`, `'personal_debt'`, `'other'` |
| `initial_amount` | `INTEGER` (`integer()`) | - | Required | - | Pokok utang awal (Rupiah). `CHECK(initial_amount > 0)` |
| `remaining_amount` | `INTEGER` (`integer()`) | - | Required | - | Sisa utang berjalan (*Outstanding Debt*, Rupiah). `CHECK(remaining_amount >= 0)` |
| `interest_rate_bps` | `INTEGER` (`integer()`) | - | Nullable | `NULL` | Suku bunga tahunan opsional dalam *basis points* (misal `1250` = 12,50%) |
| `due_date` | `TEXT` (`text()`) | - | Nullable | `NULL` | ISO `YYYY-MM-DD` tanggal jatuh tempo berikutnya / pelunasan |
| `include_in_net_worth` | `INTEGER` (`boolean()`) | - | Required | `1` | `1` = dihitung pada Total Liabilities & Net Worth |
| `is_active` | `INTEGER` (`boolean()`) | - | Required | `1` | `1` = masih berjalan; `0` = lunas/diarsipkan |
| `note` | `TEXT` (`text()`) | - | Nullable | `NULL` | Catatan kreditor / tenor |
| `created_at` | `INTEGER` (`integer()`) | - | Required | - | Epoch ms UTC |
| `updated_at` | `INTEGER` (`integer()`) | - | Required | - | Epoch ms UTC |

- **Indexes**:
  - `idx_liabilities_active_nw ON liabilities(is_active, include_in_net_worth)`

---

#### 9. `liability_payments` *(Tabel Tambahan Pendukung Pembayaran Utang)*
**Fungsi**: Mencatat histori pembayaran sebagian maupun pelunasan liabilitas, serta menautkannya secara opsional ke transaksi pengeluaran rekening agar tetap konsisten saat pembayaran diedit/dihapus.

| Kolom | Tipe SQLite (Drift) | PK / FK | Nullability | Default | Keterangan & Constraint |
|---|---|---|---|---|---|
| `id` | `TEXT` (`text()`) | **PK** | Required | - | UUID v7 |
| `liability_id` | `TEXT` (`text()`) | **FK** → `liabilities(id)` (`ON DELETE CASCADE`) | Required | - | Referensi liabilitas |
| `transaction_id` | `TEXT` (`text()`) | **FK** → `transactions(id)` (`ON DELETE SET NULL`) | Nullable | `NULL` | Referensi transaksi rekening (jika dibayar dari rekening tercatat) |
| `principal_amount` | `INTEGER` (`integer()`) | - | Required | - | Nominal pembayaran pokok utang (mengurangi `remaining_amount`). `CHECK(principal_amount > 0)` |
| `interest_amount` | `INTEGER` (`integer()`) | - | Required | `0` | Nominal bunga/denda (opsional). `CHECK(interest_amount >= 0)` |
| `payment_date` | `TEXT` (`text()`) | - | Required | - | ISO `YYYY-MM-DD` tanggal pembayaran |
| `note` | `TEXT` (`text()`) | - | Nullable | `NULL` | Catatan pembayaran |
| `created_at` | `INTEGER` (`integer()`) | - | Required | - | Epoch ms UTC |

- **Unique Constraint**: `uq_liability_payments_txn ON liability_payments(transaction_id) WHERE transaction_id IS NOT NULL`
- **Indexes**:
  - `idx_liability_payments_liab_date ON liability_payments(liability_id, payment_date DESC)`

---

#### 10. `financial_goals`
**Fungsi**: Menyimpan target tabungan/keuangan pengguna (misal Dana Darurat, DP Rumah, Liburan). Bersifat pelacakan target (tidak dijumlahkan ulang ke Total Assets).

| Kolom | Tipe SQLite (Drift) | PK / FK | Nullability | Default | Keterangan & Constraint |
|---|---|---|---|---|---|
| `id` | `TEXT` (`text()`) | **PK** | Required | - | UUID v7 |
| `name` | `TEXT` (`text()`) | - | Required | - | Nama target keuangan |
| `target_amount` | `INTEGER` (`integer()`) | - | Required | - | Nominal target (Rupiah). `CHECK(target_amount > 0)` |
| `target_date` | `TEXT` (`text()`) | - | Nullable | `NULL` | ISO `YYYY-MM-DD` tanggal target opsional |
| `linked_account_id` | `TEXT` (`text()`) | **FK** → `accounts(id)` (`ON DELETE SET NULL`) | Nullable | `NULL` | Rekening penyimpanan opsional untuk transfer cepat kontribusi |
| `status` | `TEXT` (`text()`) | - | Required | `'active'` | Enum: `'active'`, `'completed'`, `'archived'` |
| `icon` | `TEXT` (`text()`) | - | Nullable | `NULL` | Kode ikon target |
| `color_hex` | `TEXT` (`text()`) | - | Nullable | `NULL` | Warna aksen target |
| `completed_at` | `INTEGER` (`integer()`) | - | Nullable | `NULL` | Epoch ms UTC saat target tercapai |
| `note` | `TEXT` (`text()`) | - | Nullable | `NULL` | Catatan target |
| `created_at` | `INTEGER` (`integer()`) | - | Required | - | Epoch ms UTC |
| `updated_at` | `INTEGER` (`integer()`) | - | Required | - | Epoch ms UTC |

- **Indexes**:
  - `idx_goals_status_target_date ON financial_goals(status, target_date)`

---

#### 11. `goal_contributions`
**Fungsi**: Menyimpan setiap kontribusi dana (atau penarikan alokasi jika perlu) terhadap sebuah `financial_goal`. Progres goal dihitung dari agregasi `SUM(amount)` pada tabel ini.

| Kolom | Tipe SQLite (Drift) | PK / FK | Nullability | Default | Keterangan & Constraint |
|---|---|---|---|---|---|
| `id` | `TEXT` (`text()`) | **PK** | Required | - | UUID v7 |
| `goal_id` | `TEXT` (`text()`) | **FK** → `financial_goals(id)` (`ON DELETE CASCADE`) | Required | - | Referensi target keuangan |
| `transaction_id` | `TEXT` (`text()`) | **FK** → `transactions(id)` (`ON DELETE SET NULL`) | Nullable | `NULL` | Opsional menautkan ke transaksi `transfer` menuju `linked_account_id` |
| `amount` | `INTEGER` (`integer()`) | - | Required | - | Nominal kontribusi (positif untuk tambah, negatif diperbolehkan jika tarik dana dari goal). `CHECK(amount != 0)` |
| `contribution_date` | `TEXT` (`text()`) | - | Required | - | ISO `YYYY-MM-DD` tanggal kontribusi |
| `note` | `TEXT` (`text()`) | - | Nullable | `NULL` | Catatan kontribusi |
| `created_at` | `INTEGER` (`integer()`) | - | Required | - | Epoch ms UTC |

- **Unique Constraint**: `uq_goal_contributions_txn ON goal_contributions(transaction_id) WHERE transaction_id IS NOT NULL`
- **Indexes**:
  - `idx_goal_contributions_goal_date ON goal_contributions(goal_id, contribution_date DESC)`

---

#### 12. `net_worth_snapshots`
**Fungsi**: Menyimpan potret historis posisi aset likuid, aset lain, liabilitas, dan kekayaan bersih (*Net Worth*) per tanggal untuk menampilkan grafik **Net Worth History & Trends** secara cepat dan akurat meskipun komposisi aset/rekening berubah di masa depan.

| Kolom | Tipe SQLite (Drift) | PK / FK | Nullability | Default | Keterangan & Constraint |
|---|---|---|---|---|---|
| `id` | `TEXT` (`text()`) | **PK** | Required | - | UUID v7 |
| `snapshot_date` | `TEXT` (`text()`) | - | Required | - | ISO `YYYY-MM-DD` tanggal potret |
| `liquid_assets` | `INTEGER` (`integer()`) | - | Required | `0` | Total saldo rekening (`include_in_net_worth = 1`) saat snapshot |
| `other_assets` | `INTEGER` (`integer()`) | - | Required | `0` | Total nilai aset non-likuid (`is_active = 1 AND include_in_net_worth = 1`) |
| `total_assets` | `INTEGER` (`integer()`) | - | Required | `0` | `liquid_assets + other_assets` |
| `total_liabilities` | `INTEGER` (`integer()`) | - | Required | `0` | Total `remaining_amount` liabilitas aktif (`include_in_net_worth = 1`) |
| `net_worth` | `INTEGER` (`integer()`) | - | Required | `0` | `total_assets - total_liabilities` (boleh negatif) |
| `source` | `TEXT` (`text()`) | - | Required | `'auto'` | Enum: `'auto'` (dibuat otomatis periodik) atau `'manual'` |
| `created_at` | `INTEGER` (`integer()`) | - | Required | - | Epoch ms UTC |

- **Unique Constraint**: `UNIQUE(snapshot_date)` — maksimal satu snapshot per tanggal kalender (di-*upsert* jika diperbarui pada hari yang sama).
- **Indexes**:
  - `idx_net_worth_snapshots_date ON net_worth_snapshots(snapshot_date DESC)`

---

#### 13. `app_settings`
**Fungsi**: Menyimpan preferensi non-sensitif aplikasi (tema, mata uang, auto-lock timeout, privasi tampilan, jadwal auto-backup). Data rahasia (kunci enkripsi DB, hash PIN) **tidak disimpan di sini**, melainkan di Android Keystore (`flutter_secure_storage`).

| Kolom | Tipe SQLite (Drift) | PK / FK | Nullability | Default | Keterangan & Constraint |
|---|---|---|---|---|---|
| `key` | `TEXT` (`text()`) | **PK** | Required | - | Kunci pengaturan unik (misal `'theme_mode'`, `'privacy_mode'`, `'auto_lock_seconds'`, `'auto_backup_enabled'`, `'last_backup_at'`, `'currency_code'`) |
| `value` | `TEXT` (`text()`) | - | Required | - | Nilai pengaturan dalam string/JSON kecil |
| `updated_at` | `INTEGER` (`integer()`) | - | Required | - | Epoch ms UTC |

---

### 8.4 SQL View Pendukung: `v_account_balances`

Untuk menjaga konsistensi perhitungan saldo di seluruh aplikasi (Dashboard, Accounts, Net Worth, Validasi Transfer), didefinisikan SQL View terpusat di Drift:

```sql
CREATE VIEW v_account_balances AS
SELECT
  a.id AS account_id,
  a.opening_balance
  + COALESCE((
      SELECT SUM(CASE
        WHEN t.type = 'income' THEN t.amount
        WHEN t.type = 'expense' THEN -t.amount
        WHEN t.type = 'transfer' THEN -t.amount
        ELSE 0
      END)
      FROM transactions t
      WHERE t.account_id = a.id
    ), 0)
  + COALESCE((
      SELECT SUM(t.amount)
      FROM transactions t
      WHERE t.to_account_id = a.id AND t.type = 'transfer'
    ), 0) AS current_balance
FROM accounts a;
```

---

### 8.5 Kesiapan Ekstensi Masa Depan: Split Transaction (Schema v2 / P2)

Untuk mendukung *split transaction* di fase P2 tanpa merombak tabel `transactions`:
1. Pada Schema v2, tambahkan kolom `is_split INTEGER NOT NULL DEFAULT 0` pada `transactions` serta longgarkan `CHECK` agar `category_id` boleh `NULL` ketika `is_split = 1`.
2. Tambahkan tabel `transaction_splits(id TEXT PK, transaction_id TEXT FK ON DELETE CASCADE, category_id TEXT FK ON DELETE RESTRICT, amount INTEGER CHECK(amount > 0), note TEXT)`.
3. Invarian domain: `SUM(transaction_splits.amount) == transactions.amount`.
4. Query agregasi per kategori membaca `transactions.category_id` jika `is_split = 0` dan `transaction_splits` jika `is_split = 1`.

---

### 8.6 Strategi Integritas, Transaksi, dan Database Migration

| Aspek | Strategi Implementasi di Drift + SQLite |
|---|---|
| **Referential Integrity** | `beforeOpen` selalu mengeksekusi `PRAGMA foreign_keys = ON;`. Penghapusan rekening/kategori yang masih dirujuk oleh transaksi ditolak oleh database (`ON DELETE RESTRICT`) dan diarahkan ke fitur arsip (`is_active = 0`). |
| **Transaction Consistency** | Operasi majemuk (pembayaran liabilitas + pembuatan transaksi, kontribusi goal + transfer, update valuasi aset + sync `assets.current_value`, eksekusi *recurring catch-up*, dan *full restore backup*) wajib dibungkus dalam `appDatabase.transaction(() async { ... })`. |
| **Write-Ahead Logging (WAL)** | Aktifkan `PRAGMA journal_mode = WAL;` dan `PRAGMA synchronous = NORMAL;` untuk ketahanan terhadap crash/mati daya mendadak dan performa baca-tulis konkuren yang jauh lebih baik. |
| **Database Migration** | Menggunakan Drift `schemaVersion` + `MigrationStrategy(onCreate, onUpgrade, beforeOpen)`. Setiap perubahan skema di masa depan wajib melalui `stepByStep` migration Drift dan disertai snapshot skema JSON (`drift_dev schema dump`) serta *automated migration test* untuk memastikan 0% kehilangan data. |

---

## 9. Entity Relationship Diagram (ERD)

Diagram ERD berikut merepresentasikan seluruh relasi antar 13 tabel aktif pada skema database v1:

```mermaid
erDiagram
    ACCOUNTS {
        TEXT id PK
        TEXT name UK
        TEXT type
        INTEGER opening_balance
        INTEGER include_in_net_worth
        INTEGER is_active
        INTEGER sort_order
        INTEGER created_at
        INTEGER updated_at
    }

    CATEGORIES {
        TEXT id PK
        TEXT name
        TEXT type
        TEXT icon
        TEXT color_hex
        INTEGER is_system
        INTEGER is_active
        INTEGER created_at
        INTEGER updated_at
    }

    TRANSACTIONS {
        TEXT id PK
        TEXT type
        INTEGER amount
        TEXT account_id FK
        TEXT to_account_id FK
        TEXT category_id FK
        TEXT recurring_id FK
        INTEGER transaction_date
        TEXT note
        INTEGER created_at
        INTEGER updated_at
    }

    BUDGETS {
        TEXT id PK
        TEXT category_id FK
        INTEGER year
        INTEGER month
        INTEGER limit_amount
        INTEGER created_at
        INTEGER updated_at
    }

    RECURRING_TRANSACTIONS {
        TEXT id PK
        TEXT title
        TEXT type
        INTEGER amount
        TEXT account_id FK
        TEXT to_account_id FK
        TEXT category_id FK
        TEXT frequency
        INTEGER interval_count
        TEXT start_date
        TEXT end_date
        TEXT next_run_date
        INTEGER auto_create
        INTEGER is_active
    }

    ASSETS {
        TEXT id PK
        TEXT name
        TEXT category
        INTEGER purchase_value
        INTEGER current_value
        REAL quantity
        TEXT unit_label
        INTEGER include_in_net_worth
        INTEGER is_active
    }

    ASSET_VALUATIONS {
        TEXT id PK
        TEXT asset_id FK
        INTEGER valuation_amount
        TEXT valuation_date
        TEXT note
        INTEGER created_at
    }

    LIABILITIES {
        TEXT id PK
        TEXT name
        TEXT type
        INTEGER initial_amount
        INTEGER remaining_amount
        INTEGER interest_rate_bps
        TEXT due_date
        INTEGER include_in_net_worth
        INTEGER is_active
    }

    LIABILITY_PAYMENTS {
        TEXT id PK
        TEXT liability_id FK
        TEXT transaction_id FK
        INTEGER principal_amount
        INTEGER interest_amount
        TEXT payment_date
        TEXT note
        INTEGER created_at
    }

    FINANCIAL_GOALS {
        TEXT id PK
        TEXT name
        INTEGER target_amount
        TEXT target_date
        TEXT linked_account_id FK
        TEXT status
        INTEGER completed_at
    }

    GOAL_CONTRIBUTIONS {
        TEXT id PK
        TEXT goal_id FK
        TEXT transaction_id FK
        INTEGER amount
        TEXT contribution_date
        TEXT note
        INTEGER created_at
    }

    NET_WORTH_SNAPSHOTS {
        TEXT id PK
        TEXT snapshot_date UK
        INTEGER liquid_assets
        INTEGER other_assets
        INTEGER total_assets
        INTEGER total_liabilities
        INTEGER net_worth
        TEXT source
        INTEGER created_at
    }

    APP_SETTINGS {
        TEXT key PK
        TEXT value
        INTEGER updated_at
    }

    ACCOUNTS ||--o{ TRANSACTIONS : "source or primary account"
    ACCOUNTS ||--o{ TRANSACTIONS : "transfer destination"
    CATEGORIES ||--o{ TRANSACTIONS : "classifies"
    RECURRING_TRANSACTIONS ||--o{ TRANSACTIONS : "generates"
    ACCOUNTS ||--o{ RECURRING_TRANSACTIONS : "uses source"
    ACCOUNTS ||--o{ RECURRING_TRANSACTIONS : "uses destination"
    CATEGORIES ||--o{ RECURRING_TRANSACTIONS : "assigns category"
    CATEGORIES ||--o{ BUDGETS : "limits spending"
    ASSETS ||--o{ ASSET_VALUATIONS : "has valuation history"
    LIABILITIES ||--o{ LIABILITY_PAYMENTS : "tracks payments"
    TRANSACTIONS |o--o| LIABILITY_PAYMENTS : "optional linked expense"
    ACCOUNTS ||--o{ FINANCIAL_GOALS : "optional linked account"
    FINANCIAL_GOALS ||--o{ GOAL_CONTRIBUTIONS : "accumulates"
    TRANSACTIONS |o--o| GOAL_CONTRIBUTIONS : "optional linked transfer"
```
