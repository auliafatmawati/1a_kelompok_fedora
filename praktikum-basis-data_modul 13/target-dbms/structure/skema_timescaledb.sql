SELECT create_hypertable('kunjungan_ts', 'waktu_kunjungan',
       chunk_time_interval => INTERVAL '3 months');
 
CREATE INDEX idx_kunjungan_balita_waktu
  ON kunjungan_ts (id_balita, waktu_kunjungan DESC);
CREATE INDEX idx_kunjungan_jadwal ON kunjungan_ts (id_jadwal);
