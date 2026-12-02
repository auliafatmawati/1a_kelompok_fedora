USE posyandu1;

-- 1. Query Referensi: posyandu (seluruh kolom aman/non-sensitif)
SELECT id_posyandu, nama_posyandu, dusun, desa, kecamatan
FROM posyandu
ORDER BY id_posyandu;

-- 2. Query Referensi: pengguna (tanpa username, password_hash, dan hak_koreksi)
SELECT id_pengguna, id_posyandu, nama, role
FROM pengguna
ORDER BY id_pengguna;

-- 3. Query Referensi: balita (tanpa nik, nama_ortu, dan no_wa_ortu)
SELECT id_balita, id_posyandu, id_pengguna, nama, tgl_lahir, jenis_kelamin
FROM balita
ORDER BY id_balita;

-- 4. Query Referensi: jadwal_posyandu (seluruh kolom aman/non-sensitif)
SELECT id_jadwal, id_posyandu, tanggal, jam_mulai, jenis_kegiatan
FROM jadwal_posyandu
ORDER BY tanggal, id_jadwal;

-- 5. Query Utama: kunjungan (dengan konversi waktu_kunjungan berzona waktu +07)
SELECT k.id_kunjungan,
       CONCAT(DATE_FORMAT(TIMESTAMP(j.tanggal, j.jam_mulai),
              '%Y-%m-%d %H:%i:%s'), '+07') AS waktu_kunjungan,
       k.id_balita, k.id_jadwal, k.id_pengguna, k.berat_badan,
       k.tinggi_badan, k.lingkar_kepala, k.vitamin_a, k.obat_cacing,
       k.status_gizi, k.detail_pemeriksaan
FROM kunjungan k
JOIN jadwal_posyandu j ON j.id_jadwal = k.id_jadwal
ORDER BY j.tanggal, k.id_kunjungan;
