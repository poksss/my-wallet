# 14. Testing Strategy

Untuk aplikasi pengelolaan keuangan pribadi, **akurasi perhitungan dan integritas data** bersifat absolut. Strategi pengujian difokuskan pada piramida pengujian yang cepat, deterministik, dan dapat dijalankan secara otomatis tanpa bergantung pada jaringan atau server eksternal.

---

## 14.1 Piramida & Pendekatan Pengujian

| Lapisan Uji | Proporsi Target | Alat & Lingkungan | Fokus Utama |
|---|---|---|---|
| **Unit Testing** | ~60% | `flutter_test` (Pure Dart VM) | Rumus finansial, validasi domain, pemformatan Rupiah/tanggal, kalkulasi rasio, serializer JSON/CSV, kriptografi PIN & backup. |
| **Integration Testing (Database & Repository)** | ~30% | `flutter_test` + Drift `NativeDatabase.memory()` + `drift_dev` `SchemaVerifier` | Query SQLite, `v_account_balances`, Foreign Keys, SQLite transaction atomicity/rollback, migrasi skema antar versi, alur penuh Backup/Restore. |
| **Widget & End-to-End Flow Testing** | ~10% | `flutter_test` (`WidgetTester`) + `ProviderScope(overrides: ...)` + `integration_test` di Android Emulator | Alur tambah transaksi, transfer, navigasi 5 tab, lock screen PIN, serta uji manual fitur OS Android (BiometricPrompt, SAF picker, `FLAG_SECURE`). |

**Prinsip Kunci Pengujian**:
- Seluruh `Domain Use Cases` dan `Financial Calculators` wajib 100% independen dari Flutter dan SQLite sehingga unit test berjalan dalam hitungan milidetik.
- Seluruh pengujian DAO & Repository menggunakan database SQLite in-memory yang baru (`NativeDatabase.memory()`) dengan `PRAGMA foreign_keys = ON` di setiap `setUp()` dan ditutup pada `tearDown()` agar antar test tidak saling memengaruhi.

---

## 14.2 Unit Testing Plan

### A. Perhitungan Finansial Inti
| Area Uji | Skenario Test Case yang Wajib Ada |
|---|---|
| **Account Balance Calculation** | • Rekening baru tanpa transaksi → saldo = `opening_balance`.<br>• Kombinasi `opening_balance` + multiple `income` − multiple `expense` + `transfer in` − `transfer out`.<br>• `opening_balance` negatif (overdraft awal) ditambah income hingga positif.<br>• Nilai nominal besar (miliaran/triliunan Rupiah) bebas overflow dan presisi 100% integer. |
| **Income Calculation** | • Total income dalam rentang harian, bulanan, tahunan.<br>• Memastikan transaksi di batas awal bulan (`00:00:00.000`) termasuk dan tanggal 1 bulan berikutnya eksklusif.<br>• Memastikan transaksi bertipe `transfer` **tidak pernah** masuk ke Total Income. |
| **Expense Calculation** | • Total expense per periode dan per kategori.<br>• Memastikan transaksi `transfer` **tidak masuk** ke Total Expense, namun biaya admin transfer (`expense`) **masuk** ke Total Expense.<br>• Persentase breakdown kategori menjumlah mendekati 100%. |
| **Transfer Calculation** | • Transfer dari A ke B senilai `X`: saldo A turun `X`, saldo B naik `X`, total Liquid Assets tetap (`Δ = 0`), Income & Expense tidak berubah.<br>• Transfer dengan biaya admin `F`: saldo A turun `X + F`, saldo B naik `X`, Expense naik `F`, total Liquid Assets turun `F`. |
| **Budget Calculation** | • `Budget Usage (%)` kategori dan overall budget.<br>• Batas status klasifikasi tepat di titik batas: `79.9%` (`on_track`), `80.0%` (`warning`), `100.0%` (`warning`), `100.1%` (`exceeded`).<br>• Pengeluaran pada kategori yang tidak punya budget tetap terhitung pada *Monthly Overall Budget*. |
| **Net Worth Calculation** | • `Total Assets = Liquid Assets + Other Assets` (memverifikasi rekening dengan `include_in_net_worth = 0` dan aset `is_active = 0` dikecualikan).<br>• Verifikasi **anti double-counting**: `financial_goals` tidak ditambahkan ke `Total Assets`.<br>• `Net Worth = Total Assets - Total Liabilities` termasuk kasus hasil negatif. |
| **Savings Rate** | • Income > Expense → positif.<br>• Income == Expense → `0.0%`.<br>• Expense > Income > 0 → negatif.<br>• Income == 0 → `null` (`N/A`), tidak `NaN`/`Infinity`. |
| **Financial Report Calculation** | • Agregasi laporan bulanan dan 12 bulan tahunan.<br>• Perhitungan pertumbuhan *Month-over-Month (MoM)* termasuk saat bulan pembanding bernilai `0` (`null`).<br>• Rata-rata pengeluaran/pemasukan bulanan tahunan. |

