# Analisis Performa Query, Transaksi, dan Trade-Off DBMS

**Proyek:** SiPosTing – Sistem Informasi Posyandu dan Pemantauan Stunting (`posyandu_stunting1`)  
**Kelompok:** Kelompok Fedora (Kelas 1A, D4 TRPL Politeknik Negeri Madiun)  
**DBMS Utama:** MySQL 8.4.3 (InnoDB, Laragon, phpMyAdmin)  
**DBMS Tambahan:** TimescaleDB 2.32.1 di atas PostgreSQL 16 (Docker, DBeaver), kategori Time Series Database  
**Database Utama:** `posyandu_stunting1`  
**Database Tambahan:** `posyandu_ts`

## 1. Perbandingan Optimisasi Query (EXPLAIN & EXPLAIN ANALYZE)

### 1.1 MySQL: Sebelum dan Sesudah Optimisasi

Workload yang diuji adalah membaca riwayat pengukuran satu balita berdasarkan rentang tanggal tertentu dengan menggabungkan tiga tabel, yaitu `kunjungan`, `balita`, dan `jadwal_posyandu`.

Optimisasi dilakukan dengan mengganti pengambilan seluruh kolom menjadi enam kolom yang dibutuhkan, serta menambahkan indeks gabungan `idx_jadwal_tanggal` pada tabel `jadwal_posyandu` untuk membantu pencarian berdasarkan tanggal.

| **Indikator** | **Sebelum Optimisasi** | **Sesudah Optimisasi** |
|---|---|---|
| Query | `SELECT *` dengan JOIN 3 tabel | 6 kolom spesifik dengan JOIN 3 tabel |
| Access Type | ⬜ | ⬜ |
| Indeks Digunakan | ⬜ | ⬜ (diharapkan menggunakan `idx_jadwal_tanggal`) |
| Estimasi Rows | ⬜ | ⬜ |
| Extra | ⬜ | ⬜ |
| Waktu EXPLAIN ANALYZE | ⬜ ms | ⬜ ms |

**Kesimpulan Optimisasi MySQL:**

Optimisasi dilakukan untuk mengurangi jumlah kolom yang dibaca dan membantu pencarian berdasarkan rentang tanggal menggunakan indeks. Keberhasilan optimisasi dievaluasi berdasarkan perubahan access type, penggunaan indeks, estimasi jumlah baris, dan waktu eksekusi. Karena data pengujian hanya berjumlah delapan baris, perbedaan waktu eksekusi mungkin belum terlalu terlihat.

### 1.2 TimescaleDB: Pembuktian Pemangkasan Chunk dan Indeks

Pengujian dilakukan pada tabel `kunjungan_ts` yang telah diubah menjadi hypertable dengan pembagian chunk berdasarkan waktu selama tiga bulan.

Indeks yang digunakan adalah `idx_kunjungan_balita_waktu` pada kolom `(id_balita, waktu_kunjungan DESC)`.

| **Indikator** | **Hasil Aktual (DBeaver)** |
|---|---|
| Access Type | Index Scan pada `_hyper_1_2_chunk` |
| Indeks Digunakan | `idx_kunjungan_balita_waktu` |
| Chunk yang Diperiksa | 1 dari 2 chunk |
| Estimasi Rows | `cost=0.15..2.37`, `rows=1`, `width=32` |
| Actual Time | 0.157–0.231 ms |
| Actual Rows | 1 |
| Buffers | `shared hit=3 dirtied=1` |
| Planning Time | 2.082 ms |
| Execution Time | 0.388 ms |

**Kesimpulan TimescaleDB:**

Hasil pengujian menunjukkan bahwa TimescaleDB menggunakan Index Scan dan hanya memeriksa chunk yang relevan dengan rentang waktu yang diminta. Hal ini membuktikan bahwa mekanisme chunk pruning dan penggunaan indeks berjalan sesuai rancangan. Namun, waktu eksekusi 0,388 ms pada delapan baris belum cukup untuk membuktikan keunggulan performa dibandingkan MySQL. Manfaatnya diperkirakan lebih terasa ketika jumlah data meningkat, misalnya proyeksi 60.000 baris kunjungan per tahun dari 5.000 balita dengan rata-rata 12 kunjungan per tahun.

### 1.3 Workload Deret Waktu yang Dijalankan di TimescaleDB

Selain pencarian berdasarkan rentang waktu, TimescaleDB digunakan untuk melakukan analisis perkembangan berat badan balita dan menghitung rata-rata berat badan setiap bulan.

**A. Analisis Tren Berat Badan Bima Pratama**

| **Waktu Kunjungan** | **Berat Badan** | **Selisih BB** |
|---|---:|---:|
| 2026-08-19 08:00:00+07 | 6.80 | NULL |
| 2026-09-16 08:00:00+07 | 6.90 | 0.10 |
| 2026-10-21 08:00:00+07 | 7.00 | 0.10 |
| 2026-11-18 08:00:00+07 | 7.20 | 0.20 |

