# 11. UI/UX Specification

Dokumen ini menetapkan spesifikasi antarmuka, arsitektur informasi, navigasi, komponen utama tiap halaman, serta alur interaksi kritis untuk **Personal Finance Dashboard (Android)**. Fokus dokumen ini adalah spesifikasi fungsional UI/UX (bukan implementasi visual/kode UI).

---

## 11.1 Prinsip Desain & Karakteristik Antarmuka

1. **Modern, Minimalis, & Profesional**: Menggunakan fondasi **Material Design 3** dengan hierarki visual yang tenang, ruang kosong (*whitespace*) proporsional, dan minim dekorasi berlebihan agar angka finansial menjadi fokus utama.
2. **Keterbacaan Nominal Uang (Financial Typography First)**:
   - Seluruh angka uang wajib menggunakan `FontFeature.tabularFigures()` (*monospaced digits*) agar nominal dalam daftar transaksi dan tabel laporan sejajar secara vertikal.
   - Format Rupiah konsisten: `Rp 1.250.000` (format lengkap pada detail & form) dan format ringkas opsional `Rp 12,5 jt` / `Rp 1,2 M` khusus pada label sumbu grafik agar tidak tumpang tindih.
   - Pemisahan tanda dan warna semantik yang konsisten (dan tetap aksesibel bagi buta warna dengan prefiks `+` / `-`):
     - **Income / Positif**: Hijau semantik (`+Rp 5.000.000`).
     - **Expense / Negatif**: Merah semantik (`-Rp 75.000`).
     - **Transfer / Netral**: Biru atau Abu-abu semantik (`Rp 500.000` dengan indikator `BCA → GoPay`).
     - **Warning Budget (80–100%)**: Amber/Oranye.
     - **Overspending (> 100%)**: Merah tegas.
3. **Kecepatan Pencatatan Harian**:
   - Tombol aksi cepat (**FAB `+`**) tersedia pada tab *Home* dan *Activity* untuk langsung membuka form transaksi (default tab `Expense`, tanggal hari ini, rekening default terakhir dipakai).
   - Keyboard numerik khusus dengan format pemisah ribuan otomatis saat mengetik nominal.
4. **Dukungan Light Mode & Dark Mode**:
   - Mendukung 3 mode tema di Settings: `System Default`, `Light`, dan `Dark`.
   - Pada Dark Mode, hindari warna hitam pekat `#000000` dengan teks putih tajam `#FFFFFF` secara berlebihan; gunakan *dark surface elevation* (`#0F172A` / `#121212` dengan kartu sedikit lebih terang `#1E293B` / `#1E1E1E`) agar nyaman dibaca dalam jangka lama.
5. **Privacy Mode**:
   - Tombol ikon mata (*eye toggle*) pada kartu Net Worth di *Home* untuk menyembunyikan sementara seluruh nominal sensitif menjadi `Rp ••••••` saat membuka aplikasi di tempat umum.

---

## 11.2 Struktur Navigasi (Bottom Navigation 5 Menu)

Aplikasi menggunakan **`StatefulShellRoute.indexedStack`** (GoRouter) dengan **5 menu Bottom Navigation** agar state scroll dan filter tiap tab tetap terjaga saat berpindah tab:

| No | Menu Bottom Nav | Route Dasar | Fokus Utama | Akses Modul Terkait |
|---|---|---|---|---|
| 1 | **Home** | `/home` | Ringkasan eksekutif kondisi keuangan (Net Worth, Cash Flow, Expense Breakdown, Budget Highlight, Recent Transactions) | Quick access ke **Add Transaction**, **Budgets**, **Net Worth History**, dan **Recent Transaction Detail** |
| 2 | **Activity** | `/activity` | Daftar lengkap riwayat transaksi, pencarian, filter kombinasi, serta akses jadwal berulang | **Add/Edit Transaction**, **Transaction Detail**, **Filter Bottom Sheet**, **Recurring Transactions** |
| 3 | **Accounts** | `/accounts` | Daftar rekening/dompet (Bank, E-Wallet, Cash, Savings), saldo, arsip, serta tab/section **Assets & Liabilities** | **Account Detail**, **Add/Edit Account**, **Transfer Cepat**, **Assets & Liabilities Hub** |
| 4 | **Insights** | `/insights` | Analitik & pelaporan (Monthly/Yearly Report, Spending Trends, Savings Rate, Net Worth Trends) serta akses cepat perencanaan | **Monthly Report**, **Yearly Report**, **Budget Management**, **Financial Goals**, **CSV Export** |
| 5 | **Settings** | `/settings` | Konfigurasi aplikasi, keamanan, backup/restore, kategori, dan preferensi tampilan | **PIN & Biometric Security**, **Backup & Restore**, **Export CSV**, **Manage Categories**, **Recurring Transactions**, **Theme & Privacy** |

