Analisis Performa Query, Transaksi, dan Trade-Off DBMS

Proyek: SiPosTing, Sistem Informasi Posyandu dan Pemantauan Stunting
Kelompok: Kelompok Fedora (Kelas 1A, TRPL)
DBMS Utama: MySQL 8.4.3 (InnoDB, Laragon, phpMyAdmin), database posyandu_stunting1
DBMS Tambahan: TimescaleDB 2.32.1 di atas PostgreSQL 16 (Docker, DBeaver), database posyandu_ts, kategori Time Series Database


1. Perbandingan Optimisasi Query (EXPLAIN & EXPLAIN ANALYZE)
1.1 MySQL: sebelum dan sesudah optimisasi

Workload yang diuji adalah membaca riwayat pengukuran satu balita pada rentang tanggal, dengan JOIN balita, kunjungan, dan jadwal_posyandu.

Query sebelum optimisasi (SELECT *, tanpa indeks pendukung rentang tanggal):

sql
EXPLAIN ANALYZE
SELECT *
FROM kunjungan k
JOIN balita b            ON b.id_balita = k.id_balita
JOIN jadwal_posyandu j   ON j.id_jadwal = k.id_jadwal
WHERE k.id_balita = 1
  AND j.tanggal BETWEEN '2026-09-01' AND '2026-11-30'
ORDER BY j.tanggal;

Query sesudah optimisasi (kolom spesifik, indeks gabungan pada jadwal_posyandu):

sql
CREATE INDEX idx_jadwal_tanggal ON jadwal_posyandu (tanggal, id_jadwal);

EXPLAIN ANALYZE
SELECT k.id_kunjungan, b.nama, j.tanggal,
       k.berat_badan, k.tinggi_badan, k.status_gizi
FROM kunjungan k
JOIN balita b            ON b.id_balita = k.id_balita
JOIN jadwal_posyandu j   ON j.id_jadwal = k.id_jadwal
WHERE k.id_balita = 1
  AND j.tanggal BETWEEN '2026-09-01' AND '2026-11-30'
ORDER BY j.tanggal;
Indikator	Sebelum Optimisasi	Sesudah Optimisasi
Query	SELECT * dengan JOIN 3 tabel (kunjungan, balita, jadwal_posyandu)	6 kolom spesifik (id_kunjungan, nama, tanggal, berat_badan, tinggi_badan, status_gizi)
Access Type	⬜	⬜
Indeks Digunakan	⬜	⬜ (diharapkan memakai idx_jadwal_tanggal)
Estimasi Rows	⬜	⬜
Extra	⬜	⬜
Waktu EXPLAIN ANALYZE	⬜ ms	⬜ ms

Kesimpulan optimisasi MySQL: ⬜ (isi setelah hasil terisi. Bandingkan estimasi baris dan waktu. Pada data contoh yang hanya 8 baris, selisih waktu bisa tidak bermakna, sehingga fokuskan analisis pada perubahan access type, indeks yang dipakai, dan estimasi rows.)

1.2 TimescaleDB: pembuktian pemangkasan chunk dan indeks

Pada kunjungan_ts (hypertable, chunk 3 bulan, indeks idx_kunjungan_balita_waktu pada (id_balita, waktu_kunjungan DESC)):

sql
EXPLAIN (ANALYZE, BUFFERS)
SELECT waktu_kunjungan, berat_badan, tinggi_badan
FROM kunjungan_ts
WHERE id_balita = 1
  AND waktu_kunjungan >= '2026-11-01'
  AND waktu_kunjungan <  '2026-12-01';
Indikator	Hasil Aktual (DBeaver)
Access Type	Index Scan pada _hyper_1_2_chunk (bukan Seq Scan)
Indeks Digunakan	idx_kunjungan_balita_waktu
Chunk yang diperiksa	1 dari 2 chunk (_hyper_1_1_chunk, _hyper_1_2_chunk)
Estimasi Rows	cost=0.15..2.37, rows=1, width=32
Actual time	0.157..0.231 ms, rows=1
Buffers	shared hit=3 dirtied=1
Planning Time	2.082 ms
Execution Time	0.388 ms

Kesimpulan: rencana eksekusi membuktikan filter waktu hanya memeriksa chunk yang relevan dan indeks gabungan dipakai. Waktu 0,388 ms pada 8 baris tidak dapat dijadikan bukti lebih cepat dibanding MySQL. Manfaat baru nyata pada data besar, dengan proyeksi sekitar 60.000 baris kunjungan per tahun (5.000 balita × 12 kunjungan).

1.3 Workload deret waktu yang dijalankan di TimescaleDB

Tren berat badan Bima Pratama (fungsi window LAG):

waktu_kunjungan	berat_badan	selisih_bb
2026-08-19 08:00:00+07	6.80	NULL
2026-09-16 08:00:00+07	6.90	0.10
2026-10-21 08:00:00+07	7.00	0.10
2026-11-18 08:00:00+07	7.20	0.20

Rata-rata berat badan per bulan (time_bucket('1 month', waktu_kunjungan, 'Asia/Jakarta')):

bulan	rata_bb	jml_balita
2026-08	7.35	2
2026-09	7.50	2
2026-10	7.65	2
2026-11	7.85	2

Kedua workload dijawab dari satu tabel tanpa JOIN tiga tabel seperti query rekap di MySQL.

2. Ringkasan Pengujian Transaksi ACID (MySQL InnoDB)

Pengujian dijalankan di phpMyAdmin pada database posyandu_stunting1. Pastikan autocommit tidak mengganggu dengan memulai setiap pengujian memakai START TRANSACTION.

