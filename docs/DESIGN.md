# Putaran Lentera — Design (v1, untuk dinilai Klein)

Arena landscape satu layar (desain 1152×648, skala ke HP). Lentera di tengah,
pemain bergerak bebas, satu bayangan mengejar. Bukan cerita: satu loop,
main lagi terus. Tanpa menu, pause, setting, atau upgrade di v1.

## Loop 10 detik

Keluar dari lentera → pungut kunang-kunang (maks. 3 dibawa, makin berat
makin lambat) → bayangan memotong jalan pulang → dash melewatinya →
masuk lingkaran lentera, kunang-kunang terantar, skor naik → keluar lagi
ke arah lain. Keputusan tiap detik cuma satu: **ambil satu lagi, atau
pulang sekarang?**

## Aturan persis

- Sentuh kunang-kunang = terpungut, mengorbit pemain. Bawa maks. 3;
  yang ke-4 tidak bisa dipungut sampai diantar.
- Masuk radius lentera (72px dari tengah) = semua yang dibawa terantar
  otomatis, +10 skor per ekor. Tidak ada tombol antar.
- Bayangan selalu mengejar pemain, berbelok maks. 240°/detik (bisa
  dikecoh dash, tidak bisa dihindari dengan lari lurus selamanya).
- Kena bayangan (jarak pusat < 40px, di luar masa kebal) = −1 nyawa,
  putaran yang sama diulang dari awal: timer, target, dan antar-putaran
  reset; kunang-kunang yang dibawa hilang; skor total tidak berkurang.
- Timer habis sebelum target tercapai = sama persis seperti kena
  bayangan (−1 nyawa, putaran diulang).
- Target tercapai = putaran selesai seketika, +50 skor, banner 1,2 detik,
  langsung putaran berikutnya. Tidak ada layar menang akhir; ini kejar
  skor tanpa ujung.
- Nyawa 0 = game over. Tombol MAIN LAGI (atau Spasi) langsung mulai
  Putaran 1, skor 0, nyawa 3 — tanpa kembali ke menu.
- Selesai Putaran 3, 6, 9, … = +1 nyawa (maks. 3).

## Angka balance awal

| Hal | Nilai |
|---|---|
| Durasi putaran | 45 detik, tetap semua putaran |
| Target antar | Putaran 1: 6, naik +2/putaran (6, 8, 10, 12, …) |
| Nyawa | 3 |
| Kecepatan pemain | 270 px/detik, −12 per kunang-kunang dibawa (min. 234) |
| Kecepatan bayangan | 155 px/detik di Putaran 1, +16/putaran, maks. 320 |
| Dash | 640 px/detik selama 0,16 detik (±102px), cooldown 1,4 detik, kebal 0,20 detik |
| Kunang-kunang di arena | Selalu 5; yang terpungut muncul lagi setelah 0,7 detik |
| Spawn kunang-kunang | Acak, ≥180px dari pemain, ≥140px dari lentera, ≥160px dari bayangan, ≥48px dari tepi |
| Awal putaran | Pemain di samping lentera, bayangan di sudut terjauh, 1,0 detik bayangan belum bisa mengenai |
| Setelah kena/reset | Sama seperti awal putaran; tidak ada kebal tambahan |

Perkiraan rasa: Putaran 1 = 2x pulang-pergi, santai. Putaran 5 (target
14, bayangan 219) mulai menekan. Putaran 8 (target 20, bayangan 267 ≈
kecepatan pemain bermuatan) adalah dinding wajar pemain kasual.

## Kontrol

- HP: analog melayang di separuh kiri layar (muncul di titik sentuh),
  tombol **DASH** besar di kanan bawah. Tidak ada tap-to-move.
- Desktop: WASD/panah bergerak, Spasi/Shift dash, Spasi/Enter mulai &
  main lagi.
- Dash mengikuti arah gerak; kalau diam, arah hadap terakhir.

## Teks layar persis (hanya ini yang boleh tampil)

- Layar awal: `PUTARAN LENTERA` · `Kumpulkan kunang-kunang, antar ke lentera.` · tombol `▶ MAIN`
- HUD tepi atas: `Putaran 1` (kiri) · timer `45` + bar tipis (tengah) ·
  `0/6` antar/target dan skor total (kanan) · hati nyawa sebagai ikon.
- Tombol: `DASH` (cooldown = isian tombol menyapu, tanpa angka).
- Di arena: hanya `+10` melayang saat mengantar. Kunang-kunang bawaan
  terlihat mengorbit, tanpa teks/angka.
- Banner antar-putaran: `Putaran 2` saja. Game over: `Lentera Padam` ·
  `Skor 120` · tombol `▶ MAIN LAGI`.
- Tengah layar selalu bersih; tidak ada notifikasi, tutorial bertahap,
  atau teks penjelasan lain di dalam permainan.

## Kriteria fun yang Klein nilai (playtest HP)

1. **Paham < 3 detik** tanpa dijelaskan: tahu harus mengambil yang
   bercahaya dan membawanya ke tengah.
2. **Nagih pulang-pergi**: momen "ambil satu lagi atau pulang?" terasa,
   dan setelah game over ingin langsung MAIN LAGI.
3. **Dash menyelamatkan, bukan spam**: terasa heroik saat lolos, dan
   cooldown 1,4 detik terasa adil, tidak kelamaan.
4. **Bayangan menegangkan tapi adil**: kematian terasa salah sendiri,
   bukan curang; Putaran 1 selesai dengan nyaman, tekanan nyata mulai
   Putaran 4–5.
5. **Layar bersih di HP**: tengah kosong, HUD terbaca sekilas, analog
   kiri + DASH kanan tidak menutupi arena, tidak ada teks berlebih.

Kalau satu kriteria gagal, yang diubah angkanya dulu (tabel di atas),
bukan menambah sistem baru.

## Keputusan Producer (final untuk dinilai Klein)
Implementasi mengikuti versi lebih sederhana: tanpa timer dan tanpa layar awal, langsung main; target skor 15 = "Lentera Menyala!" lalu LANJUT (loop tanpa ujung, bayangan terus makin cepat) atau MAIN LAGI. Angka kecepatan/dash/spawn/radius dari dokumen ini diadopsi dengan penyesuaian kecil (lihat LAPORAN-TIM.md). Timer 45 detik dan target per putaran ditunda — hanya ditambah bila Klein menilai tekanan kurang.
