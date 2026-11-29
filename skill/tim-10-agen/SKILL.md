---
name: tim-10-agen
description: Jalankan HANYA bila user memanggilnya (/tim-10-agen atau menyebut "tim 10 agen"). Satu tim 10 peran Opus (PM, Architect, Designer, Frontend/Mobile, Backend, Database, QA, Security, DevOps, Tech Lead) merancang, membagi, dan memeriksa; kode ditulis oleh banyak runner Haiku 5.5 paralel di worktree terpisah. Bagian dari template TurboJet.
disable-model-invocation: true
argument-hint: "<pekerjaan>"
---

# Tim 10 Agen — satu tim Opus, banyak runner Haiku

Pekerjaan: **$ARGUMENTS**. Jawab dalam Bahasa Indonesia.

Susunan:
- **Satu tim, 10 peran, semuanya Opus** (`tim-pm` … `tim-techlead`, `model: opus`). Mereka
  memutuskan: kebutuhan, arsitektur, desain, kontrak, tes, potongan kerja, review.
- **Banyak runner, semuanya Haiku 5.5** (`pelaksana-be`, `pelaksana-fe`, `pelaksana-tes`,
  `pelaksana`; `pemeriksa` untuk membaca diff). Mereka hanya menulis kode sesuai brief.
- **Orkestrator = sesi utama (Opus)**. Hanya orkestrator yang memanggil agen (sub-agen tidak bisa
  memanggil sub-agen lain), menjalankan `runner.py`, menggabungkan, dan melapor ke user.

Bacaan wajib sebelum mulai:
- `PELAJARAN_PID_POS.md` di folder skill ini: aturan dari insiden PID POS. Setiap peran membaca
  bagian yang menyebut perannya; Tech Lead mencentang semuanya.
- Untuk app TurboJet: bagian terkait `KONSEP_TURBOJET_FRAPPE_RUST.md` dan skill `/turbojet`.
- Skill `runner` (`~/.claude/skills/runner/SKILL.md`) untuk cara menjalankan runner.

## Mode

- **Mode Penuh** (fitur/modul/app baru, atau > ±2 berkas): tiap peran sebagai sub-agen Opus.
  Peran satu fase yang tak saling bergantung dipanggil paralel dalam satu pesan.
- **Mode Ringan** (1–2 berkas, perbaikan jelas): orkestrator melewati 10 peran sebagai checklist
  1–3 baris per peran; kode tetap boleh lewat satu `pelaksana`. Gerbang sama.

Ragu → Mode Penuh. Sebutkan mode di pesan pertama.

## Zona Opus (tidak pernah diberikan ke runner)

Logika stok, kode yang menulis ke SAP atau sistem luar, keamanan/autentikasi/hak akses,
migrasi database, deploy, dan berkas bersama (rute, menu, hooks, model/DocType, package.json,
pyproject). Peran pemiliknya (Backend/Database/Frontend/DevOps) menulisnya sendiri.

## Berkas kerja

`.tim/<slug>/` di akar proyek (masukkan ke `.gitignore` bila tak ingin ikut commit):

| Berkas | Penulis |
|---|---|
| `01-pm.md` | PM |
| `02-arsitektur.md` | Architect (termasuk **peta potongan runner** dan zona Opus) |
| `03-desain.md` | Designer (termasuk matriks status × peran) |
| `04-database.md` | Database |
| `05-kontrak-api.md` + tes kontrak | Architect + Backend, tes oleh QA |
| `06-runner/rencana.json` + `06-runner/<id>.md` | Frontend & Backend (brief runner) |
| `06-implementasi.md` | Frontend, Backend, Database, orkestrator (log + hasil runner + commit) |
| `07-qa.md` | QA |
| `08-security.md` | Security |
| `09-devops.md` | DevOps |
| `10-review.md` | Tech Lead (+ centang PELAJARAN) |

Sub-agen diberi path berkas, bukan isi percakapan. Balasan sub-agen ≤8 baris.

## Alur

**Fase 1 — PM** (`tim-pm`). Tujuan, ruang lingkup, kriteria terima yang bisa diuji, risiko,
pertanyaan untuk user. GERBANG: ringkasan `01-pm.md` ke user, tunggu setuju (kecuali user sudah
bilang "langsung jalan").

