# 12–13. Security Strategy & Backup/Restore Strategy

Karena **Personal Finance Dashboard** tidak menggunakan backend maupun server cloud, seluruh perlindungan privasi data finansial serta ketahanan terhadap kehilangan data (*disaster recovery*) menjadi tanggung jawab penuh arsitektur lokal aplikasi Android.

---

## 12. Security Strategy

### 12.1 Model Ancaman (Threat Model)
Ancaman realistis bagi aplikasi keuangan pribadi Android *single-user*:
1. **Akses Fisik Tidak Sah (Shoulder Surfing / Perangkat Dipinjam)**: Orang lain membuka ponsel pengguna yang sedang tidak terkunci dan melihat saldo atau riwayat transaksi.
2. **Kebocoran Layar Recent Apps / Screenshot**: Thumbnail saldo muncul pada *Android App Switcher* atau tertangkap screenshot tidak sengaja.
3. **Ekstraksi File Database Lokal**: Akses ke direktori `/data/data/<package>/` pada perangkat *rooted* atau melalui backup sistem tidak terkontrol.
4. **Kebocoran File Backup Eksternal**: File backup JSON yang disimpan pengguna di folder `Downloads`, SD Card, atau Google Drive dibaca oleh pihak lain/aplikasi lain.

### 12.2 Arsitektur Kunci & Enkripsi Database (SQLCipher + Android Keystore)

```mermaid
flowchart LR
    subgraph Keystore["Android Keystore (Hardware-Backed via flutter_secure_storage)"]
        DEK["Database Encryption Key (256-bit Random Hex)"]
        PIN_HASH["PIN Hash + Random 16-Byte Salt + Iteration Params"]
    end

    subgraph Auth["App Authentication Gate"]
        PIN_UI["User PIN (6 digit)"] -->|"PBKDF2-HMAC-SHA256"| VERIFY{"Verifikasi Hash (Constant-Time)"}
        BIO_UI["Android BiometricPrompt (local_auth)"] -->|"OS Biometric Success"| UNLOCK["Unlock Session (In-Memory State)"]
        VERIFY -->|"Cocok"| UNLOCK
    end

    UNLOCK -->|"Akses diizinkan"| DB_OPEN["Drift + SQLCipher (PRAGMA key = DEK)"]
    DEK --> DB_OPEN
    DB_OPEN --> DB_FILE["mywallet_encrypted.db (AES-256 Page Encryption)"]
```

**Keputusan Desain Penting (Pemisahan Kunci Database dari PIN):**
- Kunci enkripsi SQLCipher (**DEK — Data Encryption Key**, 256-bit cryptographically secure random bytes) digenerate sekali saat instalasi pertama dan disimpan di **Android Keystore** menggunakan `flutter_secure_storage` (dengan opsi `AndroidOptions(encryptedSharedPreferences: true)` atau konfigurasi RSA/AES-GCM Keystore standar yang stabil di Android 8+).
- **Mengapa DEK tidak diturunkan langsung dari PIN?**
  1. Saat pengguna mengganti PIN, aplikasi hanya perlu memperbarui hash PIN — **tidak perlu menjalankan `PRAGMA rekey`** pada seluruh halaman database yang berisiko korup jika aplikasi terhenti di tengah proses.
  2. Pengguna dapat menggunakan aplikasi sejak hari pertama (dengan database **sudah terenkripsi SQLCipher**) sebelum sempat mengaktifkan PIN Lock, lalu mengaktifkan PIN/Biometric kapan saja tanpa migrasi file database.
- **Konfigurasi Wajib `AndroidManifest.xml`**:
  - Set `android:allowBackup="false"` dan `android:fullBackupContent="false"` (serta `android:dataExtractionRules` pada Android 12+) agar Android Auto Backup tidak menyalin database terenkripsi ke perangkat baru tanpa kunci Keystore (yang justru menyebabkan crash saat dibuka).
  - Tidak mendeklarasikan `android.permission.INTERNET` pada manifest release build (nol kebocoran jaringan).

### 12.3 Autentikasi PIN Lock & Biometric

