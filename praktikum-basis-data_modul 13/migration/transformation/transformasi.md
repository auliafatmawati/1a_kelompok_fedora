# Spesifikasi Transformasi Data (MySQL ke PostgreSQL / TimescaleDB)

Dokumen ini mendefinisikan aturan transformasi data dan pemetaan skema dari database sumber operasional **MySQL (`posyandu1`)** menuju database target **PostgreSQL / TimescaleDB** melalui ekstraksi berkas CSV.

---

## A. Aturan Transformasi Data

1. **Penggabungan Waktu Kunjungan (`DATE` + `TIME` $\rightarrow$ `TIMESTAMPTZ`):**
   Kolom `tanggal` (`DATE`) dan `jam_mulai` (`TIME`) dari tabel `jadwal_posyandu` digabungkan melalui `JOIN` dengan tabel `kunjungan`, lalu diformat dengan penambahan zona waktu WIB (`+07`) menjadi kolom `waktu_kunjungan` bertipe `TIMESTAMPTZ` (contoh: `2026-01-10 08:00:00+07`).
2. **Konversi Tipe `ENUM` menjadi Teks (`ENUM` $\rightarrow$ `TEXT` / `VARCHAR`):**
   Seluruh kolom bertipe `ENUM` pada MySQL (`role`, `jenis_kelamin`, `vitamin_a`, `obat_cacing`, dan `status_gizi`) diekspor sebagai teks biasa ke CSV dan dipetakan ke tipe `TEXT` / `VARCHAR` pada tabel target.
3. **Konversi Data Semi-Terstruktur (`JSON` $\rightarrow$ `TEXT` $\rightarrow$ `JSONB`):**
   Kolom `detail_pemeriksaan` (`JSON`) diekspor ke CSV dalam bentuk teks string terenkapsulasi tanda kutip ganda (`"`), lalu di-*cast* (`::jsonb`) ke tipe `JSONB` pada PostgreSQL/TimescaleDB agar mendukung pengindeksan dan kueri atribut secara efisien.
4. **Penghapusan Kolom Sensitif (*Data Minimization*):**
   Kolom kredensial dan informasi pribadi sensitif (*PII*) pada tabel referensi dibuang pada tahap ekstraksi sehingga tidak dimuat ke database target:
   - Tabel `pengguna`: membuang `username`, `password_hash`, dan `hak_koreksi`.
   - Tabel `balita`: membuang `nik`, `nama_ortu`, dan `no_wa_ortu`.

---

## B. Tabel Pemetaan Kolom (Aktivitas 2)

### 1. Tabel `posyandu` (Referensi)
| Kolom Sumber (MySQL) | Tipe Sumber | Kolom Target (PostgreSQL) | Tipe Target | Aturan Transformasi |
| :--- | :--- | :--- | :--- | :--- |
| `id_posyandu` | `INT` (PK) | `id_posyandu` | `INTEGER` (PK) | Pemetaan langsung (1:1) |
| `nama_posyandu` | `VARCHAR(100)` | `nama_posyandu` | `VARCHAR(100)` | Pemetaan langsung (1:1) |
| `dusun` | `VARCHAR(50)` | `dusun` | `VARCHAR(50)` | Pemetaan langsung (1:1) |
| `desa` | `VARCHAR(50)` | `desa` | `VARCHAR(50)` | Pemetaan langsung (1:1) |
| `kecamatan` | `VARCHAR(50)` | `kecamatan` | `VARCHAR(50)` | Pemetaan langsung (1:1) |

### 2. Tabel `pengguna` (Referensi)
| Kolom Sumber (MySQL) | Tipe Sumber | Kolom Target (PostgreSQL) | Tipe Target | Aturan Transformasi |
| :--- | :--- | :--- | :--- | :--- |
| `id_pengguna` | `INT` (PK) | `id_pengguna` | `INTEGER` (PK) | Pemetaan langsung (1:1) |
| `id_posyandu` | `INT` (FK) | `id_posyandu` | `INTEGER` (FK) | Pemetaan langsung (1:1) |
| `nama` | `VARCHAR(100)` | `nama` | `VARCHAR(100)` | Pemetaan langsung (1:1) |
| `role` | `ENUM(...)` | `role` | `TEXT` / `VARCHAR(30)` | Aturan 2: `ENUM` dibawa sebagai teks |
| `username` | `VARCHAR(50)` | *(Dibuang)* | - | Aturan 4: Kolom sensitif dibuang |
| `password_hash` | `VARCHAR(255)` | *(Dibuang)* | - | Aturan 4: Kolom sensitif dibuang |
| `hak_koreksi` | `TINYINT(1)` | *(Dibuang)* | - | Kolom *generated* internal dibuang |

