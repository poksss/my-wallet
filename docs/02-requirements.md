# 2–4. Product, Functional, dan Non-Functional Requirements

Dokumen ini mendefinisikan kebutuhan produk, fungsionalitas setiap modul, prioritas rilis (`P0` = MVP wajib, `P1` = Pasca-MVP, `P2` = Pengembangan lanjutan), serta standar kualitas non-fungsional aplikasi.

---

## 2. Product Requirements

### 2.1 Masalah yang Diselesaikan
Pengguna individu sering mencatat pengeluaran di catatan terpisah, saldo tersebar di berbagai rekening bank dan e-wallet, serta memiliki aset (emas/investasi) maupun cicilan tanpa visibilitas menyeluruh terhadap **kekayaan bersih (*Net Worth*)** dan **arus kas (*Cash Flow*)** yang akurat.

### 2.2 Nilai Utama Produk
1. **Kecepatan Pencatatan**: Mencatat transaksi harian harus dapat diselesaikan dalam ≤ 4 interaksi (ketukan) dari halaman utama.
2. **Akurasi Finansial Absolut**: Tidak ada kesalahan pembulatan nominal, tidak ada *double counting* antara rekening dan aset, serta setiap perubahan/penghapusan transaksi langsung merefleksikan kondisi keuangan terkini.
3. **Visibilitas Menyeluruh**: Pengguna dapat melihat kesehatan finansial dalam satu layar (*Dashboard*): Net Worth, Cash Flow, rasio tabungan, progres anggaran, dan tren historis.
4. **Kedaulatan & Keamanan Data**: Data 100% milik pengguna di perangkat lokal, terenkripsi, terlindungi PIN/Biometrik, dan mudah dicadangkan serta dipulihkan kapan saja.

### 2.3 Klasifikasi Prioritas
- **P0 (MVP)**: Fitur inti agar aplikasi langsung dapat dipakai harian secara akurat dan aman untuk pencatatan transaksi, manajemen rekening, ringkasan dashboard, dan backup dasar.
- **P1 (Post-MVP)**: Fitur perencanaan keuangan lanjutan, analitik mendalam, manajemen aset & liabilitas, target keuangan, keamanan lanjutan, dan laporan lengkap.
- **P2 (Advanced / Future)**: Peningkatan produktivitas lanjutan seperti *split transaction*, otomatisasi *recurring transaction* kompleks, *custom payday cycle*, dan analitik komparatif multi-tahun.

---

## 3. Functional Requirements

### 3.1 Modul A — Dashboard (`FR-DASH`)

| ID | Kebutuhan Fungsional | Prioritas | Catatan / Aturan |
|---|---|---|---|
| `FR-DASH-01` | Menampilkan kartu ringkasan **Total Net Worth** dan **Total Account Balance**. | P0 | Pada MVP sebelum modul Assets/Liabilities aktif, Net Worth setara dengan Total Account Balance (yang masuk Net Worth). |
| `FR-DASH-02` | Menampilkan **Total Income**, **Total Expense**, dan **Monthly Cash Flow** (`Income - Expense`) untuk periode terpilih. | P0 | Tidak memasukkan transaksi bertipe `transfer`. |
| `FR-DASH-03` | Mendukung pemilihan periode ringkasan (Harian, Bulanan, Tahunan) untuk metrik arus kas dan grafik terkait. | P0 (Bulanan) / P1 (Harian & Tahunan) | Default saat membuka aplikasi adalah bulan berjalan (*Current Month*). |
| `FR-DASH-04` | Menampilkan grafik **Income vs Expense Chart** (perbandingan tren bulanan). | P1 | Menggunakan `fl_chart` (bar chart / grouped bar chart). |
| `FR-DASH-05` | Menampilkan **Expense Breakdown** berdasarkan kategori (donut/pie chart + daftar persentase teratas). | P0 | Hanya menghitung transaksi `expense` pada periode aktif. |
| `FR-DASH-06` | Menampilkan daftar **Recent Transactions** (5–10 transaksi terbaru) dengan akses cepat ke detail atau daftar lengkap. | P0 | Diurutkan berdasarkan `transaction_date DESC, created_at DESC`. |
| `FR-DASH-07` | Menampilkan ringkasan **Budget Progress** bulan berjalan (overall & kategori yang mendekati/melewati batas). | P1 | Menampilkan indikator peringatan saat penggunaan ≥ 80% dan > 100%. |
| `FR-DASH-08` | Menampilkan grafik **Net Worth History** (tren kekayaan bersih dari waktu ke waktu). | P1 | Mengambil data dari `net_worth_snapshots` (titik bulanan/historis) ditambah titik *live* hari ini. |