| Komponen | Spesifikasi Teknis |
|---|---|
| **Format PIN** | 6 digit numerik. |
| **Penyimpanan PIN** | **Tidak pernah disimpan dalam bentuk plaintext atau SHA-256 tunggal.** Gunakan **PBKDF2-HMAC-SHA256** (minimal `150.000` iterasi) atau **Argon2id** (via package `cryptography`) dengan **salt acak 16-byte** unik per set PIN. Simpan `{salt, hash, algorithm, iterations}` di `flutter_secure_storage`. |
| **Perbandingan Hash** | Gunakan *constant-time byte comparison* untuk mencegah *timing attack*. |
| **Brute-Force Protection** | Catat jumlah percobaan gagal (`failed_attempts`) dan timestamp penguncian (`lockout_until`) di `flutter_secure_storage`: <br>• 1–4 salah: pesan error standar.<br>• 5 salah berturut-turut: cooldown **30 detik**.<br>• 8 salah berturut-turut: cooldown **5 menit**.<br>• ≥ 10 salah berturut-turut: cooldown **15 menit** tiap percobaan gagal berikutnya.<br>*(Tidak melakukan auto-wipe data untuk mencegah kehilangan data finansial tak sengaja oleh anak/orang lain yang menekan tombol sembarangan).* |
| **Biometric Authentication** | Menggunakan `local_auth` (`biometricOnly: true` agar tidak langsung jatuh ke pola layar OS tanpa kendali aplikasi, dengan tombol fallback eksplisit ke PIN aplikasi). Hanya dapat diaktifkan apabila PIN aplikasi sudah dikonfigurasi terlebih dahulu. |
| **Kebijakan Lupa PIN** | Karena aplikasi 100% offline tanpa server pemulihan, saat membuat PIN aplikasi wajib menampilkan peringatan jelas bahwa PIN tidak dapat di-reset lewat email. Jika lupa PIN, satu-satunya jalan adalah menghapus data aplikasi (clear data) lalu memulihkan dari **file backup terakhir** yang disimpan pengguna. |

### 12.4 App Lifecycle Locking & Perlindungan Layar

1. **Lifecycle Locking (`WidgetsBindingObserver`)**:
   - Catat timestamp (`lastBackgroundedAt`) setiap kali aplikasi masuk state `AppLifecycleState.paused` atau `inactive`.
   - Saat kembali ke `AppLifecycleState.resumed`: apabila `PIN Lock` aktif dan selisih waktu ≥ `auto_lock_seconds` (opsi Settings: `Segera / 0 dtk`, `30 detik`, `1 menit`, `5 menit`), ubah state sesi ke `locked` sehingga GoRouter segera menampilkan `/lock` di atas layar aktif (tanpa merusak *navigation stack* di belakangnya).
   - **Pengecualian SAF / Biometric Dialog**: Saat aplikasi sengaja membuka Android SAF File Picker atau BiometricPrompt (yang memicu `inactive`/`paused` sementara), set flag sementara `suppressNextAutoLock` agar pengguna tidak terkunci di tengah proses memilih file backup.
2. **Screen Privacy (`FLAG_SECURE`)**:
   - Aktifkan `WindowManager.LayoutParams.FLAG_SECURE` pada `MainActivity` Android (dapat dikonfigurasi di Settings, default **aktif** saat PIN diaktifkan) untuk memblokir screenshot dan menyembunyikan isi layar pada *Recent Apps / App Switcher*.

### 12.5 Perlindungan File Backup Eksternal
- File backup JSON yang diekspor ke storage eksternal berisiko dibaca aplikasi lain atau cloud storage.
- Oleh karena itu, format backup mendukung **Enkripsi Aplikasi (AES-256-GCM)** secara default (direkomendasikan):
  - Passphrase pengguna diturunkan menjadi kunci 256-bit menggunakan **PBKDF2-HMAC-SHA256** (200.000 iterasi) + salt acak 16-byte.
  - Payload JSON dienkripsi menggunakan **AES-256-GCM** dengan nonce/IV acak 12-byte; *authentication tag* GCM sekaligus memvalidasi bahwa file tidak dimodifikasi (*tamper detection*).
  - Opsi ekspor *plaintext JSON* tetap disediakan secara eksplisit dengan dialog peringatan keamanan (berguna jika pengguna ingin menginspeksi data sendiri).

---

## 13. Backup & Restore Strategy

### 13.1 Strategi Backup Berlapis

