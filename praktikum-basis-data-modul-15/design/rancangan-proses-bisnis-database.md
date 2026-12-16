# Rancangan Basis Data Berbasis Proses Bisnis

**Proyek:** Sistem Informasi Posyandu dan Stunting (SiPosTing) — database `posyandu_stunting1`
**Kelompok:** Kelompok Fedora

---

## 1. Alur Proses Bisnis Organisasi

- **Pendaftaran & Manajemen Master Data:** Pengguna (Ketua Posyandu, Anggota BKB, Kader, atau Petugas Puskesmas) terdaftar pada satu posyandu (`posyandu`, `pengguna`). Kader mendaftarkan balita beserta data orang tuanya (`balita`).
- **Penjadwalan Kegiatan:** Posyandu menetapkan jadwal kegiatan penimbangan (`jadwal_posyandu`). Satu posyandu hanya memiliki satu jadwal per tanggal.
- **Penimbangan & Pengukuran (Kunjungan):** Pada hari kegiatan, setiap balita yang hadir ditimbang dan diukur. Terbentuk satu kunjungan yang memuat berat badan, tinggi badan, lingkar kepala, pemberian vitamin A dan obat cacing, serta status gizi (`kunjungan`). Satu balita hanya tercatat sekali per jadwal.
- **Rujukan & Tindak Lanjut:** Kunjungan dengan hasil *Berisiko Stunting* atau *Stunting* ditindaklanjuti dengan rujukan ke puskesmas beserta status tindak lanjutnya (`rujukan`).
- **Rekap Bulanan & Notifikasi:** Hasil kegiatan direkap setiap bulan (`rekap_bulanan`), dan orang tua menerima notifikasi jadwal serta hasil melalui WhatsApp atau Push (`notifikasi`).

---

## 2. Pemetaan Proses Bisnis ke Struktur Database

| No. | Proses Bisnis Utama | Tabel di MySQL (Jika Tetap) | Struktur / Koleksi di DBMS Tujuan (TimescaleDB) |
|:--:|---|---|---|
| 1 | Pendaftaran posyandu, pengguna, dan balita | `posyandu`, `pengguna`, `balita` tetap di MySQL sebagai database utama. | Tabel referensi `posyandu`, `pengguna`, `balita` (salinan tanpa kolom sensitif: `password_hash`, `username`, NIK, nama dan kontak orang tua) agar foreign key tetap terjaga. |
| 2 | Penjadwalan kegiatan posyandu | `jadwal_posyandu` tetap di MySQL. | Tabel referensi `jadwal_posyandu`. |
| 3 | Penimbangan dan pengukuran balita (kunjungan) | `kunjungan` tetap sebagai sumber kebenaran. | Hypertable `kunjungan_ts` di database tujuan (partisi `waktu_kunjungan`, chunk 3 bulan; PK komposit `id_kunjungan, waktu_kunjungan`; indeks `id_balita, waktu_kunjungan DESC`; kolom tambahan `detail_pemeriksaan` JSONB). |
| 4 | Rujukan dan tindak lanjut ke puskesmas | `rujukan` tetap di MySQL karena bergantung pada `kunjungan` dengan `ON DELETE CASCADE`. | Tidak dimigrasikan (tetap di MySQL). |
| 5 | Rekap bulanan dan notifikasi orang tua | `rekap_bulanan`, `notifikasi` tetap di MySQL. | Tidak dimigrasikan. Rata-rata dan tren bulanan dapat dihitung dari `kunjungan_ts` dengan `time_bucket`. |

---

## 3. Relasi Antar Entitas

- `posyandu` (1) → (N) `pengguna` melalui `id_posyandu`
- `posyandu` (1) → (N) `balita` melalui `id_posyandu`
- `posyandu` (1) → (N) `jadwal_posyandu` melalui `id_posyandu`
- `posyandu` (1) → (N) `rekap_bulanan` melalui `id_posyandu`
- `pengguna` (1) → (N) `balita` melalui `id_pengguna`
- `pengguna` (1) → (N) `kunjungan` melalui `id_pengguna`
- `pengguna` (1) → (N) `rekap_bulanan` melalui `id_pengguna`
- `balita` (1) → (N) `kunjungan` melalui `id_balita`
- `balita` (1) → (N) `notifikasi` melalui `id_balita`
- `jadwal_posyandu` (1) → (N) `kunjungan` melalui `id_jadwal`
- `kunjungan` (1) → (0..1) `rujukan` melalui `id_kunjungan` (UNIQUE)

Seluruhnya 11 foreign key. `rujukan` dan `notifikasi` memakai `ON DELETE CASCADE`; sisanya `ON DELETE RESTRICT`.
