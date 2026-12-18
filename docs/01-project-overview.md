# 1. Project Overview — Personal Finance Dashboard (Android)

## 1.1 Ringkasan Proyek

**Personal Finance Dashboard** (nama sementara) adalah aplikasi mobile Android *single-user* dan *offline-first* untuk mencatat, mengelola, memantau, dan menganalisis kondisi keuangan pribadi secara menyeluruh.

Berbeda dengan aplikasi *expense tracker* sederhana yang hanya berfokus pada pencatatan pemasukan dan pengeluaran harian, aplikasi ini dirancang sebagai **pusat kendali keuangan pribadi (Personal Finance Management Dashboard)** yang menyatukan:
- Arus kas harian dan bulanan (*Cash Flow*).
- Pengelolaan rekening dan dompet (*Accounts & Wallets*).
- Perencanaan anggaran (*Budget Management*).
- Pelacakan kekayaan bersih melalui aset dan kewajiban (*Assets, Liabilities & Net Worth*).
- Perencanaan target tabungan (*Financial Goals*).
- Analitik dan pelaporan keuangan (*Reports & Analytics*).

---

## 1.2 Prinsip Utama & Batasan Proyek

| Prinsip | Penjelasan | Implikasi Arsitektur |
|---|---|---|
| **Single User** | Digunakan secara eksklusif oleh satu pemilik perangkat. | Tidak membutuhkan registrasi akun, multi-tenant schema, role/permission, atau kolom `user_id` di tabel database. |
| **Android Only** | Target platform hanya Android (minimal Android 8.0 / API 26, target SDK terbaru). | Dapat memanfaatkan fitur spesifik Android secara optimal seperti Android Keystore, BiometricPrompt, Storage Access Framework (SAF), dan `FLAG_SECURE`. |
| **Offline-First** | Seluruh fungsi utama berjalan 100% tanpa koneksi internet. | Tidak ada dependency pada API eksternal, tidak ada mekanisme *cloud sync conflict resolution*, dan respons antarmuka instan. |
| **Tanpa Backend / Server** | Tidak menggunakan server, database cloud, atau layanan hosting. | Nol biaya operasional server dan privasi data maksimal; namun keamanan lokal serta backup sepenuhnya menjadi tanggung jawab aplikasi. |
| **Local Persistent Storage** | Seluruh data finansial disimpan di perangkat menggunakan SQLite + Drift. | Integritas data, enkripsi database lokal, dan strategi migrasi skema menjadi prioritas utama. |
| **Backup & Restore Mandiri** | Data dapat diekspor, disimpan di luar ruang penyimpanan internal aplikasi, dan dipulihkan. | Wajib menyediakan format backup tervalidasi (JSON) dan laporan portabel (CSV) melalui Android SAF. |
| **Maintainable & Extensible** | Mudah dikembangkan oleh developer tunggal maupun AI coding agent. | Menggunakan Clean Architecture ringan berbasis fitur (*feature-based*) tanpa *overengineering*. |

---

## 1.3 Status Repository Saat Ini

Berdasarkan pemeriksaan awal pada workspace proyek (`c:\Personal\wall\MyWallet`), kondisi saat ini adalah:
- **Greenfield Project**: Direktori proyek masih kosong; belum terdapat struktur proyek Flutter, file `pubspec.yaml`, maupun konfigurasi platform Android.
- **Fase Saat Ini**: Tahap analisis kebutuhan, perancangan arsitektur, desain database, spesifikasi UI/UX, keamanan, pengujian, dan penyusunan *implementation roadmap* sebelum penulisan kode dimulai.

---

## 1.4 Asumsi & Klarifikasi Kebutuhan

Beberapa detail operasional belum didefinisikan secara eksplisit pada dokumen kebutuhan awal. Agar desain database, *business logic*, dan implementasi tetap konsisten, berikut asumsi yang ditetapkan dan dapat disesuaikan sebelum fase implementasi:

| ID | Area | Asumsi yang Ditetapkan | Alasan & Dampak |
|---|---|---|---|
| **ASM-01** | Mata Uang | Aplikasi pada fase awal berfokus pada satu mata uang, yaitu **Rupiah Indonesia (IDR)** tanpa pecahan sen. | Memungkinkan penyimpanan nominal menggunakan `INTEGER` (64-bit) penuh tanpa risiko presisi *floating-point* dan tanpa kompleksitas kurs mata uang. Kolom `currency_code` (default `'IDR'`) tetap dicadangkan di `app_settings` untuk kesiapan jangka panjang. |
| **ASM-02** | Siklus Bulan Anggaran | Periode bulanan standar menggunakan bulan kalender (tanggal 1 hingga akhir bulan). | Menjaga konsistensi agregasi laporan bulanan dan budget. Dukungan *custom payday cycle* (misal tanggal 25–24) dicatat sebagai pengembangan lanjutan (P2). |
| **ASM-03** | Zona Waktu | Aplikasi berjalan pada zona waktu lokal perangkat pengguna, namun timestamp event disimpan dalam UTC (Unix epoch ms) dan tanggal kalender murni disimpan dalam format ISO `YYYY-MM-DD`. | Mencegah pergeseran tanggal transaksi atau periode budget apabila pengguna bepergian lintas zona waktu (WIB/WITA/WIT atau luar negeri). |
| **ASM-04** | Sumber Kebenaran Aset Likuid | Seluruh rekening kas/bank/e-wallet dikelola pada modul **Accounts**, sedangkan modul **Assets** khusus menyimpan aset non-likuid/investasi/fisik (emas, saham, kripto, kendaraan, properti). | Mencegah *double counting* pada perhitungan Total Assets dan Net Worth. |
| **ASM-05** | Sumber Saldo Rekening | Saldo rekening dihitung secara deterministik dari `opening_balance` ditambah seluruh mutasi transaksi terkait (*derived balance* melalui query/view terindeks). | Menghilangkan risiko ketidaksinkronan (*balance drift*) saat transaksi lama diedit, dihapus, atau saat data di-restore. |
| **ASM-06** | Transaksi Berulang | `recurring_transactions` dijalankan saat aplikasi dibuka (*on-app-resume / startup catch-up*) dan opsional dengan pengingat lokal, bukan melalui server *cron job*. | Realistis untuk aplikasi Android offline tanpa melanggar pembatasan *background execution* (Doze mode / battery optimization) di Android modern. |
| **ASM-07** | Valuasi Aset | Valuasi aset seperti saham, emas, atau kripto diperbarui secara manual oleh pengguna (tidak mengambil *live market price* dari internet). | Konsisten dengan prinsip *offline-first* dan tanpa backend/API eksternal. |
| **ASM-08** | Bahasa Antarmuka | Antarmuka aplikasi direncanakan mendukung Bahasa Indonesia sebagai bahasa utama (format angka `Rp 1.500.000` menggunakan `intl` locale `id_ID`). | Sesuai dengan konteks pengguna Rupiah; seluruh string UI sebaiknya dipusatkan agar mudah dilokalisasi jika diperlukan. |

---

## 1.5 Indeks Dokumentasi Perencanaan

Dokumen perencanaan implementasi ini dibagi menjadi 10 dokumen terstruktur yang saling konsisten dan mencakup seluruh 18 topik utama serta panduan evolusi database jangka panjang:

| No | Dokumen | Cakupan Bagian |
|---|---|---|
| 01 | [01-project-overview.md](file:///c:/Personal/wall/MyWallet/docs/01-project-overview.md) | 1. Project Overview, Asumsi, dan Indeks Dokumentasi |
| 02 | [02-requirements.md](file:///c:/Personal/wall/MyWallet/docs/02-requirements.md) | 2. Product Requirements, 3. Functional Requirements, 4. Non-Functional Requirements |
| 03 | [03-architecture.md](file:///c:/Personal/wall/MyWallet/docs/03-architecture.md) | 5. Technology Stack Evaluation, 6. System Architecture, 7. Folder Structure |
| 04 | [04-database-design.md](file:///c:/Personal/wall/MyWallet/docs/04-database-design.md) | 8. Database Schema, 9. Entity Relationship Diagram (Mermaid) |
| 05 | [05-business-logic.md](file:///c:/Personal/wall/MyWallet/docs/05-business-logic.md) | 10. Business Logic & Financial Formulas, Aturan Anti Double-Counting, Edge Cases |
| 06 | [06-ui-ux-specification.md](file:///c:/Personal/wall/MyWallet/docs/06-ui-ux-specification.md) | 11. UI/UX Specification, Navigasi, Daftar Halaman, dan Alur Utama |
| 07 | [07-security-and-backup.md](file:///c:/Personal/wall/MyWallet/docs/07-security-and-backup.md) | 12. Security Strategy, 13. Backup & Restore Strategy |
| 08 | [08-testing-strategy.md](file:///c:/Personal/wall/MyWallet/docs/08-testing-strategy.md) | 14. Testing Strategy (Unit, Integration, Migration, Edge Cases) |
| 09 | [09-implementation-roadmap.md](file:///c:/Personal/wall/MyWallet/docs/09-implementation-roadmap.md) | 15. Implementation Roadmap, 16. MVP Scope, 17. Acceptance Criteria, 18. Technical Risks & Recommendations |
| 10 | [10-database-evolution.md](file:///c:/Personal/wall/MyWallet/docs/10-database-evolution.md) | Database Evolution, Schema Version & Migration History, Migration Strategy & Testing, Data Compatibility, & Long-Term Design |
