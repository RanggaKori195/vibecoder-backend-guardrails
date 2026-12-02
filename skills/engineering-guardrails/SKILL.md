---
name: engineering-guardrails
description: Checklist senior engineer yang dipakai setiap kali menulis atau mengubah kode aplikasi - N+1 query, database transaction, race condition, idempotency, queue/background job, API rate limit, CSRF, authorization, validasi input, helper class, dan refactoring. Gunakan skill ini setiap kali membuat projek baru, menambah fitur, membuat endpoint/API, controller, service, model, migration, query database, form, webhook, pembayaran, job/queue, atau saat diminta review dan refactor kode - walaupun user hanya menyebut fiturnya ("bikinin fitur checkout", "buat CRUD produk", "tambah endpoint login") dan sama sekali tidak menyebut performa, keamanan, atau kualitas kode. Use for any backend, full-stack, or API coding task in any language or framework.
---

# Engineering Guardrails

User yang memakai skill ini biasanya hanya menyebut fitur yang dia mau ("bikinin fitur
checkout"). Dia tidak akan menyebut N+1, race condition, atau idempotency - bukan karena
tidak penting, tetapi karena itu memang tugas engineer untuk memikirkannya. Skill ini
membuat hal-hal itu ikut terpikir tanpa harus diminta.

Tujuannya kode yang tetap benar ketika dipakai banyak user sekaligus, ketika request
terkirim dua kali, dan ketika datanya sudah ribuan baris - bukan hanya benar saat dicoba
sekali di laptop.

## Alur kerja

1. **Petakan dulu apa yang disentuh.** Sebelum menulis kode, lihat tabel di bawah dan
   tentukan baris mana yang relevan untuk tugas ini. Ikuti stack, pola, dan helper yang
   sudah ada di projek - baca dulu kode sekitarnya sebelum menambah pola baru.
2. **Terapkan saat menulis, bukan sesudahnya.** Eager loading, transaction, dan
   idempotency key jauh lebih murah dipasang dari awal daripada ditambal belakangan.
3. **Baca ulang sebagai reviewer.** Setelah selesai, baca diff sekali lagi dengan
   pertanyaan di tabel. Di sinilah kebanyakan masalah tertangkap.
4. **Laporkan singkat.** Tutup jawaban dengan bagian "Catatan engineering" (format di
   bawah) supaya user tahu apa yang sudah dijaga dan apa yang sengaja belum.

## Tabel pemeriksaan

| Kalau kode ini...                                         | Tanyakan                                                                 | Default yang dipakai                                                              | Detail |
|-----------------------------------------------------------|--------------------------------------------------------------------------|-----------------------------------------------------------------------------------|--------|
| mengambil daftar data lalu mengakses relasinya            | Berapa query yang jalan kalau datanya 1.000 baris?                       | Eager load / join / batch `WHERE IN`; pagination; pilih kolom yang perlu saja     | `references/data-and-concurrency.md` |
| menulis ke lebih dari satu tabel/baris dalam satu aksi    | Kalau langkah ke-2 gagal, apakah langkah ke-1 tertinggal setengah jadi?  | Bungkus dalam satu database transaction; side effect eksternal setelah commit     | `references/data-and-concurrency.md` |
| membaca nilai lalu menulis berdasarkan nilai itu          | Apa jadinya kalau dua request menjalankan ini di waktu yang sama?        | Update atomik (`SET stok = stok - 1 WHERE stok >= 1`), row lock, atau unique constraint | `references/data-and-concurrency.md` |
| membuat sesuatu yang tidak boleh dobel (order, bayar, kirim) | Apa jadinya kalau request ini terkirim dua kali (double click, retry)? | Idempotency key + unique constraint; webhook dicek berdasarkan event id           | `references/data-and-concurrency.md` |
| melakukan pekerjaan lambat atau memanggil layanan luar    | Haruskah user menunggu ini? Kalau gagal di tengah, bisa diulang aman?    | Pindah ke queue/job; job idempotent; retry dengan backoff; dispatch setelah commit | `references/data-and-concurrency.md` |
| membuka endpoint ke publik atau ke user login             | Apa yang terjadi kalau endpoint ini dipanggil 1.000x per menit?          | Rate limit, lebih ketat untuk login/OTP/reset password/endpoint mahal             | `references/security.md` |
| mengubah data lewat browser dengan sesi cookie            | Bisakah situs lain memicu request ini atas nama user?                    | CSRF token bawaan framework; cookie `SameSite`; jangan ubah data lewat GET        | `references/security.md` |
| mengakses data milik user tertentu                        | Sudah login belum cukup - apakah user ini berhak atas data INI?          | Cek kepemilikan/role di server pada setiap akses, bukan hanya sembunyikan tombol  | `references/security.md` |
| menerima input dari luar                                  | Apa jadinya kalau isinya kosong, kepanjangan, atau sengaja jahat?        | Validasi di server; query berparameter; escape output; batasi ukuran upload       | `references/security.md` |
| mengulang logika yang sama di beberapa tempat             | Kalau aturan ini berubah, berapa tempat yang harus diedit?               | Ekstrak ke helper/service bernama jelas - setelah muncul 2-3 kali, bukan sebelumnya | `references/code-quality.md` |
| menyentuh kode lama yang berantakan                       | Bisa dirapikan tanpa mengubah perilaku dan tanpa melebar dari tugas?     | Refactor kecil di area yang disentuh; refactor besar diusulkan dulu, jangan diam-diam | `references/code-quality.md` |

Baca file referensi hanya untuk baris yang relevan dengan tugas. Di sana ada penjelasan
kenapa, contoh kode salah vs benar, dan jebakan yang sering terlewat.

## Proporsional, bukan paranoid

Checklist ini alat berpikir, bukan daftar fitur wajib. Memasang queue, Redis lock, dan
rate limiter di script sekali pakai atau prototype satu halaman sama salahnya dengan
melupakan transaction di fitur pembayaran - dua-duanya tanda tidak berpikir.

Cara menimbangnya:

- **Wajib dibenahi sekarang** kalau menyangkut uang, stok, saldo, kuota, data pribadi,
  autentikasi, atau data yang sulit diperbaiki setelah rusak. Di area ini race condition
  dan dobel proses bukan kasus langka; pasti terjadi begitu ada user sungguhan.
- **Dibenahi sekarang kalau murah.** Eager loading, validasi input, pagination, dan cek
  kepemilikan hampir tidak menambah kerumitan, jadi kerjakan saja.
- **Cukup dicatat** kalau butuh infrastruktur baru (queue worker, Redis, layanan
  eksternal) yang belum ada di projek. Jangan menambah dependensi besar tanpa bilang -
  sebutkan di catatan, jelaskan risikonya, biarkan user memutuskan.

Kalau ragu apakah sesuatu berlebihan, pilih solusi paling sederhana yang tetap benar:
unique constraint di database sering mengalahkan distributed lock; update atomik satu
query sering mengalahkan lock manual.

## Format laporan

Tutup setiap tugas coding dengan bagian ini. Singkat saja - hanya poin yang benar-benar
relevan dengan tugasnya, tanpa mengulang seluruh checklist.

```
## Catatan engineering
**Sudah dijaga**
- <hal> - <apa yang dilakukan, di file mana>

**Sengaja belum / perlu keputusan**
- <hal> - <risikonya dan apa yang dibutuhkan untuk membenahinya>
```

Contoh:

```
## Catatan engineering
**Sudah dijaga**
- N+1 - daftar order memuat `items` dan `customer` sekaligus (OrderController@index)
- Race condition stok - pengurangan stok pakai update atomik di dalam transaction
- Idempotency - checkout menerima `Idempotency-Key`, ada unique index di `orders.idempotency_key`

**Sengaja belum / perlu keputusan**
- Email konfirmasi masih dikirim langsung saat request, karena projek belum punya queue
  worker. Kalau layanan email lambat, checkout ikut lambat. Mau saya pasangkan queue?
```

Kalau tugasnya memang tidak menyentuh satu pun baris tabel (misalnya ganti teks atau
warna tombol), tidak perlu bagian ini.

## Saat diminta review atau refactor

Pakai tabel yang sama sebagai daftar periksa, urutkan temuan dari yang paling berbahaya
(data rusak, celah keamanan) ke yang paling ringan (kerapian), dan untuk tiap temuan
sebutkan file serta barisnya, skenario gagalnya secara konkret, dan perbaikannya.