| Mekanisme | Tujuan | Mekanisme Android |
|---|---|---|
| **1. Manual Backup (JSON / Encrypted `.mwbackup`)** | Cadangan *on-demand* sebelum update besar, ganti HP, atau rutin bulanan. | **Android Storage Access Framework (SAF)** (`ACTION_CREATE_DOCUMENT`). Pengguna bebas memilih folder lokal, SD Card, atau folder Google Drive/Nextcloud yang terpasang di Android Files. |
| **2. Automatic Local Backup (P1)** | Jaring pengaman otomatis bila pengguna lupa melakukan backup manual. | Pengguna memberikan izin satu kali ke sebuah folder pilihan via SAF (`ACTION_OPEN_DOCUMENT_TREE` + `takePersistableUriPermission`). Aplikasi memeriksa saat dibuka (jika jarak dari backup terakhir ≥ interval pilihan: harian/mingguan dan ada perubahan data) lalu menulis file backup baru dan menerapkan **rotasi retensi (simpan 5–7 file terbaru)** agar storage tidak penuh. |
| **3. CSV Report Export (P1)** | Portabilitas laporan transaksi/keuangan untuk analisis di Excel / Google Sheets / akuntan. | SAF (`ACTION_CREATE_DOCUMENT`), ekstensi `.csv`, encoding UTF-8 (dengan BOM opsional untuk Excel Windows), escaping RFC 4180. **Catatan**: CSV bersifat *one-way report export*, bukan format *full restore* karena tidak membawa seluruh relasi 13 tabel. |

### 13.2 Spesifikasi Format File Backup JSON

#### A. Struktur Wrapper (Envelope)
Mendukung dua mode (`"encrypted": true` atau `"encrypted": false`):

```json
{
  "app_id": "personal_finance_dashboard",
  "format_version": 1,
  "db_schema_version": 1,
  "exported_at": "2026-12-18T05:30:00.000Z",
  "encrypted": true,
  "kdf": {
    "algorithm": "PBKDF2-HMAC-SHA256",
    "iterations": 200000,
    "salt_base64": "<16-byte-random-salt>"
  },
  "cipher": {
    "algorithm": "AES-256-GCM",
    "nonce_base64": "<12-byte-random-nonce>",
    "ciphertext_base64": "<encrypted-payload-json>",
    "mac_base64": "<16-byte-gcm-tag>"
  }
}
```

#### B. Struktur Payload Data (Isi Terdekripsi)
```json
{
  "metadata": {
    "format_version": 1,
    "db_schema_version": 1,
    "app_version": "1.0.0",
    "exported_at_epoch_ms": 1797571800000,
    "record_counts": {
      "accounts": 4,
      "categories": 18,
      "transactions": 1250
    },
    "checksum_sha256": "<sha256-hex-dari-canonical-json-bagian-tables>"
  },
  "tables": {
    "accounts": [],
    "categories": [],
    "recurring_transactions": [],
    "transactions": [],
    "budgets": [],
    "assets": [],
    "asset_valuations": [],
    "liabilities": [],
    "liability_payments": [],
    "financial_goals": [],
    "goal_contributions": [],
    "net_worth_snapshots": [],
    "app_settings": []
  }
}
```

**Catatan Keamanan Payload**: `app_settings` hanya berisi preferensi non-sensitif; hash PIN dan DEK SQLCipher **tidak pernah** masuk ke dalam file backup.

---

### 13.3 Backup & Restore Validation Pipeline

Sebelum menyentuh database aktif pengguna, proses Restore wajib melewati **6 tahap validasi ketat**:

1. **File & Parse Validation**: File dapat dibaca, ukuran wajar (batas pengaman memori misal ≤ 50 MB), dan JSON valid.
2. **Decryption & Authentication** (jika `encrypted == true`): Verifikasi passphrase dan AES-GCM tag. Passphrase salah atau file diubah 1 bit saja akan langsung gagal di sini.
3. **Version Compatibility Check**:
   - Jika `backup.db_schema_version > currentApp.db_schema_version` → **Tolak** dengan pesan jelas (*"File backup ini dibuat oleh versi aplikasi yang lebih baru. Silakan perbarui aplikasi terlebih dahulu."*).
   - Jika `backup.db_schema_version < currentApp.db_schema_version` → Jalankan **Backup Payload Migrator** secara bertahap (`v1 → v2 → ... → current`) di memori sebelum validasi tabel.
