SELECT waktu_kunjungan, berat_badan, tinggi_badan, lingkar_kepala,
       status_gizi
FROM kunjungan_ts
WHERE id_balita = 1
  AND waktu_kunjungan >= '2026-09-01'
  AND waktu_kunjungan <  '2026-12-01'
ORDER BY waktu_kunjungan;