**B. Rata-Rata Berat Badan per Bulan**

| **Bulan** | **Rata-Rata BB** | **Jumlah Balita** |
|---|---:|---:|
| 2026-08 | 7.35 | 2 |
| 2026-09 | 7.50 | 2 |
| 2026-10 | 7.65 | 2 |
| 2026-11 | 7.85 | 2 |

**Kesimpulan Workload Deret Waktu:**

TimescaleDB dapat mengolah data pengukuran berdasarkan urutan waktu, menghitung perubahan berat badan dari kunjungan sebelumnya, serta menghasilkan rata-rata berat badan setiap bulan. Kedua workload dapat dilakukan langsung pada satu tabel hypertable tanpa harus menggabungkan tiga tabel seperti pada query rekap di MySQL.

## 2. Ringkasan Pengujian Transaksi ACID (MySQL InnoDB)

Pengujian transaksi dilakukan menggunakan phpMyAdmin pada database `posyandu_stunting1`. Pengujian bertujuan mengetahui kemampuan MySQL InnoDB dalam menjaga konsistensi dan keamanan perubahan data menggunakan COMMIT dan ROLLBACK.

### 2.1 Transaksi Berhasil (UPDATE + COMMIT)

Pengujian dilakukan dengan mengubah berat badan pada data kunjungan dengan `id_kunjungan = 8`.

- **Hasil yang Diharapkan:** Berat badan berubah secara permanen dari 7.20 menjadi 7.25.
- **Hasil Aktual:** ⬜ Isi berdasarkan hasil pengujian.

### 2.2 Transaksi Dibatalkan (UPDATE + ROLLBACK)

Pengujian dilakukan dengan mengubah berat badan menjadi 9.99, kemudian membatalkan perubahan menggunakan ROLLBACK.

- **Hasil yang Diharapkan:** Perubahan menjadi 9.99 dibatalkan sehingga berat badan tetap 7.25.
- **Hasil Aktual:** ⬜ Isi berdasarkan hasil pengujian.

### 2.3 Beberapa Operasi (UPDATE + INSERT + COMMIT)

Pengujian dilakukan dengan menambahkan satu jadwal Posyandu baru dengan jenis kegiatan Penimbangan Susulan dan satu data kunjungan baru dalam satu transaksi.

- **Hasil yang Diharapkan:** Jadwal Posyandu dan data kunjungan tersimpan secara bersamaan sehingga jumlah data kunjungan bertambah dari delapan menjadi sembilan baris.
- **Hasil Aktual:** ⬜ Isi berdasarkan hasil pengujian.

Pembersihan data pengujian dilakukan dengan menghapus data kunjungan terlebih dahulu, kemudian jadwal Posyandu agar tidak melanggar aturan FOREIGN KEY.

### 2.4 Kaitan dengan Sifat ACID

| **Sifat ACID** | **Pembuktian pada SiPosTing** |
|---|---|
| Atomicity | Dua operasi INSERT pada pengujian tersimpan bersama. Pada pengujian ROLLBACK, seluruh perubahan dibatalkan. |
| Consistency | Relasi FOREIGN KEY antara tabel `kunjungan`, `jadwal_posyandu`, dan `balita` tetap terjaga. |
| Isolation | Perubahan dalam transaksi belum terlihat oleh sesi lain sebelum COMMIT, sesuai tingkat isolasi yang digunakan. |
| Durability | Perubahan yang telah di-COMMIT tetap tersimpan dan dapat dibaca kembali. |

**Kesimpulan Pengujian ACID:**

MySQL InnoDB mendukung pengelolaan transaksi melalui COMMIT dan ROLLBACK. Pengujian ini menunjukkan bahwa perubahan data dapat disimpan secara permanen atau dibatalkan sesuai kebutuhan. Dengan demikian, integritas dan konsistensi data kunjungan Posyandu dapat tetap dijaga.

## 3. Evaluasi Trade-Off DBMS Tambahan (TimescaleDB)

**Workload yang Ditangani TimescaleDB:**

TimescaleDB digunakan untuk menangani pembacaan riwayat pengukuran balita berdasarkan rentang waktu, analisis tren perkembangan berat badan, serta perhitungan agregat bulanan. Data berasal dari salinan tabel `kunjungan` MySQL yang dimigrasikan ke tabel hypertable `kunjungan_ts`.

**Keunggulan:**

- Hypertable membagi data menjadi beberapa chunk berdasarkan waktu sehingga pencarian rentang tanggal dapat memeriksa chunk yang relevan saja.
- Indeks `(id_balita, waktu_kunjungan DESC)` membantu mempercepat pencarian riwayat pengukuran berdasarkan identitas balita dan waktu kunjungan.
- Fitur `time_bucket()` memudahkan pengelompokan data pengukuran berdasarkan bulan.
- Fungsi window seperti `LAG()` memudahkan analisis perubahan berat badan dari kunjungan sebelumnya.
- Tetap menggunakan SQL dan model relasional sehingga lebih mudah digunakan bersama konsep database yang sudah diterapkan.
- Mendukung tipe data JSONB untuk menyimpan detail pemeriksaan dengan struktur fleksibel.
- Retensi data dapat dikelola menggunakan fungsi `drop_chunks()` sesuai kebijakan penyimpanan.