### 3. Tabel `balita` (Referensi)
| Kolom Sumber (MySQL) | Tipe Sumber | Kolom Target (PostgreSQL) | Tipe Target | Aturan Transformasi |
| :--- | :--- | :--- | :--- | :--- |
| `id_balita` | `INT` (PK) | `id_balita` | `INTEGER` (PK) | Pemetaan langsung (1:1) |
| `id_posyandu` | `INT` (FK) | `id_posyandu` | `INTEGER` (FK) | Pemetaan langsung (1:1) |
| `id_pengguna` | `INT` (FK) | `id_pengguna` | `INTEGER` (FK) | Pemetaan langsung (1:1) |
| `nama` | `VARCHAR(100)` | `nama` | `VARCHAR(100)` | Pemetaan langsung (1:1) |
| `tgl_lahir` | `DATE` | `tgl_lahir` | `DATE` | Pemetaan langsung (1:1) |
| `jenis_kelamin` | `ENUM('L','P')` | `jenis_kelamin` | `VARCHAR(1)` / `TEXT` | Aturan 2: `ENUM` dibawa sebagai teks |
| `nik` | `CHAR(16)` | *(Dibuang)* | - | Aturan 4: Kolom sensitif (PII) dibuang |
| `nama_ortu` | `VARCHAR(100)` | *(Dibuang)* | - | Aturan 4: Kolom sensitif (PII) dibuang |
| `no_wa_ortu` | `VARCHAR(20)` | *(Dibuang)* | - | Aturan 4: Kolom sensitif (PII) dibuang |

### 4. Tabel `jadwal_posyandu` (Referensi)
| Kolom Sumber (MySQL) | Tipe Sumber | Kolom Target (PostgreSQL) | Tipe Target | Aturan Transformasi |
| :--- | :--- | :--- | :--- | :--- |
| `id_jadwal` | `INT` (PK) | `id_jadwal` | `INTEGER` (PK) | Pemetaan langsung (1:1) |
| `id_posyandu` | `INT` (FK) | `id_posyandu` | `INTEGER` (FK) | Pemetaan langsung (1:1) |
| `tanggal` | `DATE` | `tanggal` | `DATE` | Pemetaan langsung (1:1) |
| `jam_mulai` | `TIME` | `jam_mulai` | `TIME` | Pemetaan langsung (1:1) |
| `jenis_kegiatan` | `VARCHAR(100)` | `jenis_kegiatan` | `VARCHAR(100)` | Pemetaan langsung (1:1) |

### 5. Tabel `kunjungan` (Transaksi / Time-Series)
| Kolom Sumber (MySQL) | Tipe Sumber | Kolom Target (PostgreSQL) | Tipe Target | Aturan Transformasi |
| :--- | :--- | :--- | :--- | :--- |
| `id_kunjungan` | `INT` (PK) | `id_kunjungan` | `INTEGER` | Pemetaan langsung (1:1) |
| `jadwal_posyandu.tanggal` + `jadwal_posyandu.jam_mulai` | `DATE` + `TIME` | `waktu_kunjungan` | `TIMESTAMPTZ` | Aturan 1: Gabung tanggal & jam via `JOIN`, tambah offset `+07` |
| `id_balita` | `INT` (FK) | `id_balita` | `INTEGER` (FK) | Pemetaan langsung (1:1) |
| `id_jadwal` | `INT` (FK) | `id_jadwal` | `INTEGER` (FK) | Pemetaan langsung (1:1) |
| `id_pengguna` | `INT` (FK) | `id_pengguna` | `INTEGER` (FK) | Pemetaan langsung (1:1) |
| `berat_badan` | `DECIMAL(5,2)` | `berat_badan` | `NUMERIC(5,2)` | Pemetaan tipe numerik presisi |
| `tinggi_badan` | `DECIMAL(5,1)` | `tinggi_badan` | `NUMERIC(5,1)` | Pemetaan tipe numerik presisi |
| `lingkar_kepala` | `DECIMAL(4,1)` | `lingkar_kepala` | `NUMERIC(4,1)` | Pemetaan tipe numerik presisi (`NULL` diizinkan) |
| `vitamin_a` | `ENUM('Ya','Tidak')` | `vitamin_a` | `TEXT` / `VARCHAR(10)` | Aturan 2: `ENUM` dibawa sebagai teks |
| `obat_cacing` | `ENUM('Ya','Tidak')` | `obat_cacing` | `TEXT` / `VARCHAR(10)` | Aturan 2: `ENUM` dibawa sebagai teks |
| `status_gizi` | `ENUM(...)` | `status_gizi` | `TEXT` / `VARCHAR(30)` | Aturan 2: `ENUM` dibawa sebagai teks |
| `detail_pemeriksaan` | `JSON` | `detail_pemeriksaan` | `JSONB` | Aturan 3: Diekspor sebagai teks, lalu di-cast ke `JSONB` |