### Diagram Peta Navigasi Antarmuka

```mermaid
flowchart LR
    LOCK["Lock Screen (/lock)"] -->|"PIN / Biometric Valid"| SHELL

    subgraph SHELL["Main Shell (Bottom Navigation - 5 Tabs)"]
        T1["1. Home (/home)"]
        T2["2. Activity (/activity)"]
        T3["3. Accounts (/accounts)"]
        T4["4. Insights (/insights)"]
        T5["5. Settings (/settings)"]
    end

    T1 --> TX_FORM["Transaction Form (/transactions/new)"]
    T1 --> BDG["Budgets (/budgets)"]
    T1 --> NW_DETAIL["Assets & Liabilities (/net-worth)"]

    T2 --> TX_FORM
    T2 --> TX_DETAIL["Transaction Detail (/transactions/:id)"]
    T2 --> REC["Recurring Transactions (/recurring)"]

    T3 --> ACC_DETAIL["Account Detail (/accounts/:id)"]
    T3 --> ACC_FORM["Account Form (/accounts/new)"]
    T3 --> NW_DETAIL
    NW_DETAIL --> ASSET_DETAIL["Asset Detail & History (/net-worth/assets/:id)"]
    NW_DETAIL --> LIAB_DETAIL["Liability Detail & Payments (/net-worth/liabilities/:id)"]

    T4 --> RPT_M["Monthly & Yearly Reports (/insights/reports)"]
    T4 --> BDG
    T4 --> GOALS["Financial Goals (/goals)"]
    GOALS --> GOAL_DETAIL["Goal Detail & Contributions (/goals/:id)"]

    T5 --> SEC["Security Settings & PIN Setup (/settings/security)"]
    T5 --> BKP["Backup & Restore + CSV Export (/settings/backup)"]
    T5 --> CAT["Manage Categories (/settings/categories)"]
```

---

## 11.3 Daftar Lengkap Halaman, Fungsi, dan Komponen Utama