---

### 3.2 Modul B — Transaction Management (`FR-TXN`)

| ID | Kebutuhan Fungsional | Prioritas | Catatan / Aturan |
|---|---|---|---|
| `FR-TXN-01` | Mencatat transaksi baru dengan 3 jenis: **Income**, **Expense**, dan **Transfer**. | P0 | Nominal wajib bilangan bulat positif (`> 0`). |
| `FR-TXN-02` | Mengedit transaksi yang sudah ada (nominal, tipe, rekening asal/tujuan, kategori, tanggal, catatan). | P0 | Perubahan harus langsung memperbarui saldo rekening, budget, dan laporan terkait. |
| `FR-TXN-03` | Menghapus transaksi dengan konfirmasi pengguna. | P0 | Penghapusan mengembalikan efek transaksi terhadap saldo, arus kas, budget, dan relasi (misal kontribusi goal/pembayaran utang jika terkait). |
| `FR-TXN-04` | Menampilkan riwayat transaksi dikelompokkan berdasarkan tanggal dengan ringkasan subtotal harian. | P0 | Mendukung *pagination / lazy loading* untuk ribuan transaksi. |
| `FR-TXN-05` | Memfilter riwayat transaksi berdasarkan **rentang tanggal**, **kategori**, **rekening**, dan **jenis transaksi**. | P0 | Filter dapat dikombinasikan secara bersamaan. |
| `FR-TXN-06` | Mencari transaksi berdasarkan kata kunci pada catatan (`note`), nama kategori, atau nama rekening. | P0 | Pencarian lokal cepat (*debounced query*). |
| `FR-TXN-07` | Mengelola kategori transaksi (CRUD kategori custom untuk Income & Expense, plus kategori default bawaan). | P0 | Kategori sistem/default tidak boleh dihapus jika masih dipakai transaksi (gunakan nonaktifkan atau lindungi referential integrity). |
| `FR-TXN-08` | Mengelola **Recurring Transactions** (jadwal transaksi rutin harian/mingguan/bulanan/tahunan). | P1 | Menghasilkan transaksi otomatis saat jatuh tempo dibuka aplikasi, atau mode konfirmasi manual. |
| `FR-TXN-09` | Kesiapan arsitektur untuk **Split Transaction** (1 transaksi terbagi ke beberapa kategori). | P2 | Tidak diimplementasikan pada MVP, namun desain skema dan domain disiapkan agar tidak memerlukan *breaking refactor*. |

**Aturan Bisnis Wajib Modul B:**
- `Income` menambah saldo rekening tujuan (`account_id`).
- `Expense` mengurangi saldo rekening sumber (`account_id`).
- `Transfer` mengurangi saldo rekening asal (`account_id`) dan menambah saldo rekening tujuan (`to_account_id`) dengan nominal identik.
- `Transfer` **tidak boleh** dihitung sebagai `Income` maupun `Expense` di Dashboard, Budget, maupun Reports.
- `Transfer` tidak boleh memiliki `account_id == to_account_id`.

---

### 3.3 Modul C — Accounts & Wallets (`FR-ACC`)

| ID | Kebutuhan Fungsional | Prioritas | Catatan / Aturan |
|---|---|---|---|
| `FR-ACC-01` | CRUD rekening (nama, tipe: Bank Account, E-Wallet, Cash, Savings Account, warna/ikon, catatan). | P0 | Nama rekening wajib diisi dan tidak kosong. |
| `FR-ACC-02` | Menetapkan **Opening Balance** (saldo awal) saat pembuatan rekening. | P0 | Dapat diubah kemudian dengan peringatan bahwa perubahan saldo awal memengaruhi saldo saat ini dan kalkulasi historis. |
| `FR-ACC-03` | Menampilkan **Current Balance** tiap rekening serta total saldo seluruh rekening aktif. | P0 | Dihitung secara konsisten dari `opening_balance` + mutasi transaksi. |
| `FR-ACC-04` | Menampilkan **Account Detail** lengkap dengan ringkasan total masuk/keluar dan riwayat transaksi khusus rekening tersebut. | P0 | Termasuk transaksi transfer masuk (`to_account_id`) dan keluar (`account_id`). |
| `FR-ACC-05` | Mengaktifkan dan menonaktifkan (arsip) rekening tanpa menghapus riwayat transaksi. | P0 | Rekening nonaktif disembunyikan dari pilihan input transaksi baru, namun tetap tampil di bagian arsip & laporan historis. |
| `FR-ACC-06` | Opsi `include_in_net_worth` per rekening (default: aktif/true). | P0 | Berguna jika pengguna memiliki rekening titipan yang tidak ingin dihitung ke kekayaan pribadi. |

