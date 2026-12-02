# Kualitas kode

Isi: [Helper dan service class](#helper-dan-service-class) · [Refactoring](#refactoring) ·
[Error handling](#error-handling) · [Testing](#testing)

## Helper dan service class

**Tujuannya.** Aturan bisnis yang tersebar di lima controller akan berubah di empat
tempat dan terlupa di satu. Mengumpulkannya di satu tempat bernama jelas membuat
perubahan berikutnya aman.

**Kapan mengekstrak**
- Logika yang sama muncul untuk kedua atau ketiga kalinya.
- Controller/handler mulai berisi aturan bisnis (hitung harga, tentukan status), bukan
  sekadar menerima request dan membalas.
- Satu fungsi mengerjakan beberapa hal sekaligus sehingga sulit diberi nama.

**Kapan jangan**
- Baru dipakai sekali dan belum jelas akan dipakai lagi. Abstraksi yang ditebak terlalu
  dini biasanya salah bentuk dan lebih mahal dibongkar daripada duplikasi kecil.
- Hasilnya hanya pembungkus tipis yang meneruskan panggilan tanpa menambah apa-apa.

**Cara yang baik**
- Cari dulu apakah projek sudah punya helper serupa - menambah `formatRupiah` kedua
  lebih buruk daripada tidak punya helper.
- Ikuti struktur projek (folder `Services`, `Helpers`, `utils`, `lib` yang sudah ada).
- Nama menyatakan fungsinya: `OrderPricingService`, `PhoneNumberFormatter`. Hindari
  tempat sampah seperti `Utils`, `CommonHelper`, `Manager` yang akan menampung segalanya.
- Fungsi murni tanpa state (format, hitung, konversi) cocok sebagai helper/fungsi biasa.
  Alur bisnis yang menyentuh database atau layanan luar cocok sebagai service class
  dengan dependensi yang disuntikkan, supaya bisa diuji.
- Controller tipis: validasi, panggil service, bentuk respons.

## Refactoring

**Aturan dasar:** refactor mengubah struktur tanpa mengubah perilaku. Kalau perilaku
ikut berubah, itu bukan refactor dan harus disebutkan terpisah.

- **Jangan melebar.** Saat diminta menambah fitur atau memperbaiki bug, rapikan hanya
  bagian yang disentuh. Diff 40 file untuk perubahan 5 baris menyulitkan review dan
  menyembunyikan perubahan yang sebenarnya. Kekacauan lain yang terlihat cukup
  disebutkan di laporan sebagai usulan.
- **Pisahkan** perubahan refactor dari perubahan perilaku (commit atau langkah berbeda).
- **Pastikan ada jaring pengaman.** Jalankan test yang ada sebelum dan sesudah. Kalau
  belum ada test untuk bagian yang akan dirombak, tulis dulu test yang mengunci perilaku
  saat ini.
- **Langkah kecil:** ganti nama, ekstrak fungsi, hapus duplikasi, pecah fungsi panjang,
  ganti angka/teks ajaib dengan konstanta bernama, keluarkan kondisi bersarang dengan
  early return.
- **Hapus kode mati** yang dihasilkan perubahan sendiri (import, variabel, fungsi yang
  tak lagi dipakai). Jangan menghapus kode lain yang "terlihat tak terpakai" tanpa
  memastikan lewat pencarian.
- **Ikuti gaya projek** walaupun berbeda dari selera sendiri; konsistensi lebih
  berharga daripada gaya yang "lebih benar".

## Error handling

- Jangan menelan error (`catch` kosong, atau hanya `log` lalu lanjut seolah berhasil).
  Tangani kalau memang bisa ditangani; kalau tidak, biarkan naik ke penangan global.
- Bedakan kesalahan user (4xx, pesan yang bisa ditindaklanjuti) dari kesalahan sistem
  (5xx, pesan umum ke user, detail lengkap ke log).
- Setiap panggilan ke layanan luar punya timeout. Tanpa timeout, satu layanan yang
  macet menahan seluruh worker.
- Retry hanya untuk operasi yang idempotent dan error yang sementara, dengan backoff.
- Log menyertakan konteks yang cukup untuk melacak (id request, id user, id entitas),
  tanpa data sensitif.
- Bentuk respons error konsisten di seluruh API.

## Testing

- Logika yang dijaga oleh skill ini pantas diberi test karena gagalnya tidak kelihatan
  saat dicoba manual: perhitungan uang, transisi status, aturan hak akses, dan
  idempotency (panggil dua kali, pastikan hasilnya satu).
- Untuk N+1, banyak framework bisa menghitung jumlah query di test atau melarang lazy
  loading di mode development - nyalakan kalau tersedia.
- Uji jalur gagal, bukan hanya jalur sukses: input tidak valid, user tanpa hak, stok
  habis, layanan luar error.
- Jalankan test yang sudah ada sebelum menyatakan pekerjaan selesai, dan laporkan
  hasilnya apa adanya.