| Halaman & Route | Fungsi | Komponen Utama |
|---|---|---|
| **Lock Screen** (`/lock`) | Melindungi akses aplikasi saat dibuka atau kembali dari background. | Logo ringkas, indikator 6 titik PIN, custom numeric keypad, tombol Biometric (jika aktif), pesan cooldown saat salah berulang. |
| **Home / Dashboard** (`/home`) | Pusat ringkasan kondisi keuangan menyeluruh. | Period selector (Harian/Bulanan/Tahunan), **Net Worth Hero Card** (dengan toggle Privacy Mode & rincian Total Account Balance), kartu **Income / Expense / Cash Flow**, **Expense Breakdown Donut Chart**, **Income vs Expense Bar Chart**, **Budget Progress Highlight**, **Net Worth Trend Mini-Chart**, **Recent Transactions** (5–10 item), FAB `+`. |
| **Activity** (`/activity`) | Riwayat transaksi komprehensif dengan pencarian dan filter cepat. | Search bar (*debounced*), horizontal filter chips (Periode, Jenis, Rekening, Kategori), tombol Filter Lengkap (*bottom sheet*), tombol jadwal *Recurring*, daftar transaksi berkelompok per tanggal dengan subtotal harian, FAB `+`. |
| **Transaction Form** (`/transactions/new`, `/transactions/:id/edit`) | Tambah dan edit transaksi Income, Expense, atau Transfer. | Segmented switch (`Expense` / `Income` / `Transfer`), input nominal besar dengan pemisah ribuan, pemilih Rekening (dan Rekening Tujuan + Biaya Admin opsional untuk Transfer), grid/sheet pemilih Kategori, pemilih Tanggal & Jam, kolom Catatan, tombol Simpan. |
| **Transaction Detail** (`/transactions/:id`) | Melihat rincian lengkap satu transaksi serta aksi ubah/hapus. | Header tipe & nominal, metadata (rekening, kategori, tanggal, catatan, tautan ke recurring/goal/liability jika ada), tombol Edit dan Hapus (dengan konfirmasi). |
| **Accounts** (`/accounts`) | Mengelola seluruh rekening/dompet serta ringkasan Assets & Liabilities. | Header Total Account Balance + shortcut ke **Assets & Liabilities** & **Transfer**, daftar rekening dikelompokkan per tipe (Bank, E-Wallet, Cash, Savings) menampilkan Current Balance, bagian collapsible "Rekening Nonaktif", FAB Tambah Rekening. |
| **Account Detail** (`/accounts/:id`) | Menampilkan kondisi dan histori transaksi satu rekening. | Kartu saldo terkini, ringkasan Opening Balance / Total Masuk / Total Keluar, tombol aksi cepat (Tambah Transaksi, Transfer, Edit Rekening, Nonaktifkan/Aktifkan), daftar riwayat transaksi khusus rekening tersebut. |
| **Account Form** (`/accounts/new`, `/accounts/:id/edit`) | Membuat atau mengubah data rekening. | Input Nama, Tipe rekening, Opening Balance, Toggle `Include in Net Worth`, pemilih Warna & Ikon, Catatan. |
| **Assets & Liabilities** (`/net-worth`) | Mengelola kekayaan non-likuid dan kewajiban dengan visibilitas Net Worth. | Kartu ringkasan Net Worth (`Liquid Assets + Other Assets - Liabilities`), Tab `Assets` (menampilkan section read-only *Liquid Assets from Accounts* + daftar *Other Assets* yang dapat di-CRUD) dan Tab `Liabilities` (daftar utang + progres pelunasan), tombol Rekam Snapshot Manual. |
| **Asset Detail & History** (`/net-worth/assets/:id`) | Melihat performa valuasi aset dan memperbarui nilainya. | Kartu nilai saat ini vs harga beli (*Unrealized Gain/Loss*), grafik tren valuasi aset, daftar riwayat `asset_valuations`, tombol "Perbarui Valuasi". |
| **Liability Detail** (`/net-worth/liabilities/:id`) | Memantau sisa utang dan mencatat pembayaran sebagian/pelunasan. | Kartu Sisa Utang vs Utang Awal + progress bar pelunasan, info bunga/jatuh tempo, tombol "Catat Pembayaran", daftar riwayat `liability_payments`. |
| **Budgets** (`/budgets`) | Mengelola anggaran bulanan & per kategori. | Pemilih bulan (`< Bulan Tahun >`), kartu **Monthly Overall Budget**, daftar **Category Budgets** dengan progress bar & badge status (Aman / Peringatan / Overspending), tombol "Salin dari Bulan Lalu", tombol Riwayat Anggaran (`/budgets/history`). |
| **Financial Goals** (`/goals`) | Mengelola target tabungan aktif dan arsip pencapaian. | Ringkasan total progres target aktif, tab `Aktif` dan `Tercapai`, kartu tiap goal (progress bar, terkumpul/target, estimasi nabung per bulan, tenggat), FAB Tambah Goal. |
| **Goal Detail** (`/goals/:id`) | Memantau kontribusi dan progres satu target tabungan. | Ringkasan progres & sisa target, info rekening terkait (jika ada), tombol "Tambah Kontribusi" dan "Tandai Selesai", daftar riwayat `goal_contributions`. |
| **Insights** (`/insights`) | Hub analitik keuangan dan akses cepat modul perencanaan. | Quick links ke **Budgets**, **Goals**, dan **Assets & Liabilities**; pratinjau metrik **Savings Rate**, **Spending Trends** (line/bar chart 6–12 bulan), **Category Breakdown**, **Net Worth Trends**, serta akses ke **Monthly & Yearly Report** dan **CSV Export**. |
| **Reports** (`/insights/reports`) | Laporan terstruktur bulanan dan tahunan. | Toggle `Bulanan` / `Tahunan`, pemilih periode, tabel ringkasan (Income, Expense, Net Cash Flow, Savings Rate, perbandingan periode sebelumnya), grafik komposisi kategori dengan *drill-down* ke transaksi terkait, tombol Ekspor CSV. |
| **Recurring Transactions** (`/recurring`) | Mengelola transaksi berulang. | Daftar jadwal aktif & dijeda, informasi tanggal eksekusi berikutnya (`next_run_date`), switch aktif/nonaktif, form tambah/edit jadwal. |
| **Settings** (`/settings`) | Pusat konfigurasi, keamanan, dan data. | Bagian **Tampilan** (Theme Mode, Privacy Mode), **Data & Kategori** (Kelola Kategori, Transaksi Berulang), **Keamanan** (PIN Lock, Biometric, Auto-Lock Timer, Screen Privacy), **Backup & Ekspor** (Backup JSON, Restore JSON, Auto-Backup, Export CSV), **Tentang Aplikasi** (Versi & informasi offline). |
| **Backup & Restore** (`/settings/backup`) | Pengelolaan cadangan lokal dan pemulihan data. | Status backup terakhir, tombol "Buat Backup Sekarang (JSON)", tombol "Pulihkan dari Backup", pengaturan Auto-Backup + pilih folder SAF, tombol "Ekspor Laporan CSV". |

