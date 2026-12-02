# Data dan concurrency

Isi: [N+1 query](#n1-query) · [Transaction](#database-transaction) ·
[Race condition](#race-condition) · [Idempotency](#idempotency) ·
[Queue dan background job](#queue-dan-background-job)

Contoh kode memakai pseudo-code/SQL supaya berlaku di semua stack. Terjemahkan ke
fitur bawaan framework projek (Eloquent `with()`, Prisma `include`, Django
`select_related`/`prefetch_related`, GORM `Preload`, TypeORM `relations`, dan seterusnya).

## N+1 query

**Masalahnya.** Satu query mengambil N baris, lalu di dalam loop tiap baris memicu satu
query lagi untuk relasinya. Dengan 20 baris tidak terasa; dengan 2.000 baris halaman itu
menjalankan 2.001 query. Tidak muncul saat development karena datanya sedikit.

```
# Salah: 1 query order + 1 query per order
orders = Order.all()
for o in orders: print(o.customer.name)

# Benar: 2 query total
orders = Order.with("customer").all()
```

**Yang diperiksa**
- Setiap loop, `map`, serializer/resource, dan template yang mengakses relasi.
- Hitungan di dalam loop (`post.comments.count()`) - pakai agregat sekali jalan
  (`withCount`, `GROUP BY`, `annotate`).
- Resolver GraphQL - pakai dataloader/batching.
- Relasi bertingkat (`order.items.product`) - eager load sampai tingkat yang dipakai.

**Sekalian diperiksa**
- Endpoint daftar tanpa pagination akan memuat seluruh tabel. Beri pagination dan batas
  maksimum `limit`.
- `SELECT *` pada tabel dengan kolom besar (teks panjang, JSON, blob) - ambil kolom yang
  dipakai saja.
- Kolom yang dipakai di `WHERE`, `ORDER BY`, dan foreign key butuh index. Tambahkan di
  migration yang sama dengan fiturnya.
- Jangan sebaliknya: eager load semua relasi "untuk jaga-jaga" membuang memori. Muat yang
  memang dipakai.

## Database transaction

**Masalahnya.** Satu aksi bisnis menulis ke beberapa tempat (buat order, kurangi stok,
catat pembayaran). Kalau langkah kedua gagal dan tidak ada transaction, langkah pertama
tertinggal: order ada, stok tidak berkurang. Data seperti ini sulit dilacak dan
diperbaiki.

```
transaction:
    order = create_order(...)
    decrement_stock(...)
    create_payment_record(...)
# semua berhasil, atau tidak ada yang tersimpan
```

**Aturan praktis**
- Satu aksi bisnis = satu transaction. Buat sependek mungkin.
- Jangan memanggil HTTP/API luar, mengirim email, atau menunggu hal lambat di dalam
  transaction - koneksi dan lock tertahan selama itu.
- Side effect yang tidak bisa di-rollback (email, notifikasi, dispatch job, panggil
  payment gateway) dijalankan **setelah commit**. Kalau dijalankan di dalam lalu
  transaction rollback, email sudah telanjur terkirim untuk order yang tidak ada; job
  bisa jalan sebelum datanya ter-commit dan tidak menemukan barisnya. Pakai hook
  after-commit milik framework kalau ada.
- Jangan menelan exception di dalam transaction tanpa melempar ulang; transaction akan
  ter-commit dalam keadaan setengah jadi.
- Kalau mengunci beberapa baris, kunci selalu dalam urutan yang sama (misalnya urut id)
  supaya tidak deadlock. Siapkan retry untuk error deadlock/serialization.

## Race condition

**Masalahnya.** Pola "baca dulu, putuskan, lalu tulis" tidak aman kalau dua request
menjalankannya bersamaan: keduanya membaca stok = 1, keduanya memutuskan boleh, keduanya
menulis. Hasilnya stok minus, saldo terpakai dua kali, kupon sekali-pakai terpakai dua
kali, username dobel.

```
# Salah: check-then-act
if product.stock >= qty:
    product.stock -= qty
    product.save()

# Benar (pilihan 1): update atomik, biarkan database yang memutuskan
rows = UPDATE products SET stock = stock - :qty
       WHERE id = :id AND stock >= :qty
if rows == 0: raise OutOfStock

# Benar (pilihan 2): kunci barisnya di dalam transaction
transaction:
    product = SELECT ... FROM products WHERE id = :id FOR UPDATE
    if product.stock < qty: raise OutOfStock
    update stock
```

**Pilih dari yang paling sederhana**
1. **Unique constraint** untuk "tidak boleh ada dua" (email, username, satu review per
   user per produk, satu klaim kupon per user). Cek `if exists` di aplikasi saja tidak
   cukup; constraint di database yang menjamin. Tangkap error duplikatnya dan balas
   dengan pesan yang wajar.
2. **Update atomik** untuk counter, stok, saldo, kuota.
3. **Row lock** (`SELECT ... FOR UPDATE`) kalau keputusannya butuh logika yang tidak
   muat di satu query.
4. **Optimistic lock** (kolom `version`) untuk data yang diedit orang lewat form dan
   jarang bentrok.
5. **Distributed lock** (Redis, advisory lock) hanya kalau yang dijaga ada di luar
   database, dan beri masa berlaku supaya tidak terkunci selamanya.

**Tempat yang sering terlewat:** `firstOrCreate`/`get_or_create` tanpa unique
constraint, generator nomor urut (nomor invoice), pengecekan kuota/limit, job terjadwal
yang bisa berjalan di dua server sekaligus, dan cache yang diisi ulang berbarengan.

## Idempotency

**Masalahnya.** Request yang sama bisa sampai lebih dari sekali: user klik dua kali,
aplikasi mobile retry karena timeout, payment gateway mengirim ulang webhook, queue
menjalankan ulang job. Operasi yang idempotent menghasilkan keadaan akhir yang sama
berapa kali pun dijalankan.

**Untuk endpoint yang membuat sesuatu / memindahkan uang**
- Terima `Idempotency-Key` dari klien (header), simpan bersama hasilnya, beri unique
  constraint pada key itu (per user).
- Request kedua dengan key yang sama mengembalikan hasil yang pertama, tidak memproses
  ulang.
- Pengecekan dan penyimpanan key harus atomik (insert dulu, andalkan unique constraint)
  - kalau "cek dulu baru insert", dua request bersamaan tetap lolos dua-duanya.

**Untuk webhook**
- Verifikasi signature dulu.
- Simpan event id dari pengirim dengan unique constraint; kalau sudah ada, balas sukses
  dan berhenti.
- Tulis handler sebagai transisi status ("ubah ke `paid` hanya jika masih `pending`"),
  bukan sebagai penambahan buta ("tambah saldo").

**Untuk job:** anggap setiap job bisa jalan dua kali (lihat bagian berikut).

Tombol submit yang di-disable setelah diklik itu bagus untuk pengalaman pakai, tetapi
bukan pengaman - penjaminnya harus di server.

## Queue dan background job

**Kapan dipindah ke queue.** Pekerjaan yang lambat atau bergantung pada layanan luar dan
tidak dibutuhkan user untuk melihat responsnya: kirim email/WhatsApp/notifikasi,
generate PDF/laporan, proses gambar/video, impor/ekspor data besar, sinkronisasi ke
sistem lain, memanggil API pihak ketiga yang lambat.

**Aturan praktis**
- **Dispatch setelah commit.** Job yang di-dispatch di dalam transaction bisa dijalankan
  worker sebelum datanya ter-commit.
- **Kirim id, bukan objek.** Job mengambil ulang data terbaru saat berjalan, dan
  memeriksa apakah masih relevan (order sudah dibatalkan?).
- **Job harus idempotent.** Queue umumnya menjamin "minimal sekali", bukan "tepat
  sekali". Periksa status sebelum bertindak, atau catat tanda sudah-diproses.
- **Retry dengan backoff dan batas percobaan.** Bedakan error sementara (timeout, 429,
  503 - layak diulang) dari error permanen (data tidak valid - jangan diulang). Job yang
  gagal total masuk ke failed-job/dead-letter supaya bisa diperiksa, jangan hilang diam-diam.
- **Timeout** pada job dan pada setiap panggilan HTTP di dalamnya.
- **Pecah pekerjaan besar** (impor 100.000 baris) menjadi batch, supaya satu kegagalan
  tidak mengulang semuanya.
- **Job terjadwal** yang tidak boleh tumpang tindih perlu pengunci (overlap lock).
- Hormati rate limit layanan luar - batasi laju job yang memanggilnya.

Kalau projek belum punya queue worker, jangan memasangnya diam-diam. Kerjakan secara
sinkron dengan timeout yang wajar, lalu catat di laporan bahwa ini kandidat queue.