---

### 3.4 Modul D — Budget Management (`FR-BDG`)

| ID | Kebutuhan Fungsional | Prioritas | Catatan / Aturan |
|---|---|---|---|
| `FR-BDG-01` | Menetapkan **Monthly Overall Budget** (batas pengeluaran total per bulan). | P1 | Bersifat opsional; satu nilai batas per kombinasi `(year, month)`. |
| `FR-BDG-02` | Menetapkan **Category Budget** (batas pengeluaran per kategori Expense per bulan). | P1 | Hanya berlaku untuk kategori bertipe `expense`. |
| `FR-BDG-03` | Menampilkan **Budget Progress** (nominal terpakai, sisa anggaran, persentase pemakaian). | P1 | Menghitung total transaksi `expense` sesuai bulan dan kategori. |
| `FR-BDG-04` | Menampilkan **Overspending Indicator** (status aman < 80%, peringatan 80%–100%, melebihi batas > 100%). | P1 | Visualisasi warna semantik dan nominal kelebihan pengeluaran (*over budget amount*). |
| `FR-BDG-05` | Menampilkan **Budget History** (perbandingan realisasi terhadap anggaran bulan-bulan sebelumnya) dan fitur salin anggaran dari bulan lalu. | P1 | Memudahkan pengguna mengevaluasi disiplin anggaran bulanan. |

---

### 3.5 Modul E — Assets & Liabilities (`FR-NET`)

| ID | Kebutuhan Fungsional | Prioritas | Catatan / Aturan |
|---|---|---|---|
| `FR-NET-01` | CRUD **Assets** non-likuid (Emas, Saham, Reksa Dana, Crypto, Kendaraan, Properti, Lainnya). | P1 | Rekening bank/e-wallet/tunai ditampilkan otomatis dari Modul Accounts untuk mencegah *double counting*. |
| `FR-NET-02` | Pencatatan **Asset Valuation** (memperbarui nilai taksiran aset saat ini) dan melihat **Asset History** (riwayat perubahan nilai aset). | P1 | Setiap perubahan valuasi tersimpan di tabel `asset_valuations` beserta tanggal pencatatan. |
| `FR-NET-03` | CRUD **Liabilities** (Pinjaman, Cicilan, Kartu Kredit, Utang Pribadi) mencakup nominal awal, sisa utang (*Outstanding Debt*), dan tanggal jatuh tempo (opsional). | P1 | Sisa utang tidak boleh bernilai negatif. |
| `FR-NET-04` | Mencatat **Pembayaran Liabilitas** (sebagian atau lunas) dengan opsi menghubungkan ke rekening pembayaran. | P1 | Mengurangi `remaining_amount` pada liabilitas dan (jika dipilih) membuat transaksi keluar secara atomik. |
| `FR-NET-05` | Perhitungan otomatis **Total Assets**, **Total Liabilities**, dan **Net Worth** serta perekaman **Net Worth Snapshots**. | P1 | Snapshot tersimpan berkala (otomatis akhir bulan/saat aplikasi dibuka di bulan baru atau manual) untuk grafik *Net Worth History*. |

---

### 3.6 Modul F — Financial Goals (`FR-GOL`)

| ID | Kebutuhan Fungsional | Prioritas | Catatan / Aturan |
|---|---|---|---|
| `FR-GOL-01` | CRUD target tabungan (nama target, nominal target, tanggal target, ikon/catatan, rekening terkait opsional). | P1 | Nominal target wajib `> 0`. |
| `FR-GOL-02` | Menambah dan mengelola **Kontribusi Target** (baik pencatatan alokasi virtual maupun terkait transaksi transfer ke rekening tabungan). | P1 | Tidak dihitung ganda ke Total Assets karena dana sudah tercermin di rekening/aset. |
| `FR-GOL-03` | Menampilkan **Progress Tracking** (persentase tercapai, sisa nominal, estimasi tabungan bulanan yang dibutuhkan hingga target tanggal). | P1 | Menangani kondisi tanggal target sudah lewat atau target sudah tercapai (≥ 100%). |
| `FR-GOL-04` | Menandai target selesai (*Completed*) dan menampilkan **Riwayat Pencapaian** (*Completed Goals Archive*). | P1 | Mencatat timestamp pencapaian target (`completed_at`). |