---

## 11.4 Alur Kerja Utama (User Flows)

### A. Alur Tambah Transaksi (Income / Expense)

```mermaid
flowchart TD
    A["Tap FAB '+' di Home atau Activity"] --> B["Buka Transaction Form (Default: Expense, Hari Ini)"]
    B --> C["Input Nominal (Rupiah Integer)"]
    C --> D["Pilih Tipe: Expense / Income"]
    D --> E["Pilih Rekening Aktif"]
    E --> F["Pilih Kategori sesuai Tipe"]
    F --> G["Opsional: Ubah Tanggal/Jam & Tambah Catatan"]
    G --> H["Tap Simpan"]
    H --> I{"Validasi: Nominal > 0, Rekening & Kategori valid?"}
    I -->|"Tidak"| J["Tampilkan pesan error inline pada field terkait"]
    I -->|"Ya"| K{"Jika Expense: Saldo Rekening < Nominal?"}
    K -->|"Ya"| L["Tampilkan Soft Warning: Saldo akan menjadi negatif. Lanjutkan?"]
    L -->|"Batal"| B
    L -->|"Lanjutkan"| M["Simpan ke SQLite & tutup form"]
    K -->|"Tidak"| M
    M --> N["Drift Stream otomatis update Dashboard, Saldo Rekening, & Budget"]
```

### B. Alur Transfer Antar Rekening

```mermaid
flowchart TD
    A["Tap FAB '+' lalu pilih tab 'Transfer' (atau Tap Transfer dari Account Detail)"] --> B["Input Nominal Transfer (Integer > 0)"]
    B --> C["Pilih Rekening Asal (account_id)"]
    C --> D["Pilih Rekening Tujuan (to_account_id != account_id)"]
    D --> E["Opsional: Input Biaya Admin & Catatan"]
    E --> F["Tap Simpan"]
    F --> G{"Validasi: Nominal > 0 & Rekening Asal != Tujuan?"}
    G -->|"Tidak"| H["Tampilkan error inline"]
    G -->|"Ya"| I{"Saldo Rekening Asal < Nominal + Biaya Admin?"}
    I -->|"Ya"| J["Tampilkan Soft Warning Saldo Negatif"]
    J -->|"Batal"| B
    J -->|"Lanjutkan"| K["Eksekusi SQLite Transaction Atomik"]
    I -->|"Tidak"| K
    K --> L["Insert 1 baris Transfer (account_id -> to_account_id)"]
    L --> M{"Biaya Admin > 0?"}
    M -->|"Ya"| N["Insert 1 baris Expense (Biaya Admin) pada Rekening Asal"]
    M -->|"Tidak"| O["Commit & Update UI Reaktif (Transfer tidak mengubah Total Income/Expense)"]
    N --> O
```

### C. Alur Manual Backup & Restore (JSON via Android SAF)