### B. Utilitas, Keamanan, & Serializer
- **Currency & Date Formatter**: Format Rupiah positif/negatif/nol (`Rp 0`, `Rp 1.500.000`, `-Rp 250.000`), privacy mask, konversi rentang bulan (termasuk tahun kabisat Februari 29 hari).
- **Goal & Asset Math**: Estimasi tabungan bulanan saat tenggat masih jauh vs sudah lewat; *Unrealized Gain/Loss* saat `purchase_value = 0` vs `> 0`.
- **PIN Hasher & Backup Crypto**: Verifikasi hash PBKDF2-HMAC-SHA256 (PIN benar lulus, PIN salah ditolak, salt berbeda menghasilkan hash berbeda); enkripsi + dekripsi AES-256-GCM (round-trip sukses, ciphertext diubah 1 byte ditolak MAC, passphrase salah ditolak).
- **CSV Serializer**: Escaping catatan yang mengandung koma `,`, tanda kutip `"`, dan baris baru `\n` sesuai RFC 4180.

---

## 14.3 Integration Testing Plan (SQLite + Drift)

| Area Uji | Skenario Integrasi yang Wajib Diuji |
|---|---|
| **CRUD Account** | • Tambah rekening, baca via `watch()`, ubah nama & `opening_balance`, toggle `is_active` dan `include_in_net_worth`.<br>• Verifikasi constraint `UNIQUE(name COLLATE NOCASE)` menolak duplikasi nama.<br>• Verifikasi `ON DELETE RESTRICT` mencegah penghapusan rekening yang sudah memiliki transaksi. |
| **CRUD Transaction** | • Insert Income, Expense, Transfer → verifikasi `v_account_balances` dan reactive `Stream` otomatis memancarkan saldo baru.<br>• Update transaksi (nominal, kategori, rekening, tanggal, dan perubahan tipe `expense` ↔ `transfer`) → saldo & laporan langsung akurat.<br>• Delete transaksi → saldo & laporan kembali ke nilai sebelum transaksi. |
| **Transfer Antar Rekening** | • Transfer standar dan transfer dengan biaya admin dalam 1 SQLite transaction.<br>• Verifikasi query riwayat transaksi pada `Account Detail` menampilkan transfer baik pada rekening asal (`account_id`) maupun rekening tujuan (`to_account_id`). |
| **Database Transaction Atomicity** | • Simulasi error di tengah operasi multi-tabel (pembayaran liabilitas + pembuatan transaksi keluar; kontribusi goal + transfer; update valuasi aset + sync `current_value`) → pastikan terjadi **ROLLBACK total** tanpa meninggalkan data setengah jadi (*partial write*). |
| **Asset Valuation & Liability Payment Integration** | • Menambah valuasi *backdated* (tanggal lebih lama dari valuasi terbaru) → pastikan `assets.current_value` tetap merujuk ke tanggal valuasi paling baru.<br>• Pembayaran sebagian liabilitas berkali-kali hingga lunas → `remaining_amount` berkurang akurat hingga `0`. |
| **Recurring Transaction Catch-Up** | • Simulasi aplikasi tidak dibuka selama 3 bulan → *catch-up* membuat tepat 3 transaksi sesuai jadwal (termasuk edge case tanggal 31 di bulan Februari) dan menjalankan ulang pada hari yang sama tidak membuat duplikasi (*idempotent*). |
| **Database Migration Testing** | • Menggunakan `drift_dev` `SchemaVerifier` (`test/migration/`): verifikasi migrasi dari setiap skema lama (`v1`) ke versi terbaru (`vN`) mempertahankan seluruh baris data, indeks, dan *check constraint* tanpa error. |
| **Backup & Restore End-to-End** | • Isi seluruh 13 tabel dengan data realistis → Export JSON (plaintext & encrypted) → kosongkan / ubah DB → Restore → bandingkan seluruh record dan hasil kalkulasi saldo/Net Worth harus **100% identik**. |

