# 10. Business Logic & Financial Formulas

Dokumen ini mendefinisikan secara formal seluruh rumus perhitungan finansial, aturan anti *double-counting*, penanganan *edge cases*, serta invarian bisnis yang wajib dipatuhi oleh lapisan Domain dan Data.

---

## 10.1 Prinsip Dasar Perhitungan Finansial

1. **Aritmetika Integer Murni**: Seluruh penjumlahan dan pengurangan nilai uang dilakukan dengan tipe `int` (64-bit Rupiah penuh). Tidak ada konversi ke `double` sebelum tahap perhitungan persentase/rasio akhir atau plotting sumbu grafik.
2. **Pembulatan Rasio**: Persentase (`Savings Rate`, `Budget Usage`, `Goal Progress`, persentase kategori) dihitung sebagai `double` pada lapisan Domain dan diformat pada UI dengan 1 angka desimal (contoh: `24,5%`) atau bilangan bulat bila tepat.
3. **Pemisahan Arus Kas (*Cash Flow*) dan Kekayaan (*Balance Sheet*)**:
   - **Cash Flow** (Dashboard periode, Reports, Budget) hanya melihat transaksi `income` dan `expense` dalam rentang tanggal tertentu. Transaksi `transfer` **tidak pernah** masuk ke Cash Flow.
   - **Balance Sheet** (Account Balance, Total Assets, Total Liabilities, Net Worth) bersifat **kumulatif** hingga titik waktu saat ini (atau hingga tanggal snapshot).

---

## 10.2 Formula Finansial Inti

### 1. Account Balance (Saldo Rekening)

Untuk setiap rekening $a \in \text{accounts}$:

$$\text{Account Balance}(a) = \text{Opening Balance}(a) + \sum \text{Income}(a) - \sum \text{Expense}(a) + \sum \text{Transfer In}(a) - \sum \text{Transfer Out}(a)$$

Keterangan pemetaan kolom tabel `transactions`:
- $\text{Income}(a)$: baris dengan `account_id = a.id AND type = 'income'`.
- $\text{Expense}(a)$: baris dengan `account_id = a.id AND type = 'expense'`.
- $\text{Transfer Out}(a)$: baris dengan `account_id = a.id AND type = 'transfer'`.
- $\text{Transfer In}(a)$: baris dengan `to_account_id = a.id AND type = 'transfer'`.

**Total Account Balance** (yang ditampilkan di halaman Accounts):
- Ringkasan utama menampilkan total saldo rekening aktif (`is_active = 1`).
- Jika ada rekening nonaktif (`is_active = 0`) yang masih bersaldo $\neq 0$, saldo tersebut tetap diperlihatkan di bagian "Rekening Diarsipkan" dan tetap diperhitungkan di Net Worth selama `include_in_net_worth = 1` agar uang tidak hilang secara diam-diam.

---

### 2. Total Assets (Anti Double-Counting)

$$\text{Liquid Assets} = \sum_{a \in \text{accounts},\; a.\text{include\_in\_net\_worth} = 1} \text{Account Balance}(a)$$

$$\text{Other Assets} = \sum_{s \in \text{assets},\; s.\text{is\_active} = 1 \;\land\; s.\text{include\_in\_net\_worth} = 1} s.\text{current\_value}$$

$$\text{Total Assets} = \text{Liquid Assets} + \text{Other Assets}$$

**Aturan Anti Double-Counting**:
1. Tabel `accounts` adalah satu-satunya sumber untuk aset likuid (Bank, E-Wallet, Cash, Savings). Pengguna **tidak boleh** mendaftarkan rekening bank/dompet yang sama di tabel `assets`. Pada UI form tambah Asset, hanya tersedia kategori non-likuid (`gold`, `stock`, `mutual_fund`, `crypto`, `vehicle`, `property`, `other`) disertai catatan informatif bahwa rekening kas/bank dikelola pada tab *Accounts*.
2. `financial_goals` **tidak pernah** ditambahkan ke `Total Assets` karena dana target tabungan sudah berada di dalam rekening (`accounts`) atau aset (`assets`).
3. Jika sebuah rekening memiliki saldo negatif (misal *overdraft*), saldo negatif tersebut tetap mengurangi `Liquid Assets` secara aljabar sehingga `Net Worth` tetap akurat.

---

### 3. Total Liabilities (Total Kewajiban)

