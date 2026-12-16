# Lembar Kerja Praktikum — Modul 15

**Dari Proses Bisnis ke Rancangan Basis Data dan Pembuktian CRUD**
Kelompok Fedora · Proyek SiPosTing (Aplikasi Posyandu Pendeteksi Stunting Dini)
---

## A. Identitas Proyek Kelompok

| Komponen | Keterangan |
|---|---|
| **Nama kelompok** | Kelompok Fedora |
| **Anggota (NIM & Nama)** | 264311001 — Adhinia Alkurratu Ainni<br/>264311006 — Aulia Fatmawati<br/>264311024 — Ngazimatul Khusna |
| **Objek & proses bisnis** | SiPosTing — Sistem Informasi Posyandu dan Stunting: pendaftaran balita, penjadwalan kegiatan, penimbangan dan pengukuran (kunjungan), rujukan, rekap bulanan, dan notifikasi |
| **DBMS sumber** | MySQL |
| **DBMS tujuan migrasi** | TimescaleDB 2.32.1 (PostgreSQL 16) pada Docker, diakses melalui DBeaver |
| **Repositori Git** | https://github.com/auliafatmawati/1a_kelompok_fedora |

---

## Pre-Test

**1. Mengapa perancangan struktur basis data harus berangkat dari proses bisnis?**

Struktur basis data adalah wadah bagi data yang dihasilkan proses bisnis. Tanpa memahami alurnya, tabel dan relasi tidak mencerminkan kebutuhan organisasi, sehingga data tidak lengkap, berulang, atau tidak dapat dihubungkan. Pada SiPosTing, kunjungan hanya bermakna jika terhubung dengan balita dan jadwal, sehingga relasi tersebut dirancang sebagai foreign key.

**2. Bagaimana memastikan struktur data di DBMS tujuan selaras dengan kebutuhan organisasi?**

Dengan memetakan setiap proses bisnis ke struktur tujuan, menjaga kunci dan relasi, menyesuaikan tipe data (ENUM menjadi TEXT dengan CHECK, DATE dan TIME menjadi TIMESTAMPTZ), serta memvalidasi hasil migrasi lewat perbandingan jumlah baris dan agregat antara sumber dan target.

**3. Operasi dasar apa yang wajib dibuktikan?**

Empat operasi CRUD: `SELECT`, `INSERT`, `UPDATE`, dan `DELETE`.

---

## B. Pemetaan Proses Bisnis ke Struktur Database

| No | Proses bisnis utama | Tabel di MySQL | Struktur / koleksi di DBMS tujuan |
|:--:|---|---|---|
| 1 | Pendaftaran posyandu, pengguna, dan balita | `posyandu`, `pengguna`, `balita` | Tabel referensi `posyandu`, `pengguna`, `balita` (salinan tanpa kolom sensitif). MySQL tetap menjadi database utama |
| 2 | Penjadwalan kegiatan posyandu | `jadwal_posyandu` | Tabel referensi `jadwal_posyandu` |
| 3 | Penimbangan dan pengukuran balita (kunjungan) | `kunjungan` (tetap sebagai sumber kebenaran) | Hypertable `kunjungan_ts`: partisi `waktu_kunjungan`, chunk 3 bulan; indeks (`id_balita`, `waktu_kunjungan DESC`); kolom `detail_pemeriksaan` JSONB |
| 4 | Rujukan dan tindak lanjut ke puskesmas | `rujukan` | Tidak dimigrasi (tetap di MySQL) |
| 5 | Rekap bulanan dan notifikasi orang tua | `rekap_bulanan`, `notifikasi` | Tidak dimigrasi. Rata-rata dan tren bulanan dapat dihitung dari `kunjungan_ts` dengan `time_bucket` |

### Ringkasan rancangan

- **MySQL:** 8 tabel InnoDB, 11 foreign key.
- **Aksi hapus:** `RESTRICT` untuk data induk yang masih dipakai; `CASCADE` pada `rujukan` dan `notifikasi`.
- **TimescaleDB:** `kunjungan_ts` sebagai hypertable dengan PK komposit (`id_kunjungan`, `waktu_kunjungan`).

### Verifikasi data

| Sumber | Hasil |
|---|---|
| MySQL | `posyandu` 1 · `pengguna` 1 · `balita` 2 · `jadwal_posyandu` 4 · `kunjungan` 8 · `rujukan` 0 · `rekap_bulanan` 0 · `notifikasi` 0 |
| TimescaleDB | `kunjungan_ts` 8 baris, `2026-08-19 08:00 +07` s.d. `2026-11-18 08:00 +07` |

Jumlah `kunjungan` di MySQL (8) sama dengan `kunjungan_ts` di TimescaleDB (8).

---

## C. Bukti Unjuk Kerja CRUD pada DBMS Tujuan

### C.1 SELECT

```sql
SELECT id_kunjungan, waktu_kunjungan,
       berat_badan, tinggi_badan, status_gizi
FROM kunjungan_ts
WHERE id_balita = 1
  AND waktu_kunjungan >= '2026-08-01'
  AND waktu_kunjungan <  '2026-12-01'
ORDER BY waktu_kunjungan;
```

**Hasil:** menampilkan riwayat pengukuran balita 1 pada rentang Agustus–November 2026 tanpa mengubah data.

### C.2 INSERT