---

### 3.7 Modul G — Reports & Analytics (`FR-RPT`)

| ID | Kebutuhan Fungsional | Prioritas | Catatan / Aturan |
|---|---|---|---|
| `FR-RPT-01` | **Monthly Financial Report** (ringkasan pemasukan, pengeluaran, net cash flow, savings rate, top kategori, perbandingan terhadap bulan lalu). | P1 | Menghitung persentase perubahan (*MoM change*) dengan aman terhadap pembagi nol. |
| `FR-RPT-02` | **Yearly Financial Report** (ringkasan agregasi 12 bulan, rata-rata pemasukan/pengeluaran bulanan, total tabungan tahunan). | P1 | Menampilkan grafik tren 12 bulan. |
| `FR-RPT-03` | **Income Analysis & Expense Analysis** termasuk **Category Breakdown** detail dengan *drill-down* ke daftar transaksi kategori tersebut. | P1 | Memudahkan audit pos pengeluaran terbesar. |
| `FR-RPT-04` | **Spending Trends** (tren pengeluaran 6 atau 12 bulan terakhir, keseluruhan atau per kategori). | P1 | Membantu mendeteksi kenaikan gaya hidup (*lifestyle inflation*). |
| `FR-RPT-05` | **Savings Rate** (persentase pendapatan yang berhasil ditabung pada periode terpilih). | P1 | Menangani kasus Income = 0 atau Expense > Income secara eksplisit. |
| `FR-RPT-06` | **Net Worth Trends** (grafik pertumbuhan aset, liabilitas, dan kekayaan bersih historis). | P1 | Mengambil dari `net_worth_snapshots` + data aktual saat ini. |
| `FR-RPT-07` | **CSV Report Export** (ekspor transaksi atau ringkasan laporan berdasarkan rentang tanggal ke file `.csv` melalui SAF). | P1 | Kompatibel dibuka di Excel/Google Sheets (UTF-8 dengan BOM opsional dan escaping standar RFC 4180). |

---

### 3.8 Modul Pendukung — Security, Backup & Settings (`FR-SEC`, `FR-BKP`)

| ID | Kebutuhan Fungsional | Prioritas | Catatan / Aturan |
|---|---|---|---|
| `FR-SEC-01` | Kunci aplikasi menggunakan **PIN** (6 digit) dengan fitur ubah PIN. | P1 (Pre-Release Wajib) | PIN disimpan dalam bentuk hash + salt kuat, bukan plaintext. |
| `FR-SEC-02` | Autentikasi **Biometrik** (Sidik Jari / Face Unlock Android) sebagai alternatif cepat setelah PIN aktif. | P1 | Menggunakan `local_auth`; tetap memiliki fallback ke PIN. |
| `FR-SEC-03` | **App Lifecycle Locking** (otomatis mengunci aplikasi setelah berada di background melewati jeda waktu tertentu, misal segera / 30 detik / 1 menit / 5 menit). | P1 | Dapat dikonfigurasi di Settings. |
| `FR-SEC-04` | **Database Encryption** menggunakan SQLCipher dengan kunci acak 256-bit yang disimpan di Android Keystore. | P0 (Arsitektur) / P1 (Rilis) | Diaktifkan pada lapisan database agar data lokal tidak tersimpan plaintext. |
| `FR-BKP-01` | **Manual Backup (JSON Export)** ke lokasi pilihan pengguna via Android Storage Access Framework (SAF). | P0 | Memastikan data aman sejak versi MVP dapat dipakai. |
| `FR-BKP-02` | **Restore Data (JSON Import)** dengan validasi skema, validasi integritas/checksum, dan eksekusi atomik. | P0 | Gagal restore tidak boleh merusak data eksisting (*rollback*). |
| `FR-BKP-03` | **Backup Terenkripsi** (opsional/rekomendasi proteksi passphrase AES-256-GCM pada file backup JSON). | P1 | Melindungi file backup apabila disimpan di Google Drive/SD card/folder publik. |
| `FR-BKP-04` | **Automatic Local Backup** berkala (retensi 5–7 file terbaru) ke folder yang diberi izin pengguna via SAF atau direktori dokumen lokal. | P1 | Mencegah kehilangan data bila pengguna lupa melakukan backup manual. |
| `FR-SET-01` | Pengaturan tampilan **Light Mode / Dark Mode / System Default** serta opsi **Privacy Mode** (sembunyikan nominal dengan `Rp ••••••`). | P0 (Theme) / P1 (Privacy Mode) | Meningkatkan kenyamanan penggunaan di tempat umum. |

