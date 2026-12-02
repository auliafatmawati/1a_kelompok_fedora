UPDATE kunjungan_ts SET berat_badan = 8.60
WHERE id_kunjungan = 9 AND waktu_kunjungan = '2026-11-25 09:00:00+07';
 
SELECT id_kunjungan, berat_badan FROM kunjungan_ts
WHERE id_kunjungan = 9
