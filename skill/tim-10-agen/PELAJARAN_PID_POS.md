# Pelajaran dari kasus PID POS (Okt–Nov 2026)

Daftar ini disarikan dari insiden nyata saat Claude membangun dan menjalankan PID POS
(middleware SAP B1, server 65/66, lalu TurboJet@66). Setiap peran Tim 10 Agen WAJIB membaca
bagian miliknya sebelum bekerja, dan Tech Lead mencentang seluruh daftar di `10-review.md`.

Format: **Aturan** — asal kasus. `[peran]` = peran yang memeriksa.

## A. SAP dan sistem luar (zona Opus)

1. **Claude hanya membaca SAP.** Tidak ada POST/PATCH/DELETE ke Service Layer dari skrip atau
   tindakan Claude tanpa izin eksplisit per tindakan. — 18-11 Claude menghapus draft PUR dan GRPO
   serta menutup-buka draft IT; user melarang. `[Security, Tech Lead]`
2. **Fitur baru tidak mengubah dokumen SAP yang sudah ada** (Open apalagi Closed): tidak ada
   Cancel/Close/Reopen/PATCH. Koreksi dilakukan di SAP oleh tim SAP. Pengecualian harus disebut
   user dengan jelas (contoh: "Tutup sisa" 20-11 dipicu pengguna, tanpa Reopen). `[Architect, Security]`
3. **Jenis dokumen ke SAP hanya yang disetujui** (daftar putih). Jangan menambah Credit Memo,
   IT, atau GI/GR baru demi kerapian desain. — 13-10. `[PM, Architect]`
4. **Setiap pengiriman ke SAP memakai klaim atomik dan kunci idempotensi**: `UPDATE ... WHERE
   state='pending'` (sewa) sebelum kirim, cari dokumen lama lewat UDF unik (`U_POS_UUID`) sebelum
   POST. — 01/02-11 tombol Setujui dan worker mengirim permintaan yang sama: 4 SO dobel di SAP LIVE.
   Periksa juga semua jalur yang bisa dipicu tombol DAN worker. `[Backend, QA: uji klik ganda + worker bersamaan]`
5. **Kiriman SAP yang lama dijalankan sebagai job latar belakang**, bukan dalam satu request
   HTTP. Request menunggu ≤8 detik lalu menjawab `queued`. — 17-11 kirim 8 DO makan ±70 detik
   ("Failed to fetch"); 27-11 DO 137 juta kena timeout gunicorn 120 detik. `[Architect, Backend]`
6. **Jangan memakai satu kunci global per proses untuk Service Layer**: semua GET di proses itu
   ikut antre 10–33 detik selama satu POST. — 27-11. `[Architect]`
7. **Baca SAP sesempit mungkin**: filter gudang/barang di server (`$crossjoin`, `$select`), jangan
   membaca koleksi utuh. — 24-11 `ItemWarehouseInfoCollection` 143 MB/25 dtk per gudang → 3 dtk.
   Enum `$crossjoin` berbeda (`'O'` bukan `bost_Open`); normalkan. `[Backend, DevOps: ukur waktu]`