$$\text{Total Liabilities} = \sum_{l \in \text{liabilities},\; l.\text{is\_active} = 1 \;\land\; l.\text{include\_in\_net\_worth} = 1} l.\text{remaining\_amount}$$

Catatan:
- `remaining_amount` selalu $\ge 0$.
- Ketika `remaining_amount` mencapai `0`, liabilitas dapat otomatis ditandai `is_active = 0` (lunas) atau ditampilkan pada arsip lunas.

---

### 4. Net Worth (Kekayaan Bersih)

$$\text{Net Worth} = \text{Total Assets} - \text{Total Liabilities}$$

- Net Worth **diperbolehkan bernilai negatif** apabila total kewajiban lebih besar daripada total aset (misal memiliki KPR/pinjaman besar di awal karier). UI wajib menampilkan tanda minus dengan jelas (`-Rp 25.000.000`).

---

### 5. Cash Flow (Periode Harian / Bulanan / Tahunan)

Untuk rentang waktu $[t_{\text{start}}, t_{\text{end}})$ (inklusif awal, eksklusif akhir):

$$\text{Total Income} = \sum_{\substack{t \in \text{transactions} \\ t.\text{type} = \text{'income'} \\ t_{\text{start}} \le t.\text{transaction\_date} < t_{\text{end}}}} t.\text{amount}$$

$$\text{Total Expense} = \sum_{\substack{t \in \text{transactions} \\ t.\text{type} = \text{'expense'} \\ t_{\text{start}} \le t.\text{transaction\_date} < t_{\text{end}}}} t.\text{amount}$$

$$\text{Net Cash Flow} = \text{Total Income} - \text{Total Expense}$$

- Transaksi bertipe `'transfer'` dikecualikan secara eksplisit dari kedua agregasi di atas.

---

### 6. Savings Rate (Rasio Tabungan)

$$\text{Savings Rate (\%)} = \begin{cases} \text{null (N/A)} & \text{jika } \text{Total Income} = 0 \\ \dfrac{\text{Total Income} - \text{Total Expense}}{\text{Total Income}} \times 100\% & \text{jika } \text{Total Income} > 0 \end{cases}$$

Evaluasi & tampilan:
- Jika `Total Income = 0` dan `Total Expense = 0` → tampilkan **`N/A`** (belum ada arus kas pada periode ini).
- Jika `Total Income = 0` dan `Total Expense > 0` → tampilkan **`N/A` (Defisit tanpa pemasukan)**; **jangan** membagi dengan nol (`Infinity` / `NaN` dilarang muncul di UI!).
- Jika `Total Expense > Total Income > 0` → hasil bernilai **negatif** (misal `-15,0%`), menandakan pengguna mengalami defisit pada periode tersebut.

---

### 7. Budget Usage & Overspending Indicator

Untuk suatu anggaran $b \in \text{budgets}$ pada periode `(year, month)`:
- Jika `b.category_id == NULL` (*Monthly Overall Budget*): $\text{Spent}(b)$ = total transaksi `'expense'` pada bulan `(year, month)` untuk seluruh kategori.
- Jika `b.category_id != NULL` (*Category Budget*): $\text{Spent}(b)$ = total transaksi `'expense'` pada bulan `(year, month)` dengan `category_id = b.category_id`.

$$\text{Remaining}(b) = b.\text{limit\_amount} - \text{Spent}(b)$$

$$\text{Budget Usage (\%)} = \dfrac{\text{Spent}(b)}{b.\text{limit\_amount}} \times 100\%$$

*(Catatan: `limit_amount` dijamin $> 0$ oleh constraint database dan validasi Domain).*

**Klasifikasi Status Budget**:
| Rentang `Budget Usage` | Status | Warna Semantik | Keterangan UI |
|---|---|---|---|
| `< 80%` | `on_track` (Aman) | Hijau / Primer | Menampilkan sisa anggaran (`Sisa Rp ...`) |
| `80%` s.d. `100%` | `warning` (Mendekati Batas) | Amber / Kuning | Peringatan mendekati batas |
| `> 100%` | `exceeded` (Melebihi Batas) | Merah | Menampilkan nominal kelebihan (`Melebihi Rp ...`), progress bar di-clamp visual pada 100% namun teks persentase tetap menampilkan angka aktual (misal `125%`) |

---

### 8. Financial Goal Progress

Untuk suatu target $g \in \text{financial\_goals}$:

$$\text{Collected}(g) = \max\left(0,\; \sum_{c \in \text{goal\_contributions},\; c.\text{goal\_id} = g.\text{id}} c.\text{amount}\right)$$

$$\text{Goal Progress (\%)} = \dfrac{\text{Collected}(g)}{g.\text{target\_amount}} \times 100\%$$

$$\text{Remaining Target}(g) = \max(0,\; g.\text{target\_amount} - \text{Collected}(g))$$

**Estimasi Tabungan Bulanan Dibutuhkan** (jika `target_date` diisi dan `Remaining Target > 0`):
- Hitung sisa bulan $m_{\text{rem}} = \text{ceil}(\text{daysUntil}(g.\text{target\_date}) / 30)$.
- Jika `target_date` sudah lewat ($\le$ hari ini) → tampilkan status **"Melewati tenggat"** (tanpa membagi dengan nol/negatif).
- Jika $m_{\text{rem}} \ge 1$ → $\text{Required Monthly} = \lceil \text{Remaining Target}(g) / m_{\text{rem}} \rceil$.

---

### 9. Asset Valuation Gain / Loss

Untuk setiap aset $s \in \text{assets}$:

$$\text{Unrealized Gain/Loss}(s) = s.\text{current\_value} - s.\text{purchase\_value}$$

$$\text{Return (\%)} = \begin{cases} \text{null (N/A)} & \text{jika } s.\text{purchase\_value} = 0 \\ \dfrac{s.\text{current\_value} - s.\text{purchase\_value}}{s.\text{purchase\_value}} \times 100\% & \text{jika } s.\text{purchase\_value} > 0 \end{cases}$$

---

## 10.3 Evaluasi Detail Edge Cases & Aturan Operasional