---

## 14.4 Edge Case Testing Matrix

Daftar wajib pengujian *boundary* dan kondisi ekstrem yang harus seluruhnya memiliki automated test:

| ID | Edge Case | Ekspektasi Sistem |
|---|---|---|
| `EC-01` | **Nominal nol (`0`)** pada transaksi, budget limit, target goal, atau pembayaran pokok utang | Ditolak oleh validator Domain (`ValidationException`) dan `CHECK` SQLite; tidak ada record tersimpan. |
| `EC-02` | **Nominal negatif (`-50000`)** pada transaksi atau budget | Ditolak oleh validator Domain dan `CHECK(amount > 0)` SQLite. |
| `EC-03` | **Saldo tidak mencukupi** saat Expense / Transfer (misal saldo Rp 100.000, expense Rp 150.000) | Domain/UI mendeteksi defisit untuk *soft warning*; bila dikonfirmasi tetap dapat disimpan dan saldo rekening menjadi `-50000` secara akurat di `v_account_balances` & Net Worth. |
| `EC-04` | **Penghapusan transaksi** (transaksi biasa & transaksi tertaut `liability_payments` / `goal_contributions`) | Saldo rekening, cash flow, dan budget bulan terkait langsung diperbarui; relasi pembayaran utang/goal ditangani secara atomik sesuai aturan bisnis (tidak meninggalkan sisa utang inkonsisten). |
| `EC-05` | **Pengubahan transaksi lama** (ubah tanggal dari Januari ke Februari, ubah nominal, ubah rekening A ke B, ubah tipe Expense → Transfer) | Budget & laporan Januari berkurang, Februari bertambah; saldo rekening A & B keduanya akurat; tidak ada data kategori/tujuan yang melanggar constraint. |
| `EC-06` | **Transfer ke rekening yang sama** (`account_id == to_account_id`) | Ditolak oleh validator Domain dan SQLite `CHECK(to_account_id != account_id)`. |
| `EC-07` | **Backup dengan data kosong** (aplikasi baru, 0 transaksi, hanya kategori default) | Export JSON berhasil menghasilkan payload valid dengan checksum valid; Restore kembali berjalan sukses tanpa crash. |
| `EC-08` | **Restore dengan format tidak valid** (file bukan JSON, field wajib hilang, tipe nominal string/float, JSON terpotong) | Ditolak pada tahap *Validation Pipeline*; **0% perubahan** terhadap data database eksisting pengguna. |
| `EC-09` | **Restore file terenkripsi dengan passphrase salah atau file dimodifikasi 1 byte** | Gagal pada autentikasi AES-GCM; database eksisting tidak tersentuh. |
| `EC-10` | **Restore dengan checksum tidak cocok atau Foreign Key rusak** (misal `transaction.account_id` menunjuk ID yang tidak ada di `accounts`) | Ditolak sebelum commit (atau di-rollback oleh `PRAGMA foreign_key_check`); database lama tetap utuh 100%. |
| `EC-11` | **Restore file backup dari versi aplikasi lebih baru** (`backup.db_schema_version > app.db_schema_version`) | Ditolak dengan pesan error ramah meminta update aplikasi. |
| `EC-12` | **Pembayaran liabilitas melebihi `remaining_amount`** (*overpayment*) | Ditolak oleh validator Domain agar `remaining_amount` tidak pernah negatif. |
| `EC-13` | **Rekening nonaktif dengan saldo != 0** | Tidak muncul di dropdown transaksi baru, namun tetap tampil di arsip dan perhitungan Net Worth sesuai flag `include_in_net_worth`. |

---

## 14.5 Quality Gates & Standar Rilis Pengujian

Sebelum suatu fase dinyatakan selesai (*Definition of Done*):
1. `flutter analyze` lulus tanpa *error* maupun *warning* lint kritis.
2. Seluruh unit test & integration test (`flutter test`) lulus **100%**.
3. Cakupan kode (*code coverage*) pada lapisan **Domain & Financial Calculators minimal 85%**, dan **100%** untuk seluruh formula inti pada dokumen `05-business-logic.md`.
4. Pengujian perangkat fisik / emulator Android nyata (API 26 dan Android terbaru) lulus untuk fitur berbasis OS: SQLCipher encryption check, BiometricPrompt, Lifecycle Auto-Lock, `FLAG_SECURE`, SAF Backup/Restore, dan CSV Export.
