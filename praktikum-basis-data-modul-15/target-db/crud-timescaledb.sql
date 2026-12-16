-- target-db/crud-select.sql
SELECT id_kunjungan, waktu_kunjungan, berat_badan, tinggi_badan, status_gizi
FROM kunjungan_ts
WHERE id_balita = 1
  AND waktu_kunjungan >= '2026-08-01'
  AND waktu_kunjungan <  '2026-12-01'
ORDER BY waktu_kunjungan;
 
SELECT time_bucket('1 month', waktu_kunjungan) AS bulan,
       ROUND(AVG(berat_badan), 2) AS rata_rata_bb,
       COUNT(DISTINCT id_balita) AS jumlah_balita
FROM kunjungan_ts
GROUP BY bulan
ORDER BY bulan;

-- target-db/crud-insert.sql
INSERT INTO kunjungan_ts
  (id_kunjungan, waktu_kunjungan, id_balita, id_jadwal, id_pengguna,
   berat_badan, tinggi_badan, lingkar_kepala, vitamin_a, obat_cacing,
   status_gizi, detail_pemeriksaan)
SELECT 9001, TIMESTAMPTZ '2026-12-16 08:00:00+07', id_balita, id_jadwal, id_pengguna,
       7.40, 70.5, 45.0, 'Ya', 'Tidak', 'Gizi Baik',
       '{"catatan": "data uji CRUD"}'::jsonb
FROM kunjungan_ts
WHERE id_balita = 1
ORDER BY waktu_kunjungan DESC LIMIT 1;
 
INSERT INTO kunjungan_ts
  (id_kunjungan, waktu_kunjungan, id_balita, id_jadwal, id_pengguna,
   berat_badan, tinggi_badan, lingkar_kepala, vitamin_a, obat_cacing,
   status_gizi, detail_pemeriksaan)
SELECT 9002, TIMESTAMPTZ '2026-12-17 08:00:00+07', id_balita, id_jadwal, id_pengguna,
       7.30, 70.0, 45.0, 'Tidak', 'Tidak', 'Berisiko Stunting',
       '{"catatan": "data uji CRUD"}'::jsonb
FROM kunjungan_ts
WHERE id_balita = 1
ORDER BY waktu_kunjungan DESC LIMIT 1;

SELECT id_kunjungan, waktu_kunjungan, berat_badan, status_gizi
FROM kunjungan_ts WHERE id_kunjungan >= 9000 ORDER BY id_kunjungan;

-- target-db/crud-update.sql
UPDATE kunjungan_ts
SET berat_badan = 7.55,
    status_gizi = 'Gizi Baik',
    detail_pemeriksaan = jsonb_set(COALESCE(detail_pemeriksaan, '{}'::jsonb),
                                   '{catatan}', '"koreksi penimbangan"')
WHERE id_kunjungan = 9001
RETURNING id_kunjungan, berat_badan, status_gizi, detail_pemeriksaan;

-- target-db/crud-delete.sql
DELETE FROM kunjungan_ts
WHERE id_kunjungan >= 9000
RETURNING id_kunjungan;
 
-- Verifikasi
SELECT COUNT(*) AS sisa_data_uji FROM kunjungan_ts WHERE id_kunjungan >= 9000;
SELECT COUNT(*) AS total_kunjungan_ts FROM kunjungan_ts;

