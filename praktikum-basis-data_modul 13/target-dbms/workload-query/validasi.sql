-- MySQL
SELECT COUNT(*), MIN(TIMESTAMP(j.tanggal,j.jam_mulai)),
       MAX(TIMESTAMP(j.tanggal,j.jam_mulai)),
       SUM(k.berat_badan), SUM(k.tinggi_badan)
FROM kunjungan k JOIN jadwal_posyandu j ON j.id_jadwal = k.id_jadwal;
 
-- TimescaleDB
SELECT COUNT(*), MIN(waktu_kunjungan), MAX(waktu_kunjungan),
       SUM(berat_badan), SUM(tinggi_badan)
FROM kunjungan_ts;
 
SELECT status_gizi, COUNT(*) FROM kunjungan_ts GROUP BY status_gizi;
SELECT COUNT(*) FROM kunjungan_ts WHERE detail_pemeriksaan IS NOT NULL;
