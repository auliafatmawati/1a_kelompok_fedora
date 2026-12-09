SET @kid := (SELECT k.id_kunjungan FROM kunjungan k
             JOIN balita b ON b.id_balita = k.id_balita
             JOIN jadwal_posyandu j ON j.id_jadwal = k.id_jadwal
             WHERE b.nama = 'UJI Balita 1' AND j.tanggal = '2026-11-15');
 
START TRANSACTION;
UPDATE kunjungan SET berat_badan = 8.50 WHERE id_kunjungan = @kid;
SELECT id_kunjungan, berat_badan FROM kunjungan WHERE id_kunjungan = @kid;  -- 8.50 (sementara)
COMMIT;

SELECT k.id_kunjungan, k.berat_badan FROM kunjungan k
JOIN balita b ON b.id_balita = k.id_balita
JOIN jadwal_posyandu j ON j.id_jadwal = k.id_jadwal
WHERE b.nama = 'UJI Balita 1' AND j.tanggal = '2026-11-15';