8. **Galat SAP yang bisa dicoba ulang ditangani eksplisit** (mis. -2038: jeda, cari dulu, POST
   sekali lagi). Teks UI tidak boleh menjanjikan perilaku yang tidak ada ("Sistem akan mencoba
   lagi" padahal tidak). — 24-11. `[Designer, QA]`
9. **Saklar penulis SAP**: dev/uji = mati atau DB_TEST; hanya SATU worker yang boleh menulis ke
   satu DB SAP. Menyalakan dua app ke port/DB yang sama = kiriman dobel. — 26-11 cutover. `[DevOps]`

## B. Stok dan data

10. **Logika stok dikerjakan Opus, bukan runner**, dengan tes tabel untuk kasus: dek kurang stok
    tidak dikirim, dek yang sudah terkirim tidak diajukan ulang, kode kembar saling pakai, stok
    boleh minus di tengah untuk kapal. — 20-11, 23-11. `[Backend, QA]`
11. **Acuan data = dokumen**, bukan ringkasan/kolom bantu Excel yang bisa basi. — 12-11 IT
    melebihi selisih karena kolom "SELISIH SETELAH IT" belum dikurangi. `[PM, QA]`
12. **Skrip data commit per dokumen**, bukan per kelompok; satu gagal tidak boleh menelan yang
    sukses. Log "sukses" wajib dicek ulang ke DB. `[Database, QA]`

## C. Server, deploy, dan operasi (zona Opus)

13. **Jangan uji berat di server produksi.** 66: RAM 7,9 GB tanpa swap → 25-11 skrip pembanding
    membuat OOM, SQL Server mati, pos.pidc.co.id down. Banding data di server uji; di produksi
    hanya query kecil setelah `free -m`. `[DevOps, QA]`
14. **Image overlay dibangun `FROM` tag yang SEDANG jalan**, dibaca tepat sebelum build
    (`docker inspect`). Banyak sesi deploy paralel ke server yang sama. — 18-11 fitur hilang. `[DevOps]`
15. **Ganti tag di compose dengan baris penuh berjangkar** (`^    image: $CUR$`) + cek hasil, dan
    `docker compose up -d --no-build`. — 20-11 sed kena substring → compose membangun dari kode
    lama → crash loop. `[DevOps]`
16. **Health check harus menyentuh DB dan antrean**; `/health` yang selalu 200 menyembunyikan DB
    mati. — 25-11. `[DevOps]`
17. **Setiap deploy punya cadangan + perintah rollback tertulis** sebelum mulai, di luar jam sibuk
    kecuali user minta. Deploy, upgrade, push, commit hanya atas izin user. `[DevOps, Tech Lead]`
18. **Berkas tanpa hash di-cache proxy ±20 jam**: beri versi `?v=` atau hash pada nama. Bind
    mount per berkas: `sed -i` mengganti inode → restart kontainer, bukan reload; ganti folder
    `ui-dist` → restart gateway. Berkas statis tambahan (mis. `kirim-do.html`) harus ikut build. `[DevOps, Frontend]`
19. **Rahasia tidak boleh tercetak** di log, laporan, atau keluaran perintah. Bila tercetak,
    rotasi. — 24-11 password SQL tercetak lalu dirotasi. `[Security]`

## D. Sumber kebenaran kode

20. **Satu sumber per perubahan: commit di repo yang diketahui** (branch + hash dicatat di
    `06-implementasi.md`). Tambalan langsung di kontainer/bundle hanya darurat, dan langsung
    dibawa ke repo. — Nov: perubahan tersebar di worktree scratchpad, Pi, Gitea (push gagal auth),
    bundle yang ditambal; "build berikutnya wajib memuat X" mudah terlupa. `[Tech Lead]`
21. **Agen otonom wajib dicek kesesuaiannya dengan konsep**: 24-11 agen Pi menyalin FastAPI utuh ke
    Frappe lewat jembatan ASGI, menyimpang dari konsep §7. Tech Lead membandingkan arsitektur
    hasil dengan `02-arsitektur.md`, bukan hanya tes hijau. `[Tech Lead]`
22. **Catat dasar tes sebelum mengubah** (berapa yang sudah gagal di kode asli). — 24-11 8 tes
    gagal juga di kode asli. `[QA]`
23. **Salin kode Windows→Linux lewat git, bukan tar** (CRLF). Pertahankan CRLF/LF asli berkas;
    tambalan harus tahan keduanya (65 CRLF, 66 LF). `[DevOps, runner]`

## E. UI dan teks

24. **Setiap status punya label sendiri**; buat matriks status × peran di `03-desain.md` dan uji
    tiap baris. — 26-11 PUR ditolak tampil "Menunggu GRPO", tombol revisi tersembunyi. `[Designer, QA]`
25. **Isian panjang autosave** (draf di penyimpanan browser), dan refresh tidak menghilangkan data.
    — 17-11. `[Designer, Frontend]`
26. **Galat untuk pengguna ditulis bahasa sehari-hari**; pesan asli tetap tersimpan di belakang. — 19-11. `[Designer]`
27. **Hak akses per tombol diuji per peran** (admin, admin DC, kapal, hanya-lihat). — 24-11 403
    berulang karena endpoint lupa peran. `[Security, QA]`

## F. Cara kerja Claude (biaya dan keandalan)

28. **Batas pemakaian 5 jam cepat habis** bila semua agen Opus membaca banyak. Agen membaca berkas
    `.tim/`, bukan percakapan; balasan ≤8 baris; kerja lama di latar belakang; satu pesan per
    tonggak. — 12-11, 14-11. `[orkestrator]`
29. **Tim 10 agen hanya bila dipanggil** ("kelamaan"). Perubahan kecil memakai Mode Ringan. — 19-10.
30. **Hasil runner Haiku belum dipercaya**: diff dibaca, tes dijalankan ulang di folder utama;
    runner yang mengubah tes/kontrak ditolak. Gagal sekali → kirim balik sekali → Opus kerjakan. — 25-11.
31. **Brief runner berdiri sendiri**: path absolut worktree, berkas yang boleh diubah, kontrak,
    kasus tepi, perintah uji persis. Di Windows `claude.CMD` memotong brief di baris baru → kirim
    lewat stdin. — 25-11.
32. **Gambar/scan besar memenuhi konteks** dan sesi tertutup paksa: ringkas lampiran di agen
    terpisah, jangan dibaca semua di sesi utama. — Nov.
33. **Batas pemakaian habis = berhenti, bukan pindah model diam-diam.** — 29-11 audit tim 10 agen di Pi
    menghabiskan ±140 juta token prompt dalam ±40 menit (Opus ±96 juta); sesudah 20:30 WIB perantara `-fb`
    memindahkan Opus ke model gratis dan Haiku ke Inkling (lalu 402 kredit habis): runner Backend 0/10, dan
    sintesis BE/QA/Tech Lead + laporan akhir dikerjakan model gratis. Kerja tim wajib mode ketat
    (`AGEN_SETTINGS=ketat.settings.json`), runner paling banyak ±6 bersamaan, cakupan runner sempit, dan catat
    model yang dipakai. Hasil yang dibuat model cadangan diulang oleh Opus. `[orkestrator, Tech Lead]`
