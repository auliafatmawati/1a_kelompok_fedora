CREATE DATABASE IF NOT EXISTS posyandu_stunting1;
USE posyandu_stunting1;


-- TABEL BALITA
CREATE TABLE `balita` (
  `id_balita` int NOT NULL,
  `id_posyandu` int NOT NULL,
  `id_pengguna` int NOT NULL,
  `nik` char(16) DEFAULT NULL,
  `nama` varchar(100) NOT NULL,
  `tgl_lahir` date NOT NULL,
  `jenis_kelamin` enum('L','P') NOT NULL,
  `nama_ortu` varchar(100) NOT NULL,
  `no_wa_ortu` varchar(20) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Dumping data for table `balita`
--

INSERT INTO `balita` (`id_balita`, `id_posyandu`, `id_pengguna`, `nik`, `nama`, `tgl_lahir`, `jenis_kelamin`, `nama_ortu`, `no_wa_ortu`) VALUES
(1, 1, 1, '3201011205240001', 'Alya Putri', '2024-05-12', 'P', 'Rina Marlina', '081234567890'),
(2, 1, 1, '3201012408230002', 'Bima Pratama', '2023-08-24', 'L', 'Dedi Kurniawan', '081298765432');

-- TABEL JADWAL POSYANDU
CREATE TABLE `jadwal_posyandu` (
  `id_jadwal` int NOT NULL,
  `id_posyandu` int NOT NULL,
  `tanggal` date NOT NULL,
  `jam_mulai` time NOT NULL,
  `jenis_kegiatan` varchar(100) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Dumping data for table `jadwal_posyandu`
--

INSERT INTO `jadwal_posyandu` (`id_jadwal`, `id_posyandu`, `tanggal`, `jam_mulai`, `jenis_kegiatan`) VALUES
(1, 1, '2026-08-19', '08:00:00', 'Penimbangan Rutin & Vitamin A'),
(2, 1, '2026-09-16', '08:00:00', 'Penimbangan Rutin'),
(3, 1, '2026-10-21', '08:00:00', 'Penimbangan Rutin'),
(4, 1, '2026-11-18', '08:00:00', 'Penimbangan Rutin & Pemberian PMT');

-- TABEL KUNJUNGAN
CREATE TABLE `kunjungan` (
  `id_kunjungan` int NOT NULL,
  `id_balita` int NOT NULL,
  `id_jadwal` int NOT NULL,
  `id_pengguna` int NOT NULL,
  `berat_badan` decimal(5,2) NOT NULL,
  `tinggi_badan` decimal(5,1) NOT NULL,
  `lingkar_kepala` decimal(4,1) DEFAULT NULL,
  `vitamin_a` enum('Ya','Tidak') NOT NULL DEFAULT 'Tidak',
  `obat_cacing` enum('Ya','Tidak') NOT NULL DEFAULT 'Tidak',
  `status_gizi` enum('Gizi Baik','Berisiko Stunting','Stunting') DEFAULT NULL,
  `detail_pemeriksaan` json DEFAULT NULL
) ;

--
-- Dumping data for table `kunjungan`
--

INSERT INTO `kunjungan` (`id_kunjungan`, `id_balita`, `id_jadwal`, `id_pengguna`, `berat_badan`, `tinggi_badan`, `lingkar_kepala`, `vitamin_a`, `obat_cacing`, `status_gizi`, `detail_pemeriksaan`) VALUES
(1, 1, 1, 1, 7.90, 68.0, 43.8, 'Ya', 'Tidak', 'Gizi Baik', NULL),
(2, 2, 1, 1, 6.80, 66.0, 42.5, 'Ya', 'Tidak', 'Berisiko Stunting', NULL),
(3, 1, 2, 1, 8.10, 69.2, 44.0, 'Tidak', 'Tidak', 'Gizi Baik', NULL),
(4, 2, 2, 1, 6.90, 66.9, 42.7, 'Tidak', 'Tidak', 'Berisiko Stunting', NULL),
(5, 1, 3, 1, 8.30, 70.5, 44.2, 'Tidak', 'Tidak', 'Gizi Baik', NULL),
(6, 2, 3, 1, 7.00, 67.8, 42.8, 'Tidak', 'Tidak', 'Berisiko Stunting', NULL),
(7, 1, 4, 1, 8.50, 72.0, 44.5, 'Ya', 'Tidak', 'Gizi Baik', '{\"catatan_kader\": \"Pertumbuhan sesuai grafik KMS\", \"konseling_gizi\": true, \"imunisasi_diberikan\": [\"Polio 4\", \"DPT-HB-Hib 3\"]}'),
(8, 2, 4, 1, 7.20, 68.5, 43.0, 'Ya', 'Ya', 'Berisiko Stunting', '{\"intervensi_pmt\": {\"jenis_produk\": \"Biskuit Balita Kemenkes\", \"jumlah_bungkus\": 15, \"jadwal_evaluasi_hari\": 14}, \"riwayat_alergi\": [\"Susu Sapi\", \"Telur\"], \"status_evaluasi\": \"Berat badan mulai naik 0.3 kg\"}');

-- TABEL NOTOFIKASI
CREATE TABLE `notifikasi` (
  `id_notif` int NOT NULL,
  `id_balita` int NOT NULL,
  `jenis` enum('Jadwal','Hasil') NOT NULL,
  `kanal` enum('WhatsApp','Push') NOT NULL,
  `waktu_kirim` datetime NOT NULL,
  `status_kirim` enum('Antre','Terkirim','Gagal') NOT NULL DEFAULT 'Antre'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- TABEL PENGGUNA
CREATE TABLE `pengguna` (
  `id_pengguna` int NOT NULL,
  `id_posyandu` int NOT NULL,
  `nama` varchar(100) NOT NULL,
  `username` varchar(50) NOT NULL,
  `password_hash` varchar(255) NOT NULL,
  `role` enum('Ketua Posyandu','Anggota BKB','Kader','Petugas Puskesmas') NOT NULL DEFAULT 'Kader',
  `hak_koreksi` tinyint(1) GENERATED ALWAYS AS ((`role` in (_utf8mb4'Ketua Posyandu',_utf8mb4'Anggota BKB'))) STORED
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Dumping data for table `pengguna`
--

INSERT INTO `pengguna` (`id_pengguna`, `id_posyandu`, `nama`, `username`, `password_hash`, `role`) VALUES
(1, 1, 'Siti Aminah', 'siti_kader', '$2y$10$hashpasswordcontoh', 'Ketua Posyandu');

-- TABEL POSYANDU
CREATE TABLE `posyandu` (
  `id_posyandu` int NOT NULL,
  `nama_posyandu` varchar(100) NOT NULL,
  `dusun` varchar(50) DEFAULT NULL,
  `desa` varchar(50) DEFAULT NULL,
  `kecamatan` varchar(50) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Dumping data for table `posyandu`
--

INSERT INTO `posyandu` (`id_posyandu`, `nama_posyandu`, `dusun`, `desa`, `kecamatan`) VALUES
(1, 'Posyandu Melati 1', 'Dusun Krajan', 'Sukamaju', 'Cikalong');

-- TABEL REKAPAN BULANAN
CREATE TABLE `rekap_bulanan` (
  `id_rekap` int NOT NULL,
  `id_posyandu` int NOT NULL,
  `id_pengguna` int NOT NULL,
  `bulan` tinyint NOT NULL,
  `tahun` smallint NOT NULL,
  `status_serah` enum('Belum','Diserahkan','Diterima') NOT NULL DEFAULT 'Belum',
  `jumlah_ditimbang` int NOT NULL DEFAULT '0',
  `jumlah_berisiko` int NOT NULL DEFAULT '0',
  `jumlah_stunting` int NOT NULL DEFAULT '0',
  `tgl_dihitung` datetime DEFAULT NULL
) ;

-- TABEL RUJUKAN
CREATE TABLE `rujukan` (
  `id_rujukan` int NOT NULL,
  `id_kunjungan` int NOT NULL,
  `tgl_rujukan` date NOT NULL,
  `puskesmas_tujuan` varchar(100) NOT NULL,
  `rekomendasi` varchar(255) DEFAULT NULL,
  `status_tindak_lanjut` enum('Dirujuk','Surat Terbit','Disampaikan ke Orang Tua','Selesai') NOT NULL DEFAULT 'Dirujuk'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
