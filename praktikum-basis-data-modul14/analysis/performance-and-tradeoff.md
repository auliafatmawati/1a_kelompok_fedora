# Performance and Trade-off SiPosTing

##  Gambaran Umum

Pengujian *performance and trade-off* dilakukan untuk mengetahui kemampuan DBMS dalam mengelola data pada proyek **SiPosTing (Sistem Informasi Posyandu dan Stunting)**.

SiPosTing menggunakan dua DBMS dengan fungsi yang berbeda:

- **MySQL 8.4.3** sebagai database utama untuk menyimpan dan mengelola data operasional posyandu.
- **TimescaleDB 2.32.1** sebagai database tambahan untuk menyimpan data pengukuran balita berdasarkan waktu dan melakukan analisis perkembangan.

Pengujian dilakukan untuk melihat performa pengolahan data, penggunaan indeks, serta kelebihan dan kekurangan dari masing-masing DBMS.

##  Pengujian Performance MySQL

Pengujian performa MySQL dilakukan dengan membandingkan proses pengambilan data sebelum dan sesudah optimasi.

Pengujian menggunakan data dari tabel `kunjungan`, `balita`, dan `jadwal_posyandu`.

### Hasil Pengujian MySQL

**Analisis:**

Optimasi dilakukan dengan membatasi kolom yang diambil dan menambahkan indeks pada kolom tanggal jadwal posyandu. Pemilihan kolom yang diperlukan dapat mengurangi jumlah data yang dibaca, sedangkan indeks membantu proses pencarian berdasarkan tanggal.

Namun, karena data pengujian masih berjumlah 8 kunjungan, perbedaan waktu eksekusi mungkin belum terlihat secara signifikan. Dampak optimasi akan lebih mudah diamati ketika jumlah data semakin besar.

##  Pengujian Performance TimescaleDB

TimescaleDB digunakan untuk mengelola data pengukuran balita yang memiliki keterkaitan dengan waktu. Data tersebut disimpan dalam hypertable bernama `kunjungan_ts`.

Pengujian dilakukan untuk melihat kemampuan TimescaleDB dalam mengambil riwayat pengukuran berdasarkan identitas balita dan waktu kunjungan.

###  Hasil Execution Plan

Berdasarkan hasil inspeksi *execution plan*, diperoleh informasi berikut:

| Parameter | Hasil |
|---|---|
| Node | Index Scan |
| Tabel | `_hyper_1_2_chunk` |
| Indeks | `idx_kunjungan_balita_waktu` |
| Chunk yang digunakan | 1 dari 2 chunk |
| Estimated Cost | 0.15 hingga 2.37 |
| Estimated Rows | 1 |
| Actual Rows | 1 |
| Actual Time | 0.157–0.231 ms |
| Shared Buffers | 3 hit, 1 dirtied |
| Planning Time | 2.082 ms |
| Execution Time | 0.388 ms |

**Analisis:**

Hasil tersebut menunjukkan bahwa TimescaleDB menggunakan indeks untuk mengambil data pengukuran balita. Penggunaan hypertable juga memungkinkan TimescaleDB membagi data berdasarkan waktu ke dalam beberapa chunk.

Pada pengujian ini, hanya 1 dari 2 chunk yang digunakan. Hal tersebut menunjukkan bahwa pemilihan data berdasarkan waktu dapat membantu DBMS menghindari pemeriksaan seluruh chunk.

Meskipun demikian, data yang digunakan masih sedikit sehingga hasil ini belum cukup untuk menyimpulkan bahwa TimescaleDB selalu lebih cepat daripada MySQL.

###  Contoh Pengolahan Data Riwayat Pengukuran

Berikut contoh hasil pengolahan riwayat berat badan balita:

| Tanggal Kunjungan | Nama Balita | Berat Badan (kg) | Perubahan (kg) |
|---|---|---:|---:|
| 19 Agustus 2026 | Bima Pratama | 6.80 | - |
| 16 September 2026 | Bima Pratama | 6.90 | +0.10 |
| 21 Oktober 2026 | Bima Pratama | 7.00 | +0.10 |
| 18 November 2026 | Bima Pratama | 7.20 | +0.20 |

Data tersebut dapat digunakan untuk melihat perubahan berat badan balita dari satu kunjungan ke kunjungan berikutnya.

###  Hasil Rata-Rata Berat Badan Bulanan

| Bulan | Rata-Rata Berat Badan (kg) | Jumlah Balita |
|---|---:|---:|
| Agustus 2026 | 7.35 | 2 |
| September 2026 | 7.50 | 2 |
| Oktober 2026 | 7.65 | 2 |
| November 2026 | 7.85 | 2 |

**Analisis:**

TimescaleDB dapat membantu pengolahan data berdasarkan periode waktu, seperti riwayat pengukuran dan rata-rata berat badan bulanan. Informasi tersebut dapat dimanfaatkan sebagai bahan pemantauan perkembangan balita.

Perlu diperhatikan bahwa rata-rata pada tabel merupakan hasil pengolahan data sampel, bukan kesimpulan mengenai kondisi kesehatan seluruh balita.

##  Estimasi Pertumbuhan Data

Seiring bertambahnya jumlah balita dan frekuensi kunjungan posyandu, jumlah data yang tersimpan juga akan meningkat.

Estimasi berikut menggunakan asumsi:

- Jumlah balita: 5.000 balita.
- Frekuensi kunjungan: 12 kali dalam satu tahun.
- Setiap kunjungan menghasilkan satu catatan pengukuran.

Perhitungan estimasi jumlah data:

| Keterangan | Jumlah |
|---|---:|
| Jumlah balita | 5.000 |
| Kunjungan per balita per tahun | 12 |
| Estimasi data kunjungan per tahun | 60.000 |
| Estimasi data kunjungan selama 5 tahun | 300.000 |

**Analisis:**

Dengan asumsi tersebut, SiPosTing dapat menghasilkan sekitar 60.000 catatan kunjungan setiap tahun. Jika data terus bertambah, diperlukan pengelolaan indeks dan penyimpanan yang tepat agar proses pencarian serta pengolahan data tetap berjalan dengan baik.

MySQL dapat digunakan untuk mengelola transaksi dan data operasional, sedangkan TimescaleDB dapat membantu pengolahan riwayat pengukuran dalam jumlah besar berdasarkan waktu.

##  Trade-off Penggunaan TimescaleDB

Trade-off merupakan pertimbangan antara keuntungan dan konsekuensi ketika memilih suatu teknologi.

Pada proyek SiPosTing, penggunaan TimescaleDB memberikan beberapa keuntungan, tetapi juga menambah kompleksitas pengelolaan database.

###  Kelebihan TimescaleDB

1. **Mendukung pengelolaan data berdasarkan waktu**

   TimescaleDB dirancang untuk mengelola data yang memiliki informasi waktu sehingga sesuai untuk menyimpan riwayat pengukuran balita.

2. **Menggunakan hypertable dan chunk**

   Data dibagi menjadi beberapa bagian berdasarkan waktu. Hal ini dapat membantu pengelolaan data yang terus bertambah.

3. **Mendukung analisis perkembangan balita**

   Riwayat berat badan dan tinggi badan dapat diolah berdasarkan tanggal, bulan, atau periode tertentu.

4. **Mendukung penggunaan indeks**

   Indeks berdasarkan identitas balita dan waktu kunjungan dapat membantu pencarian riwayat pengukuran.

5. **Tetap menggunakan dasar PostgreSQL**

   TimescaleDB tetap mendukung penggunaan SQL dan fitur PostgreSQL sehingga memudahkan pengolahan data relasional.

###  Kekurangan TimescaleDB

