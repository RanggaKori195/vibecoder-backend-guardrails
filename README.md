# vibecoder-backend-guardrails

Skill untuk AI coding agent (Claude Code dan Codex) supaya setiap kali menulis kode ia
ikut memikirkan hal-hal yang biasanya hanya dipikirkan senior engineer - tanpa harus
diminta di prompt.

Anda cukup menulis "bikinin fitur checkout". Agent yang memakai skill ini akan memeriksa
sendiri:

| Topik | Pertanyaan yang diajukan agent |
|-------|--------------------------------|
| N+1 query | Berapa query yang jalan kalau datanya 1.000 baris? |
| Database transaction | Kalau langkah ke-2 gagal, apakah langkah ke-1 tertinggal setengah jadi? |
| Race condition | Apa jadinya kalau dua request menjalankan ini bersamaan? |
| Idempotency | Apa jadinya kalau request ini terkirim dua kali? |
| Queue / background job | Haruskah user menunggu ini? Aman diulang kalau gagal? |
| API rate limit | Apa yang terjadi kalau endpoint ini dipanggil 1.000x per menit? |
| CSRF | Bisakah situs lain memicu request ini atas nama user? |
| Authorization | Apakah user ini berhak atas data INI, bukan sekadar sudah login? |
| Validasi input | Apa jadinya kalau isinya kosong, kepanjangan, atau sengaja jahat? |
| Helper / service class | Kalau aturan ini berubah, berapa tempat yang harus diedit? |
| Refactoring | Bisa dirapikan tanpa mengubah perilaku dan tanpa melebar dari tugas? |

Di akhir setiap tugas, agent menulis **Catatan engineering**: apa yang sudah dijaga dan
apa yang sengaja belum dikerjakan beserta risikonya.

Skill ini tidak terikat bahasa atau framework, dan menerapkan pemeriksaannya secara
proporsional - tidak memasang queue dan Redis di script sekali pakai, tetapi tegas untuk
apa pun yang menyangkut uang, stok, login, dan data pribadi.

## Instalasi

Clone repo ini, lalu jalankan script instalasinya.

**Windows (PowerShell)**

```powershell
git clone https://github.com/RanggaKori195/vibecoder-backend-guardrails.git
cd vibecoder-backend-guardrails
.\install.ps1 -AlwaysOn
```

**macOS / Linux**

```sh
git clone https://github.com/RanggaKori195/vibecoder-backend-guardrails.git
cd vibecoder-backend-guardrails
sh install.sh all --always-on
```

Pilihan:

| PowerShell | sh | Arti |
|------------|----|------|
| `.\install.ps1` | `sh install.sh` | Pasang ke Claude Code dan Codex |
| `-Target codex` | `sh install.sh codex` | Hanya Codex (atau `claude`) |
| `-AlwaysOn` | `sh install.sh all --always-on` | Tambahkan juga aturan always-on (lihat di bawah) |
| `-Uninstall` | `sh install.sh all --uninstall` | Hapus skill |

Setelah instalasi, mulai sesi baru di agent supaya skill terbaca.

### Instalasi manual

Salin folder `skills/engineering-guardrails` ke:

| Agent | Lokasi global | Lokasi per projek |
|-------|---------------|-------------------|
| Claude Code | `~/.claude/skills/engineering-guardrails/` | `.claude/skills/engineering-guardrails/` |
| Codex | `~/.codex/skills/engineering-guardrails/` | lihat dokumentasi versi Codex Anda |

### Kenapa ada mode "always-on"

Agent memilih skill berdasarkan deskripsinya, jadi pada tugas tertentu skill bisa saja
tidak terpanggil. Opsi always-on menambahkan satu paragraf dari
[`snippets/always-on.md`](snippets/always-on.md) ke `~/.claude/CLAUDE.md` dan
`~/.codex/AGENTS.md` - file instruksi yang selalu dibaca agent - sehingga skill dipakai
di setiap tugas coding. Script tidak menimpa isi file yang sudah ada dan tidak
menambahkan paragraf itu dua kali.

Untuk satu projek saja, tempel isi snippet tersebut ke `CLAUDE.md` atau `AGENTS.md` di
root projek.

## Mencoba

Buka agent di projek apa pun dan beri tugas tanpa menyebut performa atau keamanan,
misalnya:

> Buatkan endpoint checkout: user memilih produk, stok berkurang, order tersimpan, lalu
> email konfirmasi terkirim.

Yang diharapkan: pengurangan stok aman dari race condition, penulisan order dan stok
dibungkus transaction, ada penanganan request dobel, dan jawaban ditutup dengan bagian
"Catatan engineering".

## Struktur

```
skills/engineering-guardrails/
  SKILL.md                         alur kerja, tabel pemeriksaan, format laporan
  references/
    data-and-concurrency.md        N+1, transaction, race condition, idempotency, queue
    security.md                    rate limit, CSRF, authorization, validasi, secret
    code-quality.md                helper class, refactoring, error handling, testing
snippets/always-on.md              paragraf untuk CLAUDE.md / AGENTS.md
install.ps1, install.sh            script instalasi
```

`SKILL.md` selalu dimuat saat skill aktif; file di `references/` hanya dibaca agent untuk
topik yang relevan dengan tugasnya, supaya hemat konteks.

## Menyesuaikan

- Menambah topik: tambahkan satu baris di tabel `SKILL.md` dan penjelasannya di file
  referensi yang sesuai.
- Punya aturan khusus tim atau framework (misalnya "selalu pakai Form Request di
  Laravel")? Buat file baru di `references/` dan tautkan dari `SKILL.md`.

## Lisensi

MIT - lihat [LICENSE](LICENSE).
