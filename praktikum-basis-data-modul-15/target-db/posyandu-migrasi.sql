SET TIME ZONE 'Asia/Jakarta';
 
INSERT INTO posyandu VALUES
 (1,'Posyandu Melati 1','Dusun Krajan','Sukamaju','Cikalong');

INSERT INTO pengguna VALUES (1,1,'Siti Aminah','Ketua Posyandu');

INSERT INTO balita VALUES
 (1,1,1,'Alya Putri','2024-05-12','P'),
 (2,1,1,'Bima Pratama','2023-08-24','L');

INSERT INTO jadwal_posyandu VALUES
 (1,1,'2026-08-19','08:00','Penimbangan Rutin & Vitamin A'),
 (2,1,'2026-09-16','08:00','Penimbangan Rutin'),
 (3,1,'2026-10-21','08:00','Penimbangan Rutin'),
 (4,1,'2026-11-18','08:00','Penimbangan Rutin & Pemberian PMT');
 
INSERT INTO kunjungan_ts VALUES
(1,'2026-08-19 08:00:00+07',1,1,1,7.90,68.0,43.8,'Ya','Tidak',
 'Gizi Baik',NULL),
(2,'2026-08-19 08:00:00+07',2,1,1,6.80,66.0,42.5,'Ya','Tidak',
 'Berisiko Stunting',NULL),
(3,'2026-09-16 08:00:00+07',1,2,1,8.10,69.2,44.0,'Tidak','Tidak',
 'Gizi Baik',NULL),
(4,'2026-09-16 08:00:00+07',2,2,1,6.90,66.9,42.7,'Tidak','Tidak',
 'Berisiko Stunting',NULL),
(5,'2026-10-21 08:00:00+07',1,3,1,8.30,70.5,44.2,'Tidak','Tidak',
 'Gizi Baik',NULL),
(6,'2026-10-21 08:00:00+07',2,3,1,7.00,67.8,42.8,'Tidak','Tidak',
 'Berisiko Stunting',NULL),
(7,'2026-11-18 08:00:00+07',1,4,1,8.50,72.0,44.5,'Ya','Tidak',
 'Gizi Baik',
 '{"imunisasi_diberikan":["Polio 4","DPT-HB-Hib 3"],
   "catatan_kader":"Pertumbuhan sesuai grafik KMS",
   "konseling_gizi":true}'::jsonb),
(8,'2026-11-18 08:00:00+07',2,4,1,7.20,68.5,43.0,'Ya','Ya',
 'Berisiko Stunting',
 '{"riwayat_alergi":["Susu Sapi","Telur"],
   "intervensi_pmt":{"jenis_produk":"Biskuit Balita Kemenkes",
   "jumlah_bungkus":15,"jadwal_evaluasi_hari":14},
   "status_evaluasi":"Berat badan mulai naik 0.3 kg"}'::jsonb);