2.1 Transaksi berhasil (UPDATE + COMMIT)
sql
START TRANSACTION;
UPDATE kunjungan SET berat_badan = 7.25 WHERE id_kunjungan = 8;
COMMIT;
SELECT id_kunjungan, berat_badan FROM kunjungan WHERE id_kunjungan = 8;
Hasil yang diharapkan: berat_badan kunjungan 8 berubah permanen dari 7.20 menjadi 7.25.
Hasil aktual: ⬜
2.2 Transaksi dibatalkan (UPDATE + ROLLBACK)
sql
START TRANSACTION;
UPDATE kunjungan SET berat_badan = 9.99 WHERE id_kunjungan = 8;
SELECT berat_badan FROM kunjungan WHERE id_kunjungan = 8;  -- terlihat 9.99 di dalam transaksi
ROLLBACK;
SELECT berat_badan FROM kunjungan WHERE id_kunjungan = 8;
Hasil yang diharapkan: perubahan ke 9.99 dibatalkan sehingga berat_badan tetap 7.25.
Hasil aktual: ⬜
2.3 Beberapa operasi (UPDATE + INSERT + COMMIT)
sql
START TRANSACTION;
INSERT INTO jadwal_posyandu (id_posyandu, tanggal, jam_mulai, jenis_kegiatan)
VALUES (1, '2026-11-25', '09:00:00', 'Penimbangan Susulan');
INSERT INTO kunjungan (id_balita, id_jadwal, id_pengguna, berat_badan,
                       tinggi_badan, lingkar_kepala, vitamin_a, obat_cacing, status_gizi)
VALUES (1, LAST_INSERT_ID(), 1, 8.55, 72.3, 44.5, 'Tidak', 'Tidak', 'Gizi Baik');
COMMIT;
SELECT COUNT(*) FROM kunjungan;
Hasil yang diharapkan: jadwal susulan dan satu kunjungan baru tersimpan bersamaan, total kunjungan menjadi 9 baris. Kedua perintah INSERT sukses atau gagal bersama.
Hasil aktual: ⬜
Pembersihan data uji: hapus kunjungan baru lebih dahulu, lalu jadwal susulan (urutan mengikuti FOREIGN KEY), agar data kembali 8 baris seperti sumber.
2.4 Kaitan dengan sifat ACID
Sifat	Pembuktian
Atomicity	Dua INSERT pada 2.3 tersimpan bersama; pada 2.2 seluruh perubahan dibatalkan
Consistency	FOREIGN KEY kunjungan → jadwal_posyandu dan balita tetap terjaga
Isolation	Perubahan di dalam transaksi belum terlihat sesi lain sebelum COMMIT (opsional, uji dengan dua tab phpMyAdmin)
Durability	Hasil setelah COMMIT tetap ada setelah query dijalankan ulang
3. Evaluasi Trade-Off DBMS Tambahan (TimescaleDB)
Workload yang Ditangani TimescaleDB: pembacaan riwayat pengukuran balita per rentang waktu, analisis tren, dan agregat per bulan, dari salinan tabel kunjungan yang dimigrasikan sebagai hypertable kunjungan_ts.
Keunggulan:
Hypertable membagi data menjadi chunk berdasarkan waktu, sehingga filter rentang waktu hanya membaca chunk relevan (terbukti pada bagian 1.2).
Indeks (id_balita, waktu_kunjungan DESC) mempercepat pencarian riwayat per balita.
time_bucket dan fungsi window memudahkan agregat dan tren tanpa JOIN tiga tabel.
Tetap memakai SQL dan model relasional, serta mendukung JSONB untuk detail_pemeriksaan.
Retensi data dapat dikelola dengan drop_chunks().
Keterbatasan:
PRIMARY KEY dan UNIQUE wajib memuat kolom waktu, sehingga PK menjadi komposit (id_kunjungan, waktu_kunjungan).
Waktu kunjungan tidak tersimpan di tabel kunjungan MySQL, jadi harus dibentuk dari jadwal_posyandu (tanggal + jam_mulai, zona Asia/Jakarta).
Tidak ada JOIN langsung antara MySQL dan TimescaleDB; integritas lintas DBMS dijaga lewat salinan tabel referensi dan proses ETL.
Dua DBMS harus disinkronkan, dicadangkan, dan diatur hak aksesnya terpisah; update dan delete bukan pola utama.
Pada data contoh 8 baris, keunggulan performa belum dapat dibuktikan secara angka.
Data yang Tetap di MySQL: semua data transaksional dan master (posyandu, pengguna termasuk password_hash, balita termasuk NIK dan kontak orang tua, jadwal_posyandu, rujukan, rekap_bulanan, notifikasi), serta tabel kunjungan sebagai sumber kebenaran. Data ini membutuhkan integritas relasi ketat dan transaksi ACID.
Data yang Tidak Disalin ke TimescaleDB: password_hash, username, nik, nama_ortu, dan no_wa_ortu, sesuai prinsip minimisasi data dan least privilege.
Hasil validasi migrasi
Indikator	MySQL	TimescaleDB	Status
Jumlah baris kunjungan	8	8	Sesuai
Waktu paling awal	2026-08-19 08:00:00	2026-08-19 08:00:00+07	Sesuai
Waktu paling akhir	2026-11-18 08:00:00	2026-11-18 08:00:00+07	Sesuai
Total berat_badan	60.70	60.70	Sesuai
Total tinggi_badan	548.9	548.9	Sesuai

Kesimpulan: MySQL tetap menjadi sumber kebenaran data operasional dan transaksi ACID, 
sedangkan TimescaleDB melayani pembacaan riwayat berbasis waktu. 
Keunggulan query waktu dibayar dengan kompleksitas sinkronisasi, pengelolaan, dan backup dua DBMS.
