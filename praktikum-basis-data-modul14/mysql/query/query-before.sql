SELECT po.nama_posyandu,
       k.status_gizi,
       COUNT(*)                    AS total_kunjungan,
       COUNT(DISTINCT b.id_balita) AS jumlah_balita
FROM kunjungan k
JOIN jadwal_posyandu j ON j.id_jadwal    = k.id_jadwal
JOIN balita b          ON b.id_balita    = k.id_balita
JOIN posyandu po       ON po.id_posyandu = j.id_posyandu
WHERE MONTH(j.tanggal) = 11
  AND YEAR(j.tanggal)  = 2026
  AND k.status_gizi IN ('Berisiko Stunting', 'Stunting')
GROUP BY po.nama_posyandu, k.status_gizi
ORDER BY po.nama_posyandu, k.status_gizi;