1. **Pengelolaan database menjadi lebih kompleks**

   Penggunaan dua DBMS membutuhkan pengaturan dan pemeliharaan database secara terpisah.

2. **Membutuhkan sinkronisasi data**

   Data yang diperlukan untuk analisis harus dipindahkan atau disinkronkan dari MySQL ke TimescaleDB.

3. **Membutuhkan pengaturan tambahan**

   Penggunaan hypertable, chunk, indeks, dan pengaturan waktu membutuhkan konfigurasi yang tepat.

4. **Pengelolaan backup menjadi lebih banyak**

   Karena menggunakan dua database, proses pencadangan dan pemulihan perlu dilakukan pada masing-masing DBMS.

5. **Tidak dapat melakukan JOIN langsung antar-DBMS**

   Data yang berada di MySQL dan TimescaleDB tidak dapat langsung digabungkan seperti tabel dalam satu database biasa. Diperlukan proses integrasi atau pemindahan data.

###  Tabel Perbandingan MySQL dan TimescaleDB

| Aspek | MySQL | TimescaleDB |
|---|---|---|
| Fungsi utama | Pengelolaan data operasional | Pengelolaan data berdasarkan waktu |
| Jenis database | Relasional | Time-series berbasis PostgreSQL |
| Transaksi | Mendukung ACID dengan InnoDB | Mendukung transaksi PostgreSQL |
| Pengelolaan data waktu | Mendukung tipe tanggal dan waktu | Memiliki fitur khusus time-series |
| Analisis riwayat | Dapat dilakukan menggunakan SQL | Mendukung pengolahan time-series |
| Indeks | Mendukung berbagai jenis indeks | Mendukung indeks PostgreSQL dan optimasi time-series |
| Kompleksitas | Relatif sederhana untuk kebutuhan utama proyek | Membutuhkan konfigurasi tambahan |
| Penggunaan pada SiPosTing | Database utama | Database pendukung analisis |


##  Trade-off dari Segi Pengelolaan Sistem

Penggunaan dua DBMS memberikan pembagian tugas yang lebih jelas. MySQL menangani penyimpanan data utama, sedangkan TimescaleDB membantu pengolahan data pengukuran berdasarkan waktu.

Namun, penggunaan dua DBMS juga menimbulkan beberapa pekerjaan tambahan, seperti:

- Menjaga kesesuaian data antara MySQL dan TimescaleDB.
- Mengatur proses pemindahan data.
- Melakukan backup pada kedua database.
- Mengatur hak akses pengguna.
- Memastikan data yang digunakan untuk analisis sesuai dengan data utama.

Oleh karena itu, TimescaleDB tidak menggantikan MySQL, tetapi digunakan sebagai database pendukung sesuai kebutuhan analisis.

##  Kesimpulan

Berdasarkan pengujian *performance and trade-off*, MySQL dan TimescaleDB memiliki fungsi serta keunggulan yang berbeda dalam mendukung proyek SiPosTing.

MySQL lebih sesuai digunakan sebagai database utama karena mampu mengelola data operasional, seperti data balita, pengguna, jadwal posyandu, kunjungan, dan rujukan. Sementara itu, TimescaleDB lebih sesuai digunakan untuk mengelola riwayat pengukuran balita yang memiliki keterkaitan dengan waktu serta mendukung analisis perkembangan secara berkala.

Penggunaan TimescaleDB memberikan keuntungan dalam pengolahan data time-series, tetapi juga menambah kompleksitas karena diperlukan proses sinkronisasi, backup, dan pengelolaan akses pada dua DBMS.

Dengan demikian, kombinasi MySQL dan TimescaleDB dapat mendukung kebutuhan SiPosTing, yaitu MySQL sebagai penyimpanan utama dan TimescaleDB sebagai pendukung analisis data perkembangan balita. Pengujian dengan jumlah data yang lebih besar tetap diperlukan untuk mengetahui perbandingan performa secara lebih akurat.