```sql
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
-- idem untuk id_kunjungan 9002
```

**Hasil:** dua baris uji (9001 dan 9002) bertambah; jumlah baris `kunjungan_ts` bertambah 2.

### C.3 UPDATE

```sql
UPDATE kunjungan_ts
SET berat_badan = 7.55,
    status_gizi = 'Gizi Baik',
    detail_pemeriksaan = jsonb_set(COALESCE(detail_pemeriksaan, '{}'::jsonb),
                                   '{catatan}', '"koreksi penimbangan"')
WHERE id_kunjungan = 9001
RETURNING id_kunjungan, berat_badan, status_gizi, detail_pemeriksaan;
```

**Hasil:** baris 9001 berubah (`berat_badan = 7.55`, catatan JSONB diperbarui); baris lain tidak berubah.

### C.4 DELETE

```sql
DELETE FROM kunjungan_ts
WHERE id_kunjungan >= 9000
RETURNING id_kunjungan;

-- Verifikasi
SELECT COUNT(*) AS sisa_data_uji FROM kunjungan_ts WHERE id_kunjungan >= 9000;
SELECT COUNT(*) AS total_kunjungan_ts FROM kunjungan_ts;
```

**Hasil:** baris uji 9001 dan 9002 terhapus; `sisa_data_uji` = 0 dan jumlah baris kembali seperti semula.

### Rekap bukti

| Operasi | Kondisi setelah eksekusi | Status |
|---|---|:--:|
| `SELECT` | Riwayat balita 1 tampil, data tidak berubah | ✅ |
| `INSERT` | +2 baris (9001, 9002) | ✅ |
| `UPDATE` | Hanya baris 9001 berubah | ✅ |
| `DELETE` | Data uji hilang, total baris kembali semula | ✅ |

---

## Post-Test

**1. Jelaskan keterkaitan antara proses bisnis organisasi yang Anda pilih dengan struktur database yang dibuat!**

Setiap tahap proses posyandu memiliki wadah data:

| Tahap proses | Wadah data |
|---|---|
| Pendaftaran | `posyandu`, `pengguna`, `balita` |
| Penjadwalan | `jadwal_posyandu` |
| Penimbangan | `kunjungan` (menghubungkan balita, jadwal, dan petugas pencatat) |
| Tindak lanjut | `rujukan` |
| Pelaporan | `rekap_bulanan` |
| Pemberitahuan orang tua | `notifikasi` |

Urutan proses tercermin pada foreign key (misalnya kunjungan memerlukan balita dan jadwal yang sudah ada) dan pada batasan keunikan seperti satu balita hanya sekali per jadwal.

**2. Apa perbedaan cara menjalankan `SELECT`, `INSERT`, `UPDATE`, dan `DELETE` antara MySQL dan DBMS tujuan kelompok Anda?**

Keempat perintah tetap berbentuk SQL, tetapi ada perbedaan praktis:

| Aspek | MySQL | TimescaleDB |
|---|---|---|
| Tabel | Tabel biasa | Hypertable; filter waktu memangkas chunk |
| Primary key | `id_kunjungan` | Harus memuat kolom waktu: (`id_kunjungan`, `waktu_kunjungan`) |
| Waktu | `DATE` dan `TIME` terpisah | `TIMESTAMPTZ`; nilai perlu menyertakan zona waktu |
| ID | `AUTO_INCREMENT` | Diisi dari sumber |
| Data semi-terstruktur | — | `JSONB` dengan fungsi seperti `jsonb_set` |
| Agregasi per periode | `GROUP BY` biasa | `time_bucket` |
| `RETURNING` | Tidak ada | Didukung pada `INSERT`, `UPDATE`, `DELETE` |
| `status_gizi` | `ENUM` | `TEXT` dengan `CHECK` |

**3. Kendala apa yang muncul saat mengimplementasikan rancangan ke DBMS tujuan dan bagaimana kelompok menyelesaikannya?**

| Kendala | Solusi |
|---|---|
| PK hypertable harus memuat kolom waktu | Dibuat PK komposit |
| ENUM dan pemisahan tanggal/jam di MySQL | Disesuaikan menjadi `TEXT` dengan `CHECK` dan satu kolom `TIMESTAMPTZ` |
| FK mengharuskan tabel referensi ikut disalin | Disalin tanpa kolom sensitif |
| Tidak ada JOIN lintas DBMS | Data transaksional (`rujukan`, `rekap_bulanan`, `notifikasi`) dipertahankan di MySQL |
| Data uji CRUD harus mudah dibersihkan | `id_kunjungan` uji dimulai dari 9001 |

---

## Kesimpulan

1. Rancangan basis data SiPosTing berangkat dari proses bisnis posyandu dan terwujud pada 8 tabel MySQL dengan 11 foreign key serta pada hypertable `kunjungan_ts` di TimescaleDB.
2. Database pada MySQL dan DBMS tujuan dapat dibangun ulang dengan bersih dari skrip DDL, dan hasil migrasi dapat divalidasi terhadap sumbernya.
3. Operasi `SELECT`, `INSERT`, `UPDATE`, dan `DELETE` terbukti dapat dijalankan pada TimescaleDB menggunakan data uji terkontrol, dengan kemampuan tambahan seperti `time_bucket`, JSONB, dan `RETURNING`.