**Fase 2 — Rancangan.** `tim-architect` dulu; lalu `tim-designer` dan `tim-database` paralel.
Architect wajib menulis **peta potongan**: tiap potongan = berkas yang tak tumpang-tindih + agen
runner + perintah uji; potongan zona Opus ditandai pemiliknya. Sebanyak potongan nyata; jangan
memecah satu berkas.

**Fase 3 — Kontrak dan tes dulu.** Architect + Backend menulis `05-kontrak-api.md` (fungsi/endpoint,
bentuk data, galat, kasus tepi). `tim-qa` menulis tes kontrak/penerimaan SEBELUM implementasi dan
mencatat dasar tes (berapa yang sudah gagal). Tes ini jangkar kepercayaan; runner tidak boleh
mengubahnya.

**Fase 4 — Implementasi: tim membagi, runner menulis.**
1. `tim-frontend` dan `tim-backend` (paralel) menulis brief runner untuk potongan miliknya ke
   `06-runner/<id>.md` dan entri tugas ke `06-runner/rencana.json` (format skill `runner`), lalu
   menulis sendiri potongan zona Opus miliknya. `tim-database` menulis migrasi sendiri.
2. Orkestrator menggabungkan rencana, `python ~/.claude/skills/runner/scripts/runner.py siap`,
   lalu memanggil **semua runner Haiku dalam satu pesan** (`subagent_type` = `agen` di rencana).
   Tak ada batas jumlah; bila kena 429/antre, sisanya dijalankan begitu ada yang selesai.
3. `runner.py periksa` → orkestrator membaca seluruh diff tiap worktree (opsional `pemeriksa`) →
   `runner.py gabung` (hanya yang LOLOS) → tes penuh SATU KALI di folder utama → berkas bersama.
4. TOLAK: kirim balik ke runner sekali; gagal lagi → peran Opus pemiliknya yang mengerjakan.
5. Catat di `06-implementasi.md`: potongan, runner, LOLOS/TOLAK + sebab, yang dikerjakan Opus,
   branch/commit tempat perubahan berada.

**Fase 5 — Verifikasi** (paralel): `tim-qa` (tes penuh + kasus tepi + `bug = N`),
`tim-security` (hanya membaca), `tim-devops` (build, jalankan di lingkungan uji, rencana deploy
+ rollback; tidak deploy).

**Fase 6 — Tech Lead** (`tim-techlead`). Baca semua `.tim/` + diff. Cocokkan arsitektur hasil
dengan `02-arsitektur.md` (tes hijau saja tidak cukup), centang `PELAJARAN_PID_POS.md`, pastikan
sumber kebenaran kode jelas. Putusan `LULUS` atau `REVISI` per peran.
- REVISI di luar zona Opus → potongan runner baru (gelombang `nama` baru); di zona Opus → peran
  pemiliknya. Ulang Fase 5 untuk bagian terdampak. Maksimal 3 putaran, lalu lapor apa adanya.

## Hemat batas pemakaian

10 peran Opus mahal. Agen membaca berkas, bukan percakapan; jalankan fase lama di latar belakang;
gabungkan gerbang; satu pesan pendek per tonggak; peran yang tidak relevan cukup
`N/A — <alasan>` tanpa dipanggil.

## Laporan akhir

Papan skor 10 peran (✅ / N/A / LULUS / REVISI + catatan), tabel runner (id, agen, LOLOS/TOLAK,
dikerjakan ulang oleh siapa), bug QA ditemukan/diperbaiki, temuan Security tersisa, hasil tes
penuh dengan angka, dan yang BELUM diverifikasi. Jangan klaim lulus tanpa keluaran tes/build.

## Skill lain

Dijalankan di dalam fasenya, tidak dobel: `brainstorming` (Fase 1), `writing-plans` (Fase 2),
`test-driven-development` (Fase 3–5), `runner` (Fase 4), `systematic-debugging` (bug),
`verification-before-completion` / `requesting-code-review` (Fase 6), `turbojet` / `rust-anything`
untuk app TurboJet.

Larangan tetap: jangan deploy/upgrade produksi, push, commit, atau menulis ke SAP tanpa izin
eksplisit user.

## Pasang

Skill ini tinggal di repo `turbojet` (`skill/tim-10-agen/`); `~/.claude/skills/tim-10-agen` =
junction ke folder ini. Definisi 10 agen ada di `agents/`; salin ke `~/.claude/agents/` dengan
`bash skill/tim-10-agen/pasang.sh` (laptop atau Pi). Agen runner (`pelaksana*`, `pemeriksa`) dan
skill `runner` tidak diubah oleh skrip ini.
