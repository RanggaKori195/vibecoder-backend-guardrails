## Engineering guardrails

Setiap kali menulis atau mengubah kode aplikasi (endpoint, controller, service, model,
query, migration, form, webhook, pembayaran, job/queue), gunakan skill
`engineering-guardrails` sebelum mulai menulis kode, walaupun saya hanya menyebut
fiturnya. Periksa: N+1 query, database transaction, race condition, idempotency,
queue/background job, API rate limit, CSRF, authorization, validasi input, helper
class, dan refactoring. Terapkan secara proporsional dengan ukuran tugas, lalu tutup
jawaban dengan bagian "Catatan engineering" (apa yang sudah dijaga, apa yang sengaja
belum).
