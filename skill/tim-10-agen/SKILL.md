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
- **Banyak runner untuk SETIAP peran, semuanya Haiku 5.5**: penulis kode (`pelaksana-be`, `pelaksana-fe`,
  `pelaksana-tes`, `pelaksana`) dan pembaca (`penelusur` menyisir kode per potongan, `pemeriksa` membaca diff).
  Runner mengerjakan potongan; peran Opus memutuskan.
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

## Setiap peran punya banyak runner

Setiap peran Opus bekerja dalam tiga langkah: **rencana runner → runner Haiku paralel → sintesis**.
Peran tidak menyisir seluruh kode sendiri; ia membagi cakupan menjadi potongan kecil (per modul,
folder, router, layar, model, berkas konfigurasi), menulis brief tiap potongan, lalu membaca hasil
runner dan memutuskan.

| Peran | Runner | Isi tugas runner |
|---|---|---|
| PM | `penelusur` × per modul/menu | inventaris fitur, alur pengguna, peran akun, teks dokumen/manual |
| Architect | `penelusur` × per folder/modul | ketergantungan, titik panas, kode ganda, penyimpangan dari konsep |
| Designer | `penelusur` × per layar | state, label, tombol per peran, matriks status yang bolong |
| Frontend | `pelaksana-fe` × per komponen; `penelusur` saat audit | kode layar/komponen; audit ukuran bundle, state, autosave |
| Backend | `pelaksana-be` × per modul; `penelusur` saat audit | kode fungsi/API; audit per router: validasi, N+1, galat |
| Database | `penelusur` × per model/tabel | index, query berat, kolom tak terpakai, integritas (migrasi tetap ditulis Opus) |
| QA | `pelaksana-tes` × per kriteria/modul; `penelusur` | tes dari spesifikasi; cari bagian tanpa tes |
| Security | `penelusur` × per folder (daftar periksa keamanan + SAP) | temuan berkas:baris; Security Opus memverifikasi |
| DevOps | `penelusur` × per compose/Dockerfile/skrip/config; `pelaksana` untuk skrip non-deploy | konfigurasi, health check, cadangan, ukuran waktu |
| Tech Lead | `pemeriksa` × per worktree/diff | bug, pelanggaran brief, tes dilemahkan |

Mekanisme (sub-agen tidak bisa memanggil sub-agen):
1. Orkestrator memanggil peran-peran satu fase (paralel) dengan perintah **"tulis rencana runner"**:
   tiap peran menulis `.tim/<slug>/runner/<peran>/rencana.md` — daftar potongan (id, agen, cakupan
   berkas, daftar periksa, path hasil `runner/<peran>/<id>.md`). Target: sebanyak potongan nyata,
   biasanya 4–12 per peran.
2. Orkestrator memanggil SEMUA runner dari semua peran fase itu sekaligus (di Pi paling banyak ±6
   bersamaan — ±12 terbukti menghabiskan batas pemakaian dalam 40 menit; kerja tim di Pi wajib mode
   ketat `AGEN_SETTINGS=~/.config/agen/ketat.settings.json`; sisanya begitu ada yang selesai; kurangi bila RAM tersedia < 2 GB atau suhu > 75 °C).
   Runner penelusur hanya membaca; runner kode memakai worktree lewat `runner.py`.
3. Orkestrator memanggil lagi tiap peran dengan perintah **"sintesis"**: peran membaca hasil
   runnernya, memverifikasi temuan penting sendiri (DUGAAN dicek ke kode), lalu menulis berkas
   perannya (`01-pm.md` … `10-review.md`).
Runner gagal/kosong → kirim ulang sekali; gagal lagi → peran Opus menelusuri bagian itu sendiri.

## Mode Audit/Upgrade

Untuk "cek aplikasi X, apa yang bisa di-upgrade": kode tidak diubah sampai user menyetujui.
1. Salin kode ke folder kerja terpisah (snapshot, termasuk perubahan belum di-commit); catat asal
   tiap folder dan commit-nya. Jangan menyentuh folder sumber atau server produksi.
2. Fase 1 (PM) + Fase 2 (Architect, Designer, Database) + Fase 5 (QA, Security, DevOps) berjalan
   sebagai audit, masing-masing dengan runner banyak seperti di atas. Frontend dan Backend ikut
   sebagai auditor bagiannya.
3. Tech Lead menyusun `11-usulan-upgrade.md`: daftar usulan bernomor, tiap butir = masalah + bukti
   berkas:baris + dampak (kecepatan/keandalan/keamanan/UX/biaya) + usaha (S/M/L) + risiko + peran
   pemilik + bisa runner atau zona Opus + cara uji. Urut prioritas (P1 wajib, P2 sebaiknya, P3 nanti).
4. GERBANG: berhenti dan laporkan ke user. Implementasi (Fase 3–6 biasa) hanya untuk butir yang
   disetujui.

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
