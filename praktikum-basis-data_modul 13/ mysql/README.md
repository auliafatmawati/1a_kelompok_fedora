# Praktikum Modul 13: Implementasi Migrasi Selektif Basis Data (Polyglot Persistence)

**Kelompok:** Fedora (Kelas 1A - D4 TRPL Politeknik Negeri Madiun)

**Proyek:** Sistem Informasi Posyandu dan Stunting (`SiPosTing`)

**DBMS Sumber:** MySQL 8.4.3 (InnoDB)

**DBMS Tujuan:** TimescaleDB (ekstensi PostgreSQL, Time Series Database) — versi PostgreSQL `16`, versi TimescaleDB `2.32.1 `

## Anggota Kelompok

| No | Nama | NIM | Kelas |
|----|------|-----|-------|
| 1 | Adhinia Alkurratu Ainni | 264311001 | 1A |
| 2 | Aulia Fatmawati | 264311006 | 1A |
| 3 | Ngazimatul Khusna | 264311024 | 1A |

## Ringkasan Keputusan Migrasi

* **Dipindahkan ke TimescaleDB:** Tabel `kunjungan` (menjadi hypertable `kunjungan_ts`), dengan waktu kunjungan yang dibentuk dari `jadwal_posyandu.tanggal` + `jadwal_posyandu.jam_mulai`. Disalin pula referensi ringkas `posyandu`, `pengguna`, `balita`, dan `jadwal_posyandu` agar FOREIGN KEY tetap berlaku di target.
* **Tetap di MySQL:** Seluruh data transaksional dan master (`posyandu`, `pengguna`, `balita`, `jadwal_posyandu`, `rujukan`, `rekap_bulanan`, `notifikasi`), termasuk tabel `kunjungan` sebagai sumber kebenaran operasional.
* **Tidak disalin ke target:** Kolom sensitif `password_hash` dan `username` (pengguna), serta `nik`, `nama_ortu`, dan `no_wa_ortu` (balita), sesuai prinsip minimisasi data.

## Struktur Folder

* `mysql/source-schema-and-data/`: DDL `posyandu_stunting1` dan script data contoh di MySQL (`ddl_posyandu_stunting1.sql`, `01_data_contoh.sql`).
* `migration/extraction/`: Query ekstraksi `kunjungan` (JOIN ke `jadwal_posyandu`) dan tabel referensi tanpa kolom sensitif (`01_ekstraksi_kunjungan.sql`).
* `migration/transformation/`: Aturan transformasi (`02_transformasi.md`): `tanggal` + `jam_mulai` menjadi `waktu_kunjungan` (TIMESTAMPTZ, offset +07), ENUM menjadi TEXT + CHECK, JSON menjadi JSONB, dan pembuangan kolom sensitif.
* `migration/loading/`: Script pemuatan data referensi dan `kunjungan_ts` ke TimescaleDB (`03_muat_timescaledb.sql`).
* `target-dbms/structure/`: Script pembuatan database `posyandu_ts`, ekstensi `timescaledb`, tabel referensi, hypertable `kunjungan_ts` (chunk 3 bulan), serta indeks `(id_balita, waktu_kunjungan DESC)` dan `(id_jadwal)` (`04_skema_timescaledb.sql`).
* `target-dbms/crud/`: Script pengujian Create, Read, Update, dan Delete (`05_crud.sql`).
* `target-dbms/workload-query/`: Query workload runtun waktu (rentang waktu dengan `LAG()`, agregat `time_bucket`, `EXPLAIN (ANALYZE, BUFFERS)`) beserta query validasi sumber vs target (`06_workload_dan_validasi.sql`).
* `evidence/screenshots/`: Bukti tangkapan layar hasil migrasi, CRUD, workload, dan validasi.

## Pemetaan Struktur Data

| Sumber (MySQL) | Tujuan (TimescaleDB) | Transformasi |
|----------------|----------------------|--------------|
| `kunjungan` | Hypertable `kunjungan_ts` (partisi `waktu_kunjungan`, chunk 3 bulan) | Tabel relasional menjadi hypertable |
| `jadwal_posyandu.tanggal` + `jam_mulai` | `waktu_kunjungan` `TIMESTAMPTZ` | Digabung dengan `TIMESTAMP()`, diberi offset +07 (Asia/Jakarta) |
| `id_kunjungan` (PK) | `PRIMARY KEY (id_kunjungan, waktu_kunjungan)` | PK menjadi komposit karena hypertable mewajibkan kolom waktu |
| `UNIQUE (id_balita, id_jadwal)` | `UNIQUE (id_balita, id_jadwal, waktu_kunjungan)` | Diperluas dengan kolom waktu |
| `vitamin_a`, `obat_cacing`, `status_gizi` (ENUM) | `TEXT` + `CHECK` | ENUM diganti TEXT dengan batasan nilai |
| `detail_pemeriksaan` (JSON) | `detail_pemeriksaan` (JSONB) | Konversi JSON ke JSONB |
| FK ke `balita`, `jadwal_posyandu`, `pengguna` | FK ke salinan referensi lokal | Tidak ada JOIN lintas DBMS |

## Alasan Keputusan Migrasi

Kelompok kami memigrasikan tabel `kunjungan` dari MySQL ke TimescaleDB karena data ini melekat pada waktu pemeriksaan, bersifat *append-heavy*, dan paling cepat membesar (proyeksi 5.000 balita × 12 kunjungan, sekitar 60.000 baris per tahun). 
Riwayat pengukuran sering dibaca berulang per balita dan per rentang waktu, sedangkan rekap di MySQL harus menggabungkan tiga tabel (`balita`, `kunjungan`, `jadwal_posyandu`) dan menghitung ulang agregat setiap kali dijalankan. 
Hypertable membagi data menjadi chunk berdasarkan waktu sehingga filter rentang waktu hanya membaca chunk yang relevan, indeks `(id_balita, waktu_kunjungan DESC)` mempercepat riwayat per balita, dan `time_bucket` mempermudah agregat per periode, tanpa meninggalkan SQL maupun JSONB. 
Sebaliknya, tabel master dan akun bersifat transaksional serta relasional, sehingga tetap berada di MySQL agar integritas data dan transaksi ACID terjaga.

## Trade-Off yang Diterima

* Dua DBMS harus disinkronkan, dipantau, dicadangkan, dan diatur hak aksesnya secara terpisah.
* Tidak ada JOIN lintas MySQL–TimescaleDB; penggabungan data dilakukan di aplikasi atau melalui proses ETL.
* `PRIMARY KEY` dan `UNIQUE` pada hypertable wajib menyertakan kolom waktu.
* Update dan delete tetap didukung, tetapi pola utamanya append-only.
* Pada 8 baris data contoh, selisih performa dibanding MySQL belum bermakna; manfaat hypertable baru terlihat pada data besar.
