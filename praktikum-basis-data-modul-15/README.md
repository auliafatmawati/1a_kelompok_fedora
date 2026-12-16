# SiPosTing — Sistem Informasi Posyandu dan Stunting

> Praktikum Basis Data **Modul 15** · Kelompok **Fedora**
> Dari proses bisnis ke rancangan basis data, migrasi selektif MySQL → TimescaleDB, dan pembuktian CRUD.

| | |
|---|---|
| **DBMS sumber** | MySQL / MariaDB (database `posyandu_stunting1`, engine InnoDB) |
| **DBMS tujuan** | TimescaleDB 2.32.1 (PostgreSQL 16) di Docker, diakses lewat DBeaver |
| **Repositori** | https://github.com/auliafatmawati/1a_kelompok_fedora |

**Anggota kelompok**

| NIM | Nama |
|---|---|
| 264311001 | Adhinia Alkurratu Ainni |
| 264311006 | Aulia Fatmawati |
| 264311024 | Ngazimatul Khusna |

---

## Daftar Isi

1. [Ringkasan Proses Bisnis](#1-ringkasan-proses-bisnis)
2. [Rancangan Basis Data](#2-rancangan-basis-data)
3. [Strategi Migrasi ke TimescaleDB](#3-strategi-migrasi-ke-timescaledb)
4. [Panduan Menjalankan](#4-panduan-menjalankan)
5. [Hasil Verifikasi](#5-hasil-verifikasi)
6. [Kendala dan Solusi](#6-kendala-dan-solusi)
7. [Dokumen Terkait](#7-dokumen-terkait)

---

## 1. Ringkasan Proses Bisnis

SiPosTing mendukung kegiatan posyandu di tingkat desa, dari pendaftaran sampai pelaporan.

```mermaid
flowchart LR
    A[Pendaftaran<br/>posyandu, pengguna, balita] --> B[Penjadwalan<br/>kegiatan posyandu]
    B --> C[Penimbangan & pengukuran<br/>= kunjungan]
    C --> D{Berisiko stunting<br/>atau stunting?}
    D -- Ya --> E[Rujukan ke puskesmas]
    D -- Tidak --> F
    E --> F[Rekap bulanan]
    F --> G[Notifikasi orang tua<br/>WhatsApp / Push]
```

| No | Proses bisnis | Penjelasan singkat |
|---|---|---|
| 1 | Pendaftaran | Pengguna (Ketua Posyandu, Anggota BKB, Kader, Petugas Puskesmas) terdaftar pada satu posyandu. Kader mendaftarkan balita beserta data orang tua. |
| 2 | Penjadwalan | Posyandu menetapkan jadwal kegiatan. |
| 3 | Kunjungan | Pada hari kegiatan, balita yang hadir ditimbang dan diukur. Satu kunjungan memuat berat badan, tinggi badan, lingkar kepala, vitamin A, obat cacing, dan status gizi. |
| 4 | Rujukan | Kunjungan dengan hasil berisiko stunting atau stunting ditindaklanjuti ke puskesmas. |
| 5 | Rekap bulanan | Jumlah balita ditimbang, berisiko, dan stunting direkap tiap bulan. |
| 6 | Notifikasi | Orang tua menerima jadwal dan hasil lewat WhatsApp atau Push. |

---

## 2. Rancangan Basis Data

Setiap proses bisnis punya wadah data. Database `posyandu_stunting1` terdiri dari **8 tabel** dan **11 foreign key**.

### 2.1 Diagram relasi

```mermaid
erDiagram
    posyandu ||--o{ pengguna : "memiliki"
    posyandu ||--o{ balita : "melayani"
    posyandu ||--o{ jadwal_posyandu : "menetapkan"
    posyandu ||--o{ rekap_bulanan : "direkap"
    pengguna ||--o{ balita : "mendaftarkan"
    pengguna ||--o{ kunjungan : "mencatat"
    pengguna ||--o{ rekap_bulanan : "menyusun"
    balita   ||--o{ kunjungan : "ditimbang"
    jadwal_posyandu ||--o{ kunjungan : "dilaksanakan pada"
    kunjungan ||--o| rujukan : "ditindaklanjuti"
    balita   ||--o{ notifikasi : "menerima"
```

### 2.2 Tabel

| Tabel | Fungsi | Kunci dan batasan penting |
|---|---|---|
| `posyandu` | Data posyandu (nama, dusun, desa, kecamatan) | PK `id_posyandu` |
| `pengguna` | Akun dan peran pengguna | PK `id_pengguna`; UNIQUE `username`; FK `id_posyandu`; `hak_koreksi` berupa kolom generated dari `role` |
| `balita` | Profil balita dan orang tua | PK `id_balita`; UNIQUE `nik`; FK `id_posyandu`, `id_pengguna` |
| `jadwal_posyandu` | Jadwal kegiatan | PK `id_jadwal`; UNIQUE (`id_posyandu`, `tanggal`); FK `id_posyandu` |
| `kunjungan` | Hasil pengukuran per kunjungan | PK `id_kunjungan`; UNIQUE (`id_balita`, `id_jadwal`); CHECK `berat_badan > 0` dan `tinggi_badan > 0`; FK `id_balita`, `id_jadwal`, `id_pengguna` |
| `rujukan` | Rujukan ke puskesmas dan status tindak lanjut | PK `id_rujukan`; UNIQUE `id_kunjungan`; FK `id_kunjungan` (CASCADE) |
| `rekap_bulanan` | Rekap jumlah ditimbang, berisiko, stunting | PK `id_rekap`; UNIQUE (`id_posyandu`, `tahun`, `bulan`); CHECK `bulan` 1–12; FK `id_posyandu`, `id_pengguna` |
| `notifikasi` | Notifikasi jadwal/hasil via WhatsApp atau Push | PK `id_notif`; FK `id_balita` (CASCADE) |

### 2.3 Foreign key

| Tabel anak | Kolom FK | Tabel induk | ON DELETE / ON UPDATE |
|---|---|---|---|
| `pengguna` | `id_posyandu` | `posyandu` | RESTRICT / CASCADE |
| `balita` | `id_posyandu` | `posyandu` | RESTRICT / CASCADE |
| `balita` | `id_pengguna` | `pengguna` | RESTRICT / CASCADE |
| `jadwal_posyandu` | `id_posyandu` | `posyandu` | RESTRICT / CASCADE |
| `kunjungan` | `id_balita` | `balita` | RESTRICT / CASCADE |
| `kunjungan` | `id_jadwal` | `jadwal_posyandu` | RESTRICT / CASCADE |
| `kunjungan` | `id_pengguna` | `pengguna` | RESTRICT / CASCADE |
| `rujukan` | `id_kunjungan` | `kunjungan` | **CASCADE** / CASCADE |
| `rekap_bulanan` | `id_posyandu` | `posyandu` | RESTRICT / CASCADE |
| `rekap_bulanan` | `id_pengguna` | `pengguna` | RESTRICT / CASCADE |
| `notifikasi` | `id_balita` | `balita` | **CASCADE** / CASCADE |

**Alasan pemilihan aksi hapus:** `RESTRICT` mencegah data induk yang masih dipakai terhapus. `CASCADE` dipakai pada `rujukan` dan `notifikasi` karena keduanya bergantung penuh pada kunjungan atau balita.

---

## 3. Strategi Migrasi ke TimescaleDB

Migrasi dilakukan **selektif** menurut workload, bukan menyalin seluruh database.

| Bagian | Di MySQL | Di TimescaleDB |
|---|---|---|
| `kunjungan` | Tetap sebagai sumber kebenaran | Hypertable **`kunjungan_ts`**, dipartisi menurut `waktu_kunjungan` (chunk 3 bulan) |
| `posyandu`, `pengguna`, `balita`, `jadwal_posyandu` | Tetap | Tabel referensi (salinan **tanpa kolom sensitif**) agar FK terjaga |
| `rujukan`, `rekap_bulanan`, `notifikasi` | Tetap | Tidak dimigrasi |

Kolom sensitif yang tidak disalin: `password_hash`, `username`, NIK, serta nama dan kontak orang tua.

### Pemetaan struktur `kunjungan` → `kunjungan_ts`

| Kolom MySQL | Kolom TimescaleDB | Penyesuaian |
|---|---|---|
| `id_kunjungan INT` | `id_kunjungan INTEGER` | Nilai dibawa dari MySQL; bagian dari PK komposit |
| `jadwal_posyandu.tanggal` + `jam_mulai` | `waktu_kunjungan TIMESTAMPTZ` | Dua kolom digabung menjadi satu kolom waktu (kunci partisi) |
| `berat_badan DECIMAL(5,2)`, `tinggi_badan DECIMAL(5,1)`, `lingkar_kepala DECIMAL(4,1)` | `NUMERIC(5,2)`, `NUMERIC(5,1)`, `NUMERIC(4,1)` | Tipe setara; CHECK `> 0` dipertahankan |
| `vitamin_a`, `obat_cacing`, `status_gizi` (ENUM) | `TEXT` + CHECK | ENUM diganti CHECK dengan nilai yang sama |
| — | `detail_pemeriksaan JSONB` | Kolom tambahan untuk catatan pemeriksaan semi-terstruktur |
| PK `id_kunjungan` | PK (`id_kunjungan`, `waktu_kunjungan`) | PK hypertable wajib memuat kolom waktu |

Indeks pada hypertable: (`id_balita`, `waktu_kunjungan DESC`).

---

## 4. Panduan Menjalankan

### 4.1 Prasyarat

- MySQL atau MariaDB (misalnya lewat XAMPP + phpMyAdmin)
- Docker
- DBeaver (atau klien SQL lain)
- Git

### 4.2 Struktur repositori

Nama file mengikuti yang tertulis pada laporan.

```text
.
├── mysql/
│   ├── <skrip DDL MySQL>.sql        # Lampiran A: struktur 8 tabel + data contoh
│   └── verifikasi-data.sql          # hitung baris tiap tabel
└── target-db/
    ├── ddl-timescaledb.sql          # Lampiran B: kunjungan_ts + tabel referensi
    ├── verifikasi-data.sql          # cek hypertable dan jumlah data
    ├── crud-select.sql
    ├── crud-insert.sql
    ├── crud-update.sql
    └── crud-delete.sql
```

> Catatan: di repositori GitHub, nama dan lokasi file bisa berbeda dari daftar di atas karena folder modul masih berkembang. Sesuaikan perintah dengan nama file yang ada.

### 4.3 Langkah 1 — Siapkan MySQL (sumber)

1. Jalankan MySQL/MariaDB.
2. Buka skrip DDL pada `mysql/` lalu eksekusi seluruhnya. Skrip memakai `CREATE DATABASE IF NOT EXISTS` dan `DROP TABLE IF EXISTS` (dengan `FOREIGN_KEY_CHECKS` dimatikan sementara), sehingga **aman dijalankan ulang**.
3. Verifikasi:

```sql
-- mysql/verifikasi-data.sql
SELECT 'posyandu' AS tabel, COUNT(*) AS jumlah FROM posyandu
UNION ALL SELECT 'pengguna', COUNT(*) FROM pengguna
UNION ALL SELECT 'balita', COUNT(*) FROM balita
UNION ALL SELECT 'jadwal_posyandu', COUNT(*) FROM jadwal_posyandu
UNION ALL SELECT 'kunjungan', COUNT(*) FROM kunjungan
UNION ALL SELECT 'rujukan', COUNT(*) FROM rujukan
UNION ALL SELECT 'rekap_bulanan', COUNT(*) FROM rekap_bulanan
UNION ALL SELECT 'notifikasi', COUNT(*) FROM notifikasi;
```

### 4.4 Langkah 2 — Jalankan TimescaleDB di Docker

Laporan memakai TimescaleDB 2.32.1 pada PostgreSQL 16. Contoh perintah (sesuaikan tag image, nama, dan password):

```bash
docker run -d --name timescaledb \
  -p 5432:5432 \
  -e POSTGRES_PASSWORD=<password-anda> \
  timescale/timescaledb:latest-pg16
```

Lalu buat koneksi di DBeaver: host `localhost`, port `5432`, user `postgres`.

### 4.5 Langkah 3 — Bangun struktur dan muat data di TimescaleDB

1. Eksekusi `target-db/ddl-timescaledb.sql`. Skrip diawali:

```sql
CREATE EXTENSION IF NOT EXISTS timescaledb;
DROP TABLE IF EXISTS kunjungan_ts CASCADE;
-- CREATE TABLE kunjungan_ts, create_hypertable, indeks, dan tabel referensi
```

2. Muat data hasil migrasi (tabel referensi tanpa kolom sensitif dan baris `kunjungan_ts`).
3. Verifikasi:

```sql
-- target-db/verifikasi-data.sql
SELECT hypertable_name, num_chunks
FROM timescaledb_information.hypertables;

SELECT COUNT(*) AS jumlah_kunjungan_ts,
       MIN(waktu_kunjungan) AS waktu_awal,
       MAX(waktu_kunjungan) AS waktu_akhir
FROM kunjungan_ts;
```

### 4.6 Langkah 4 — Jalankan uji CRUD

Jalankan berurutan pada `kunjungan_ts`. Data uji memakai `id_kunjungan` **9001** dan **9002** agar mudah dibersihkan.

| Urutan | File | Yang dibuktikan |
|---|---|---|
| 1 | `crud-select.sql` | Riwayat balita 1 (Agustus–November 2026) dan rata-rata bulanan dengan `time_bucket` |
| 2 | `crud-insert.sql` | Dua baris uji (9001, 9002) bertambah |
| 3 | `crud-update.sql` | Baris 9001 berubah (`berat_badan = 7.55`, JSONB diperbarui) |
| 4 | `crud-delete.sql` | Baris uji terhapus; sisa data uji = 0 |

Contoh `UPDATE` dengan `RETURNING` dan `jsonb_set`:

```sql
UPDATE kunjungan_ts
SET berat_badan = 7.55,
    status_gizi = 'Gizi Baik',
    detail_pemeriksaan = jsonb_set(COALESCE(detail_pemeriksaan, '{}'::jsonb),
                                   '{catatan}', '"koreksi penimbangan"')
WHERE id_kunjungan = 9001
RETURNING id_kunjungan, berat_badan, status_gizi, detail_pemeriksaan;
```

### 4.7 Mengulang dari awal

Kedua skrip DDL idempoten. Jalankan ulang skrip MySQL dan `ddl-timescaledb.sql` untuk mengembalikan kondisi bersih.

---

## 5. Hasil Verifikasi

**MySQL** — jumlah baris per tabel:

| Tabel | Jumlah |
|---|---:|
| `posyandu` | 1 |
| `pengguna` | 1 |
| `balita` | 2 |
| `jadwal_posyandu` | 4 |
| `kunjungan` | 8 |
| `rujukan` | 0 |
| `rekap_bulanan` | 0 |
| `notifikasi` | 0 |

**TimescaleDB** — `kunjungan_ts` berisi **8 baris**, dari `2026-08-19 08:00 +07` sampai `2026-11-18 08:00 +07`, sama dengan jumlah `kunjungan` di MySQL.

**CRUD** — setelah `DELETE`, sisa data uji 0 dan jumlah baris `kunjungan_ts` kembali seperti semula.

---

## 6. Kendala dan Solusi

| Kendala | Solusi |
|---|---|
| PK hypertable harus memuat kolom waktu | PK komposit (`id_kunjungan`, `waktu_kunjungan`) |
| ENUM dan pemisahan tanggal/jam di MySQL | `TEXT` dengan CHECK dan satu kolom `TIMESTAMPTZ` |
| FK mengharuskan tabel referensi ikut ada | Tabel referensi disalin tanpa kolom sensitif |
| Tidak ada JOIN lintas DBMS | Data transaksional (`rujukan`, `rekap_bulanan`, `notifikasi`) tetap di MySQL |
| Data uji CRUD harus mudah dibersihkan | `id_kunjungan` uji dimulai dari 9001 |

### Perbedaan praktis MySQL vs TimescaleDB

- Filter waktu pada hypertable memangkas chunk.
- Nilai waktu `TIMESTAMPTZ` perlu menyertakan zona waktu.
- ID diisi dari sumber, bukan `AUTO_INCREMENT`.
- Kolom JSONB diubah dengan fungsi seperti `jsonb_set`.
- Tersedia `time_bucket` untuk agregasi per periode.
- `RETURNING` didukung pada `INSERT`, `UPDATE`, dan `DELETE`.

---

## 7. Dokumen Terkait

- [`lembar-kerja-modul15.md`](lembar-kerja-modul15.md) — lembar kerja praktikum (pre-test, pemetaan, bukti CRUD, post-test, kesimpulan)
- Laporan lengkap: `Laporan_Praktikum_Modul_15_Kelompok_Fedora.docx`