#### Alur Backup (Export JSON)
1. Pengguna membuka `Settings` → `Backup & Restore` → tap **"Buat Backup Sekarang"**.
2. Aplikasi menanyakan opsi proteksi: **"Enkripsi dengan Passphrase (Direkomendasikan)"** atau **"JSON Biasa (Tanpa Enkripsi — Peringatan Keamanan)"**.
3. Jika memilih enkripsi, pengguna memasukkan dan mengonfirmasi passphrase (minimal 8 karakter).
4. Aplikasi membaca seluruh 13 tabel dalam satu *read snapshot transaction*, membentuk payload JSON dengan metadata (`format_version`, `db_schema_version`, `exported_at`, `checksum_sha256`), lalu mengenkripsi payload bila diminta.
5. Aplikasi membuka **Android SAF File Picker (`CREATE_DOCUMENT`)** agar pengguna memilih folder tujuan (misal `Documents/MyWalletBackups` atau folder sinkronisasi cloud lokal) dengan nama file default `mywallet_backup_YYYYMMDD_HHmmss.mwbackup` (atau `.json`).
6. Setelah file tertulis dan terverifikasi ukuran > 0 byte, aplikasi memperbarui `app_settings.last_backup_at` dan menampilkan konfirmasi sukses beserta ringkasan jumlah record yang dicadangkan.

#### Alur Restore (Import JSON)
1. Pengguna tap **"Pulihkan dari Backup"** → Android SAF File Picker (`OPEN_DOCUMENT`) memilih file backup.
2. Jika file terenkripsi, aplikasi meminta **passphrase** dan mendekripsi payload di memori (tanpa menulis plaintext ke disk).
3. Aplikasi menjalankan **Validation Pipeline**:
   - Validasi struktur JSON & `format_version`.
   - Validasi `checksum_sha256` (menolak file korup/terpotong).
   - Validasi `db_schema_version` (menolak jika versi backup lebih baru dari versi aplikasi, atau menjalankan migrator JSON bila dari versi lama).
   - Validasi integritas relasi (seluruh FK valid, tidak ada transaksi transfer ke rekening sama, seluruh nominal valid).
4. Aplikasi menampilkan **Preview Restore** (tanggal backup, jumlah rekening, jumlah transaksi, aset, liabilitas) beserta peringatan tegas bahwa **data saat ini akan digantikan seluruhnya**.
5. Setelah konfirmasi eksplisit (dan verifikasi PIN bila PIN aktif), aplikasi membuat **Pre-Restore Safety Snapshot** sementara di storage internal, lalu menjalankan **Atomic Restore Transaction** (hapus isi tabel urutan anak → induk, masukkan data urutan induk → anak, verifikasi `PRAGMA foreign_key_check`).
6. Jika berhasil: hapus safety snapshot, refresh seluruh Riverpod providers, tampilkan notifikasi sukses. Jika gagal di titik mana pun: **rollback otomatis** sehingga data lama pengguna tetap utuh 100%.

---

## 11.5 Penanganan State Khusus (Empty, Loading, & Error States)

- **Empty State (Pengguna Baru)**:
  - Saat belum ada rekening: *Home* dan *Accounts* menampilkan kartu onboarding ringkas "Mulai dengan menambahkan rekening pertama Anda (misal Dompet Tunai atau Bank)" dengan tombol CTA langsung.
  - Saat belum ada transaksi bulan ini: tampilkan ilustrasi minimalis + pesan ramah dan tombol "Catat Transaksi Pertama".
- **Loading State**:
  - Karena seluruh data bersifat lokal SQLite, durasi load awal sangat singkat (< 100 ms). Gunakan *subtle skeleton/shimmer* atau transisi halus hanya bila durasi melebihi 150 ms agar layar tidak berkedip (*flicker*).
- **Error State**:
  - Jangan menampilkan stack trace SQLite mentah ke pengguna. Terjemahkan `AppException` menjadi pesan Bahasa Indonesia yang jelas dan dapat ditindaklanjuti (contoh: *"Rekening ini masih memiliki riwayat transaksi sehingga tidak dapat dihapus. Anda dapat menonaktifkannya agar tidak muncul saat mencatat transaksi baru."*).
