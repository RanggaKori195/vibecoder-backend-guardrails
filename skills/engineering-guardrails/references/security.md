# Keamanan

Isi: [Rate limit](#api-rate-limit) · [CSRF](#csrf) · [Authorization](#authorization) ·
[Validasi input dan injection](#validasi-input-dan-injection) ·
[Secret dan data sensitif](#secret-dan-data-sensitif)

Prinsip umum: pakai mekanisme bawaan framework sebelum menulis sendiri. Middleware CSRF,
rate limiter, query builder, dan hashing password bawaan sudah diuji jauh lebih banyak
daripada versi buatan sendiri.

## API rate limit

**Masalahnya.** Endpoint tanpa batas bisa dipakai untuk menebak password, membanjiri
OTP/SMS (yang berbiaya), menyedot data, atau sekadar membuat server tumbang - baik oleh
penyerang maupun oleh klien yang salah tulis loop.

**Yang diberi batas, dari yang paling penting**
1. Login, registrasi, OTP, reset password, verifikasi kode - batas ketat, per IP **dan**
   per akun/nomor tujuan (batas per IP saja mudah diakali dengan banyak IP; batas per
   akun saja bisa dipakai mengunci akun orang lain, jadi kombinasikan).
2. Endpoint yang mahal atau berbiaya: kirim SMS/email, panggil AI/API berbayar, ekspor,
   upload, pencarian berat.
3. Endpoint tulis lainnya, lalu batas umum untuk seluruh API.

**Aturan praktis**
- Kunci batas: user id kalau sudah login, IP kalau belum. Di belakang proxy/load
  balancer, pastikan IP klien diambil dengan benar (konfigurasi trusted proxy), jangan
  percaya begitu saja header `X-Forwarded-For` kiriman klien.
- Balas `429 Too Many Requests` dengan header `Retry-After`.
- Kalau aplikasi berjalan di lebih dari satu instance, penghitungnya harus di tempat
  bersama (Redis/database), bukan di memori proses.
- Sisi sebaliknya: saat **memanggil** API orang lain, hormati batas mereka - tangani 429
  dengan backoff, jangan retry tanpa jeda.

## CSRF

**Masalahnya.** Kalau autentikasi memakai cookie, browser mengirim cookie itu otomatis
ke domain aplikasi - termasuk saat request dipicu dari situs lain. Halaman jahat bisa
membuat browser korban mengirim "ubah email" atau "transfer" tanpa korban sadar.

**Kapan relevan**
- **Relevan:** aplikasi dengan sesi/cookie (form server-rendered, SPA yang login via
  cookie).
- **Tidak relevan:** API murni yang autentikasinya lewat header `Authorization: Bearer`
  dan tidak membaca cookie - browser tidak menambahkan header itu otomatis. Jangan
  memasang CSRF token di sini, dan jangan pula mematikan proteksi CSRF global hanya
  karena satu endpoint API bermasalah; kecualikan rute itu saja.

**Aturan praktis**
- Aktifkan middleware CSRF bawaan framework; sertakan token di setiap form dan request
  AJAX yang mengubah data.
- GET tidak boleh mengubah data. Link "hapus" atau "logout" lewat GET bisa dipicu dengan
  tag gambar.
- Set cookie sesi: `SameSite=Lax` (atau `Strict`), `HttpOnly`, `Secure`.
- Webhook dari pihak ketiga dikecualikan dari CSRF, dan sebagai gantinya **wajib**
  verifikasi signature.
- CORS bukan pengganti CSRF. Jangan memakai `Access-Control-Allow-Origin: *` bersamaan
  dengan credentials; daftar origin yang diizinkan harus eksplisit.

## Authorization

**Masalahnya.** Ini celah paling sering di aplikasi buatan AI: endpoint memeriksa bahwa
user sudah login, tetapi tidak memeriksa bahwa data yang diminta miliknya. Mengganti
`/orders/123` menjadi `/orders/124` langsung menampilkan order orang lain.

```
# Salah: siapa pun yang login bisa mengambil order mana pun
order = Order.find(id)

# Benar: dibatasi ke pemiliknya
order = Order.where(id=id, user_id=current_user.id).first_or_404()
```

**Aturan praktis**
- Setiap akses ke data berdasarkan id dari klien harus melewati cek kepemilikan atau
  role, di server. Menyembunyikan tombol di tampilan bukan pengamanan.
- Jangan percaya `user_id`, `role`, `price`, `total`, atau `is_admin` dari body request.
  Ambil identitas dari sesi/token; hitung harga dan total di server.
- Mass assignment: tentukan kolom mana yang boleh diisi dari request (allowlist), supaya
  klien tidak bisa menyelipkan `is_admin=true`.
- Rute admin dilindungi di tingkat middleware/grup rute, bukan satu per satu.
- Aplikasi multi-tenant: setiap query dibatasi tenant/organisasi yang aktif.
- Pakai policy/guard bawaan framework supaya aturannya terpusat.

## Validasi input dan injection

- **Validasi di server** untuk semua input (body, query string, header, file) - tipe,
  panjang, format, rentang nilai. Validasi di frontend hanya untuk kenyamanan.
- **SQL injection:** pakai query berparameter / query builder. Jangan menyambung string
  input ke SQL - termasuk untuk nama kolom di `ORDER BY`; cocokkan dengan daftar kolom
  yang diizinkan.
- **XSS:** biarkan template engine meng-escape output. Hindari mencetak HTML mentah dari
  input user; kalau memang perlu (rich text), bersihkan dengan sanitizer.
- **Upload file:** batasi ukuran dan jenis (periksa isi, bukan hanya ekstensi), beri
  nama acak, simpan di luar direktori yang bisa dieksekusi, dan periksa hak akses saat
  diunduh.
- **Batas ukuran:** batasi panjang string, ukuran body, jumlah elemen array, dan nilai
  maksimum `limit` pagination.
- **Redirect dan fetch URL dari input:** cocokkan dengan allowlist supaya tidak menjadi
  open redirect atau SSRF.
- **Pesan error:** jangan menampilkan stack trace atau query ke user. Pada login/reset
  password, pesan jangan membocorkan apakah email terdaftar.

## Secret dan data sensitif

- API key, password database, dan token ada di environment variable / secret manager,
  tidak di dalam kode dan tidak ikut ter-commit. Pastikan `.env` ada di `.gitignore`
  dan sediakan `.env.example` tanpa nilai asli.
- Password di-hash dengan algoritma bawaan framework (bcrypt/argon2), tidak pernah
  disimpan atau di-log dalam bentuk asli.
- Jangan menulis token, password, nomor kartu, atau data pribadi ke log.
- Respons API hanya memuat field yang dibutuhkan klien - jangan mengembalikan seluruh
  objek user beserta hash password dan token.
- Secret tidak boleh masuk ke kode frontend/bundle; apa pun yang sampai ke browser
  dianggap publik.