| Skenario Edge Case | Perilaku Sistem yang Wajib Diterapkan |
|---|---|
| **1. Income bernilai nol (`0`)** | `Savings Rate` mengembalikan `null` (ditampilkan `N/A`), tidak pernah menghasilkan `NaN`, `-Infinity`, atau crash pembagian nol. Perbandingan pertumbuhan MoM (`(current - prev) / prev`) juga mengembalikan `null` jika periode pembanding = `0`. |
| **2. Nominal nol atau negatif pada form transaksi/budget/goal** | Ditolak pada validasi Form UI dan Domain Use Case (`ValidationException`), serta ditolak pada level SQLite (`CHECK(amount > 0)`). |
| **3. Saldo rekening tidak mencukupi saat Expense / Transfer** | Pada aplikasi personal finance offline, pengguna sering mencatat transaksi secara retrospektif (mencatat pengeluaran dulu baru pemasukan). Oleh karena itu, sistem **menampilkan peringatan lunak (*soft warning*)** bahwa saldo rekening akan menjadi negatif, namun **tetap mengizinkan penyimpanan** setelah dikonfirmasi (tidak memblokir secara kaku) agar tidak menghambat pencatatan riil. |
| **4. Transfer ke rekening yang sama** | **Diblokir keras** di UI (rekening asal otomatis disembunyikan/disabled di pilihan rekening tujuan), di Domain Use Case, dan di SQLite (`CHECK(to_account_id != account_id)`). |
| **5. Biaya admin pada Transfer** | Jika pengguna mengisi kolom opsional "Biaya Admin" pada form Transfer (misal Rp 2.500), sistem secara atomik dalam 1 SQLite transaction menyimpan: (a) 1 baris `transfer` senilai pokok transfer, dan (b) 1 baris `expense` senilai biaya admin pada rekening asal dengan kategori sistem `"Biaya Admin"`. Dengan demikian saldo rekening, total expense, dan laporan tetap 100% konsisten. |
| **6. Transaksi dihapus** | Karena saldo rekening, cash flow, budget usage, dan laporan dihitung secara *derived* dari tabel `transactions`, penghapusan transaksi otomatis memperbarui seluruh metrik melalui Drift reactive `Stream`. **Khusus jika transaksi terhubung ke `liability_payments` atau `goal_contributions`**: sistem menampilkan peringatan khusus dan dalam 1 SQLite transaction menanyakan/mengeksekusi pembalikan terkait (jika payment dihapus, `liabilities.remaining_amount` dikembalikan sebesar `principal_amount`; jika hanya transaksi dihapus dengan `ON DELETE SET NULL`, atau lebih konsisten: saat menghapus `liability_payment` / `goal_contribution` diberikan opsi ikut menghapus transaksi tertaut, dan sebaliknya saat menghapus transaksi tertaut diberikan dialog eksplisit apakah ikut membatalkan catatan pembayaran utang/kontribusi goal). |
| **7. Transaksi lama diedit (ubah nominal, tipe, rekening, tanggal lintas bulan, atau kategori)** | Perubahan dieksekusi melalui `UPDATE` tervalidasi. Karena seluruh kalkulasi (saldo, cash flow, budget bulan lama & bulan baru, laporan) bersifat *derived*, seluruh perubahan otomatis akurat pada kedua periode dan kedua rekening terdampak. Validasi tipe wajib memastikan bila `type` berubah dari `expense` ke `transfer`, `category_id` diset `NULL` dan `to_account_id` wajib diisi (begitu pula sebaliknya). |
| **8. Rekening dinonaktifkan (`is_active = 0`)** | Rekening disembunyikan dari pemilih rekening pada form transaksi baru, tetapi tetap muncul di daftar riwayat transaksi historis dan filter. Jika saldo rekening $\neq 0$ saat hendak dinonaktifkan, UI menampilkan dialog peringatan dengan saran memindahkan saldo via Transfer terlebih dahulu atau mengubah `include_in_net_worth`. Rekening yang sudah memiliki transaksi **tidak boleh dihapus permanen** (`ON DELETE RESTRICT`). |
| **9. Aset mengalami perubahan nilai (Asset Valuation)** | Setiap update valuasi menyisipkan baris baru ke `asset_valuations` dalam 1 SQLite transaction, lalu menghitung ulang `assets.current_value` berdasarkan baris `asset_valuations` dengan **`valuation_date DESC, created_at DESC LIMIT 1`**. Dengan cara ini, apabila pengguna memasukkan valuasi *backdated* (tanggal lampau), nilai `current_value` terkini **tidak tertimpa secara keliru** oleh data masa lalu! |
| **10. Liabilitas mengalami pembayaran sebagian / pelunasan / overpayment** | Saat mencatat pembayaran di `liability_payments`: `principal_amount` tidak boleh melebihi `liabilities.remaining_amount` (validasi mencegah *overpayment* negatif). Dalam 1 SQLite transaction: (a) insert `liability_payments`, (b) kurangi `liabilities.remaining_amount -= principal_amount` (bila menjadi `0`, tawarkan menandai lunas), (c) jika pengguna memilih "Potong dari Rekening", insert `transactions` (`type = 'expense'`, `amount = principal_amount + interest_amount`, kategori sistem `"Pembayaran Utang"`). Efek Net Worth: pembayaran pokok menetralkan turunnya kas dengan turunnya utang ($\Delta \text{Net Worth} = 0$), sedangkan porsi bunga menurunkan Net Worth secara akurat. |
| **11. Net Worth Snapshot pada perubahan transaksi masa lalu** | Snapshot historis (`net_worth_snapshots`) merekam kondisi aktual pada tanggal pembuatannya. Pada hari berjalan, sistem memperbarui snapshot hari ini (*upsert* berdasarkan `snapshot_date`) secara otomatis saat ada perubahan signifikan atau saat aplikasi dibuka di hari/bulan baru. Pengguna juga dapat memicu "Rekam Snapshot Hari Ini" secara manual. |
| **12. Eksekusi Recurring Transaction pada tanggal ujung bulan (misal tgl 31)** | Jika jadwal bulanan dimulai tanggal 31 Januari, eksekusi Februari jatuh pada tanggal terakhir bulan Februari (28 atau 29 pada tahun kabisat), lalu Maret kembali ke tanggal 31 (berdasarkan hari referensi dari `start_date`, bukan menggeser permanen ke tanggal 28). Jika aplikasi tidak dibuka selama 3 bulan, *catch-up engine* mengeksekusi jadwal yang terlewat secara berurutan dalam transaksi atomik dan memperbarui `next_run_date` (dicegah duplikasi dengan cek `(recurring_id, transaction_date)`). |
| **13. Kategori dihapus** | Jika kategori belum pernah dipakai oleh `transactions`, `budgets`, atau `recurring_transactions` dan `is_system = 0`, boleh dihapus permanen. Jika sudah dipakai, penghapusan diblokir oleh `ON DELETE RESTRICT` dan UI menawarkan aksi **Arsipkan (`is_active = 0`)**. |
