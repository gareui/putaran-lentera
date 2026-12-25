# LAPORAN TIM — Putaran Lentera

Pembuktian skill `gamestudio-godot-roles`: game Godot 4.7.2 sederhana,
looping, bukan cerita progresif. Klein penilai akhir lewat playtest;
laporan ini tidak mengklaim fun/final.

## Game
Arena landscape satu layar. Ambil kunang-kunang (maks. bawa 3), antar ke
lentera di tengah untuk skor, hindari bayangan yang mengejar dan makin
cepat tiap putaran (putaran naik tiap 5 skor). Kena bayangan: nyawa −1,
bawaan hilang, reset posisi, kebal 2 detik. Skor 15: "Lentera Menyala!"
→ LANJUT tanpa ujung atau MAIN LAGI. Nyawa habis: "Lentera Padam" →
MAIN LAGI langsung, tanpa menu.

Kontrol: analog melayang separuh kiri + tombol DASH kanan bawah;
desktop WASD/panah + Spasi/Shift; gamepad stick kiri juga jalan.
Tanpa tap-to-move. Audio prosedural sine lembut, tanpa hiss.

Angka: target 15 · nyawa 3 · pemain 288 px/dtk (−10 per bawaan) ·
dash 680 px/dtk × 0,16 dtk, cooldown 1,15 dtk, kebal 0,22 dtk ·
bayangan 176 + 22/putaran + 1,5/skor, maks. 302 px/dtk, belok
~260°/dtk · kunang selalu 5, respawn 0,7 dtk jauh dari pemain/lentera/
bayangan · radius antar 78 px · jarak kena 42 px.

## Tim dan kepemilikan file
- **Producer/Orchestrator** (koordinator): scope, kontrak API antar-role,
  keputusan final desain, integrasi, mode screenshot, export web, zip,
  laporan ini. File: `export_presets.cfg`, `qc/`, `LAPORAN-TIM.md`,
  tambahan mode `--screenshot` di `scripts/main.gd`.
- **Designer**: `docs/DESIGN.md` — loop 10 detik, balance awal, teks
  layar persis, kriteria fun untuk Klein. Usulan timer 45 dtk/target
  per putaran ditunda producer demi kesederhanaan (catatan di DESIGN.md).
- **Mechanics + Game Feel**: `project.godot`, `scenes/main.tscn`,
  `scripts/main.gd` — seluruh mekanik, HUD/analog/dash seamless,
  partikel, audio prosedural, API QA.
- **Art/UI + Technical Artist**: `scripts/art.gd`, `docs/ART.md` —
  arena indigo, lentera heksagon amber, penjaga mint, bayangan
  violet/merah, kunang-kunang; palet dan aturan ukuran aman HP.
- **QA**: `tests/autotest.gd`, `docs/QA.md` — autotest loop dan
  checklist walkthrough touchscreen + cropping dua ukuran.

Tidak ada peran pura-pura: kelima peran di atas dijalankan subagent/
koordinator sungguhan dengan file terpisah, tanpa konflik edit.

## Bukti
- Autotest headless Godot 4.7.2: **AUTOTEST_PASS 26/26** — mulai,
  ambil (carrying naik), antar (skor naik), kena (nyawa turun),
  reset bersih, posisi valid.
- Screenshot gameplay nyata diperiksa visual producer:
  `qc/gameplay-844x390.png`, `qc/gameplay-740x360.png` — HUD tepi,
  hint satu baris terbaca, tengah bersih, analog/DASH tidak menutupi
  arena, tidak ada teks terpotong. Catatan: stretch `keep` membuat
  pillarbox tipis di sisi layar lebih lebar dari 16:9.
- Export web HTML5: `build/web/index.html` (39 MB, template 4.7.2
  no-threads). Belum di-deploy; Klein bisa menjalankannya lewat
  server lokal atau membuka proyek di Godot.
- Zip proyek: `../putaran-lentera.zip` (sumber + docs + qc, tanpa build).

## Cacat yang ditemukan & diperbaiki selama produksi
- Art: jubah pemain menyempit saat menyamping, syal self-intersecting,
  kunang seperti gelembung abu, halo lentera bertepi keras — diperbaiki
  dan diverifikasi render ulang.
- `fract()` bukan fungsi GDScript — diganti helper.
- Konflik brief vs DESIGN.md (timer/target) — diputuskan producer,
  dicatat di DESIGN.md.

## Batas jujur
- Belum playtest tangan manusia/HP Klein; rasa analog, kecepatan
  bayangan putaran awal, dan audio belum dinilai telinga/tangan.
- Visual prosedural sederhana; pemain kecil di bawah lentera besar.
- Warning `ObjectDB instances leaked at exit` di run headless,
  tidak memengaruhi gameplay.
- Export web belum diuji di browser HP; ukuran wasm 39 MB.

## Cara Klein menilai
1. Buka folder ini di Godot 4.7.2 → Play, atau jalankan
   `python3 -m http.server` di `build/web/` lalu buka di browser HP
   (landscape).
2. Nilai: paham tujuan <3 detik? ingin langsung main lagi setelah
   padam? dash terasa menyelamatkan? bayangan adil tapi menegangkan?
   layar bersih di HP?
3. Kalau tekanan kurang: tambah timer/target per putaran dari
   DESIGN.md. Kalau terlalu sulit: turunkan kecepatan bayangan dulu.