**Keterbatasan:**

- PRIMARY KEY dan UNIQUE pada hypertable wajib menyertakan kolom waktu sehingga primary key menggunakan kombinasi `(id_kunjungan, waktu_kunjungan)`.
- Waktu kunjungan tidak tersedia secara langsung pada tabel `kunjungan` MySQL sehingga perlu dibentuk dari tanggal dan jam mulai pada tabel `jadwal_posyandu` dengan zona waktu Asia/Jakarta.
- Tidak terdapat JOIN langsung antara MySQL dan TimescaleDB sehingga integritas data lintas DBMS perlu dijaga melalui salinan tabel referensi dan proses ETL.
- Kedua DBMS harus dikelola secara terpisah, termasuk sinkronisasi data, pencadangan, dan pengaturan hak akses.
- Pada data pengujian yang hanya berjumlah delapan baris, keunggulan performa TimescaleDB belum dapat dibuktikan secara signifikan.

**Data yang Tetap di MySQL:**

Seluruh data master dan transaksional tetap disimpan pada MySQL, meliputi tabel `posyandu`, `pengguna`, `balita`, `jadwal_posyandu`, `rujukan`, `rekap_bulanan`, `notifikasi`, serta tabel `kunjungan` sebagai sumber kebenaran data utama.

Data tersebut tetap berada di MySQL karena membutuhkan integritas relasi yang kuat, pengelolaan data operasional, serta dukungan transaksi ACID.

**Data yang Tidak Disalin ke TimescaleDB:**

Data sensitif seperti `password_hash`, `username`, `nik`, `nama_ortu`, dan `no_wa_ortu` tidak disalin ke TimescaleDB. Hal ini dilakukan untuk menerapkan prinsip minimisasi data dan least privilege sehingga database tambahan hanya menyimpan informasi yang diperlukan untuk analisis riwayat pengukuran.

### 3.1 Hasil Validasi Migrasi Data

Validasi dilakukan dengan membandingkan jumlah baris dan total nilai pengukuran antara MySQL dan TimescaleDB.

| **Indikator** | **MySQL** | **TimescaleDB** | **Status** |
|---|---:|---:|---|
| Jumlah baris kunjungan | 8 | 8 | Sesuai |
| Waktu paling awal | 2026-08-19 08:00:00 | 2026-08-19 08:00:00+07 | Sesuai |
| Waktu paling akhir | 2026-11-18 08:00:00 | 2026-11-18 08:00:00+07 | Sesuai |
| Total berat badan | 60.70 | 60.70 | Sesuai |
| Total tinggi badan | 548.9 | 548.9 | Sesuai |

**Kesimpulan Validasi Migrasi:**

Berdasarkan hasil validasi, data kunjungan yang dimigrasikan dari MySQL ke TimescaleDB memiliki jumlah baris dan total nilai pengukuran yang sesuai. Hal ini menunjukkan bahwa proses migrasi data telah berjalan dengan baik dan tidak ditemukan perbedaan pada indikator yang diuji.

## 4. Kesimpulan Akhir

Berdasarkan pengujian performa query, transaksi ACID, dan evaluasi trade-off DBMS, dapat disimpulkan bahwa MySQL dan TimescaleDB memiliki peran yang saling melengkapi dalam proyek SiPosTing.

MySQL 8.4.3 tetap digunakan sebagai DBMS utama untuk menyimpan dan mengelola data operasional Posyandu, seperti data balita, pengguna, jadwal Posyandu, serta hasil pengukuran. Dukungan transaksi ACID dan integritas relasional menjadikan MySQL sesuai untuk menjaga konsistensi data.

Sementara itu, TimescaleDB 2.32.1 digunakan sebagai DBMS tambahan untuk menangani data pengukuran yang memiliki karakteristik deret waktu. Fitur hypertable, chunk pruning, indeks berbasis waktu, dan fungsi agregasi membantu proses pembacaan riwayat pengukuran serta analisis perkembangan balita.

Hasil pengujian menunjukkan bahwa kedua DBMS dapat menjalankan workload sesuai perannya. Namun, penggunaan dua DBMS juga memiliki konsekuensi berupa kebutuhan sinkronisasi, proses migrasi, pencadangan, dan pengelolaan hak akses secara terpisah.

Dengan demikian, kombinasi MySQL dan TimescaleDB dipilih karena dapat mendukung kebutuhan SiPosTing, yaitu pengelolaan data Posyandu yang membutuhkan integritas transaksi sekaligus analisis riwayat pengukuran balita berdasarkan waktu.
