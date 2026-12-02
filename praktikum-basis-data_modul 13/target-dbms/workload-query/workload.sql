-- (1) Tren berat badan Bima Pratama pada rentang waktu
SELECT waktu_kunjungan, berat_badan,
       berat_badan - LAG(berat_badan) OVER (ORDER BY waktu_kunjungan)
         AS selisih_bb
FROM kunjungan_ts
WHERE id_balita = 2
  AND waktu_kunjungan >= '2026-08-01' AND waktu_kunjungan < '2026-12-01'
ORDER BY waktu_kunjungan;

-- (2) Rata-rata berat badan per bulan (time_bucket)
SELECT time_bucket('1 month', waktu_kunjungan, 'Asia/Jakarta') AS bulan,
       ROUND(AVG(berat_badan), 2) AS rata_bb,
       COUNT(DISTINCT id_balita) AS jml_balita
FROM kunjungan_ts
GROUP BY bulan ORDER BY bulan;

-- (3) Inspeksi rencana eksekusi (pemangkasan chunk & penggunaan indeks)
EXPLAIN (ANALYZE, BUFFERS)
SELECT waktu_kunjungan, berat_badan, tinggi_badan
FROM kunjungan_ts
WHERE id_balita = 1
  AND waktu_kunjungan >= '2026-11-01' AND waktu_kunjungan < '2026-12-01';
