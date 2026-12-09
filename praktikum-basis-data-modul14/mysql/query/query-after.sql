SELECT po.nama_posyandu,
       k.status_gizi,
       COUNT(*)                    AS total_kunjungan,
       COUNT(DISTINCT k.id_balita) AS jumlah_balita
FROM jadwal_posyandu j
JOIN kunjungan k ON k.id_jadwal    = j.id_jadwal
JOIN posyandu po ON po.id_posyandu = j.id_posyandu
WHERE j.tanggal >= '2026-11-01'
  AND j.tanggal <  '2026-12-01'
  AND k.status_gizi IN ('Berisiko Stunting', 'Stunting')
GROUP BY po.nama_posyandu, k.status_gizi
ORDER BY po.nama_posyandu, k.status_gizi;
