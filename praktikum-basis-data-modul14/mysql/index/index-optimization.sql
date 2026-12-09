CREATE INDEX idx_jadwal_tanggal
    ON jadwal_posyandu (tanggal);
 
CREATE INDEX idx_kunjungan_jadwal_status
    ON kunjungan (id_jadwal, status_gizi, id_balita);
 
ANALYZE TABLE jadwal_posyandu, kunjungan;   -- perbarui statistik tabel
SHOW INDEX FROM kunjungan;
SHOW INDEX FROM jadwal_posyandu;