---

## 4. Non-Functional Requirements

| ID | Kategori | Spesifikasi Target | Cara Verifikasi |
|---|---|---|---|
| `NFR-PERF-01` | **Startup Time** | Cold start hingga layar utama/lock screen tampil < 1,5 detik pada perangkat Android kelas menengah (RAM 4 GB). | Flutter DevTools performance profiling pada release build. |
| `NFR-PERF-02` | **Query Responsiveness** | Agregasi dashboard (saldo, cash flow, breakdown kategori) dengan 10.000 baris transaksi selesai dalam < 100 ms. | Benchmark test SQLite/Drift dengan dataset sintetis 10.000 transaksi. |
| `NFR-PERF-03` | **UI Smoothness** | Scrolling riwayat transaksi dan interaksi grafik berjalan stabil di 60 fps (tanpa jank > 16 ms frame build time). | DevTools frame rendering profiler pada list panjang. |
| `NFR-REL-01` | **Data Integrity & Atomicity** | Seluruh operasi multi-tabel (transfer, pembayaran liabilitas, kontribusi goal, restore backup) wajib berjalan dalam SQLite transaction (`BEGIN ... COMMIT/ROLLBACK`) dengan `PRAGMA foreign_keys = ON`. | Integration test simulasi kegagalan di tengah operasi. |
| `NFR-REL-02` | **Numerical Accuracy** | 0% *floating-point rounding error* untuk seluruh nilai Rupiah (100% menggunakan integer 64-bit untuk penyimpanan dan agregasi). | Unit test skenario nominal besar (miliaran/triliunan) dan agregasi ribuan baris. |
| `NFR-REL-03` | **Zero Data Loss on Migration** | Upgrade skema database di masa depan wajib mempertahankan 100% data pengguna melalui Drift schema migration yang teruji. | Automated Drift schema migration test antar versi. |
| `NFR-SEC-01` | **Data-at-Rest Protection** | File database SQLite lokal terenkripsi (SQLCipher AES-256) dan kunci enkripsi disimpan di Android Keystore (`flutter_secure_storage`). | Inspeksi file `.db` memastikan header bukan plaintext `SQLite format 3`. |
| `NFR-SEC-02` | **Screen Privacy** | Menonaktifkan screenshot / preview app switcher (`FLAG_SECURE`) saat aplikasi terkunci atau ketika opsi keamanan aktif. | Pengujian manual app switcher dan screenshot di perangkat Android. |
| `NFR-SEC-03` | **Zero Network Exposure** | Aplikasi tidak meminta izin `INTERNET` pada `AndroidManifest.xml` (release build) untuk menjamin data tidak pernah dikirim keluar perangkat secara tidak sengaja. | Pemeriksaan manifest final pada release APK/AAB. |
| `NFR-USA-01` | **Readability** | Seluruh nominal uang menggunakan pemisah ribuan yang konsisten (`Rp 1.250.000`) dan *tabular figures* agar angka sejajar vertikal. | UI review pada layar kecil (360dp width) hingga layar besar. |
| `NFR-USA-02` | **Accessibility** | Kontras warna memenuhi standar WCAG AA (≥ 4,5:1 untuk teks normal), ukuran target sentuh minimal 48×48 dp, dan mendukung *font scaling*. | Pemeriksaan tema Light & Dark mode serta skala font 1.3×. |
| `NFR-CMP-01` | **Android Compatibility** | Mendukung minimal **Android 8.0 (API 26)** hingga versi Android stabil terbaru, arsitektur `arm64-v8a` dan `armeabi-v7a`. | Pengujian pada emulator/perangkat API 26 dan API 34/35. |
| `NFR-MNT-01` | **Maintainability** | Pemisahan jelas antar layer, kode dapat diuji secara unit tanpa perangkat Android, dan *code generation* (`drift_dev`, `riverpod_generator` bila dipakai) terdokumentasi rapi. | Code review, `flutter analyze` bebas warning, cakupan unit test domain ≥ 85%. |