4. **Checksum Integrity Verification**: Hitung ulang SHA-256 atas objek `tables` (canonical serialization) dan bandingkan dengan `metadata.checksum_sha256`. Menolak file yang korup/terpotong.
5. **Relational & Domain Integrity Pre-Check**:
   - Seluruh tipe kolom sesuai (`amount` adalah integer `> 0`, `type` masuk enum valid, `year`/`month` valid).
   - Seluruh referensi Foreign Key tersedia di dalam payload (contoh: setiap `transactions.account_id` ada di `tables.accounts`, `to_account_id != account_id` pada transfer).
   - Menangani kasus **backup dengan data kosong** (0 transaksi / 0 rekening) secara aman tanpa crash, dengan menampilkan peringatan jelas di layar preview.
6. **Atomic Restore Transaction + Rollback**:
   - Buat *pre-restore safety backup* sementara di folder cache internal terenkripsi.
   - Jalankan `appDatabase.transaction(() async { ... })`:
     - Kosongkan 13 tabel dalam urutan anak → induk (`goal_contributions`, `liability_payments`, `asset_valuations`, `transactions`, `budgets`, `recurring_transactions`, `financial_goals`, `liabilities`, `assets`, `net_worth_snapshots`, `categories`, `accounts`, `app_settings`).
     - Masukkan data baru dalam urutan induk → anak.
     - Jalankan `PRAGMA foreign_key_check;` di dalam transaksi — jika ada 1 baris pelanggaran, lempar exception sehingga seluruh transaksi di-**ROLLBACK**.
   - Jika seluruh langkah sukses, commit transaksi, bersihkan safety backup, dan invalidasi seluruh Riverpod stream/cache.

---

### 13.4 Kompatibilitas Database Migration Lintas Versi Backup

Karena backup menggunakan **JSON terstruktur** (bukan salinan mentah file biner `.db`), kompatibilitas lintas versi skema menjadi jauh lebih fleksibel:
- Setiap kenaikan `schemaVersion` pada Drift (`v1 → v2`) **wajib** diikuti oleh fungsi transformer `BackupMigrationStep(fromVersion: 1, toVersion: 2)` yang menyesuaikan map JSON (misal menambahkan nilai default untuk kolom baru atau memetakan tabel baru `transaction_splits: []`).
- Dengan pola ini, file backup yang dibuat pada aplikasi versi 1.0 tetap dapat dipulihkan dengan mulus pada aplikasi versi 2.0 di masa depan.

---

### 13.5 Strategi Ketahanan Data (Disaster Recovery Scenarios)

| Skenario Kegagalan | Risiko Utama | Strategi Mitigasi |
|---|---|---|
| **Aplikasi Di-uninstall oleh Pengguna** | Android menghapus seluruh `/data/data/<package>/` termasuk database SQLCipher dan kunci Keystore. | Backup manual & Automatic Local Backup disimpan di **folder eksternal via SAF** (di luar sandbox internal aplikasi), sehingga file `.mwbackup` tetap bertahan setelah uninstall dan dapat di-restore ulang saat aplikasi diinstal kembali. |
| **Perangkat Rusak / Hilang / Ganti HP** | Seluruh storage lokal perangkat tidak dapat diakses lagi. | Edukasi pengguna (banner pengingat berkala di Settings bila belum backup > 14 hari) untuk memilih lokasi penyimpanan SAF yang tersinkronisasi ke Google Drive/cloud pribadi atau menyalin file `.mwbackup` terenkripsi secara berkala ke komputer/cloud. Karena file terenkripsi AES-256-GCM dengan passphrase, file tetap aman meskipun disimpan di cloud pihak ketiga. |
| **Database Korup (Crash / Baterai Habis Saat Menulis)** | File SQLite rusak dan gagal dibuka. | 1) Aktifkan `PRAGMA journal_mode = WAL;` untuk ketahanan tinggi terhadap *power-loss crash*.<br>2) Saat startup, tangkap `SqliteException` korup dan arahkan pengguna ke layar **Database Recovery** untuk melakukan *reset & restore* dari Automatic Local Backup terakhir di folder SAF. |
| **Pengguna Mengganti PIN / Lupa PIN** | Tidak bisa membuka aplikasi. | Mengganti PIN aman karena DEK terpisah dari PIN. Jika lupa PIN, pengguna dapat membersihkan data aplikasi dan memulihkan dari file backup SAF terbaru (menggunakan passphrase backup). |
