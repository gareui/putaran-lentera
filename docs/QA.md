# QA — Putaran Lentera

QA independen (peran QA, gamestudio-godot-roles). QA melaporkan defect ke
producer/role pemilik; QA tidak mengubah kode game. File milik QA hanya
`tests/autotest.gd` dan dokumen ini.

Konsep yang diuji: arena landscape, analog kiri + Dash kanan, ambil
kunang-kunang lalu antar ke lentera tengah untuk skor, bayangan mengejar
makin cepat, kena = nyawa-1, nyawa habis = main lagi.

Locks Klein yang jadi kriteria lulus:

- Tujuan jelas di detik pertama: pemain baru langsung paham "ambil
  kunang-kunang → antar ke lentera" tanpa membaca teks panjang.
- Text diet: permukaan hanya nama pendek, angka kunci (skor, nyawa,
  bawaan), ikon, tombol aksi. Tidak ada paragraf penjelasan di layar main.
- Tengah layar bersih: lentera tengah boleh jadi fokus, tapi HUD/notifikasi
  tidak menumpuk di tengah; notifikasi kecil di tepi atas, sedikit.
- Layar HP tidak penuh: arena lega, kontrol tidak menutupi jalur main.
- Kontrol standar: gerak HANYA analog kiri, aksi (Dash) tombol kanan,
  tidak ada tap-to-move.
- Screenshot 844×390 dan 740×360 wajib diperiksa visual sebelum versi
  dinyatakan siap test Klein. Autotest hijau membuktikan logika, bukan
  rasa/kejelasan/fps — verdict akhir tetap playtest Klein di HP.

## Perintah producer

Dari root proyek `~/workspace/game-dev/putaran-lentera/`:

```bash
G=~/workspace/tools/godot/Godot_v4.7.2-stable_linux.x86_64

# 1) Import sekali tiap checkout segar (tanpa ini class_name/aset gagal load)
$G --headless --path . --import

# 2) Autotest logika (kontrak API Mechanics: get_state/debug_*/reset_run/start_run)
$G --headless --path . --script res://tests/autotest.gd; echo "exit=$?"
# Lulus: baris "AUTOTEST_PASS checks=... state={...}" dan exit=0.
# Gagal: "AUTOTEST_FAIL reason: ..." per cek + exit=1.
# Exit code Godot tidak mencerminkan SCRIPT ERROR, jadi sekalian saring log:
$G --headless --path . --script res://tests/autotest.gd > /tmp/pl-autotest.log 2>&1
grep -nE "SCRIPT ERROR|^ERROR:|AUTOTEST_" /tmp/pl-autotest.log

# 3) Screenshot QC dua ukuran HP landscape (headless tidak me-render,
#    jadi pakai Xvfb; konvensi proyek sebelumnya: argumen user --screenshot,
#    game menyimpan PNG lalu quit sendiri)
xvfb-run $G --path . --resolution 844x390 -- --screenshot
xvfb-run $G --path . --resolution 740x360 -- --screenshot
```

Catatan screenshot: mode `-- --screenshot` adalah kontrak yang perlu
disediakan Mechanics (simpan PNG state gameplay deterministik, lalu quit),
mengikuti konvensi Abu Lentera. Kalau mode itu belum ada, catat sebagai
blocker QA — jangan klaim screenshot sudah diperiksa. Fallback darurat
untuk melihat frame apa adanya (game harus sudah auto-mulai):

```bash
mkdir -p build/movie-844
xvfb-run $G --path . --resolution 844x390 \
  --write-movie build/movie-844/frame.png --fixed-fps 30 --quit-after 120
# ambil frame terakhir build/movie-844/frame*.png sebagai bahan cek visual
```

## Checklist walkthrough (pemain touchscreen baru)

Jalankan urut, sebagai orang yang baru pertama kali membuka game, tanpa
pengetahuan dari kode. Tandai tiap baris lulus/gagal + bukti (screenshot/
log) bila gagal.

### Mulai
- [ ] Layar pertama langsung menunjukkan tujuan: kunang-kunang, lentera
      tengah, dan bayangan terbaca sebagai tiga hal penting dalam ±3 detik.
- [ ] Tombol mulai (bila ada) besar, satu fungsi, tidak tertutup elemen lain;
      sekali tap langsung masuk gameplay, tidak ada modal bertumpuk.
- [ ] Skor, nyawa, dan indikator bawaan terbaca sekilas di tepi layar;
      tidak ada teks penjelasan panjang (text diet).

### Gerak (analog kiri)
- [ ] Analog kiri muncul/aktif di area kiri, mengikuti jempol dengan nyaman,
      karakter bergerak ke 8 arah sesuai dorongan; lepas = berhenti.
- [ ] Tidak ada tap-to-move: menyentuh arena tidak menggerakkan karakter.
- [ ] Karakter tidak bisa keluar arena / menembus tepi; tidak tersangkut
      di lentera tengah.
- [ ] Analog tidak menutupi kunang-kunang/bayangan yang sedang dikejar
      secara permanen; tengah layar tetap bersih.

### Dash (tombol kanan)
- [ ] Tombol Dash di kanan, cukup besar untuk jempol, label/ikon jelas,
      tidak tumpang tindih analog atau HUD.
- [ ] Tap Dash = lonjakan cepat searah gerak (atau arah hadap terakhir),
      terasa responsif, ada feedback visual; cooldown (bila ada) terbaca
      tanpa teks (mis. tombol meredup/mengisi).
- [ ] Spam Dash tidak membuat karakter keluar arena, tembus dinding,
      atau nyangkut; Dash sambil diam tidak error.

### Ambil kunang-kunang
- [ ] Menyentuh kunang-kunang = terambil, ada feedback jelas (suara/
      partikel/indikator bawaan naik) dalam frame yang sama.
- [ ] Indikator bawaan selalu cocok dengan jumlah yang benar-benar dibawa.
- [ ] Kunang-kunang berikutnya muncul di tempat terjangkau (tidak di dalam
      lentera/dinding/di luar arena) dan terlihat jelas dari jauh.

### Antar ke lentera
- [ ] Masuk area lentera tengah sambil membawa = skor naik, bawaan turun/
      kosong, feedback skor terlihat tanpa menutupi tengah layar lama-lama.
- [ ] Masuk lentera tanpa membawa apa-apa tidak menambah skor, tidak error.
- [ ] Setelah antar, putaran berlanjut mulus: kunang-kunang baru tersedia,
      pemain langsung tahu harus ke mana lagi.

### Bayangan & kena
- [ ] Bayangan mengejar pemain dan terasa makin cepat tiap putaran/skor
      naik, tapi awal permainan masih adil untuk pemain baru.
- [ ] Bayangan tidak spawn persis di atas pemain; ada jeda aman di awal
      run dan setelah kena (tidak kena beruntun dalam sekejap).
- [ ] Kena bayangan = nyawa berkurang tepat 1, feedback kena jelas
      (kedip/getar/suara), bawaan berperilaku konsisten (hilang/bertahan —
      sesuai desain, dan terbaca oleh pemain).
- [ ] HUD nyawa selalu cocok dengan nyawa sebenarnya.

### Game over & main lagi
- [ ] Nyawa habis = permainan berhenti dengan jelas, skor akhir tampil,
      tidak ada elemen gameplay yang masih bisa digerakkan di belakang panel.
- [ ] Tombol main lagi sekali tap = run baru bersih: skor 0, nyawa penuh,
      bawaan kosong, posisi pemain/bayangan reset, kecepatan bayangan
      kembali ke awal.
- [ ] Main lagi berkali-kali berturut-turut tidak menumpuk kunang-kunang,
      bayangan, notifikasi, atau menurunkan fps secara terlihat.

## Cek cropping & UI (844×390 dan 740×360)

Periksa screenshot kedua ukuran, bukan hanya satu:

- [ ] Tidak ada elemen terpotong di tepi: analog, Dash, skor, nyawa,
      bawaan, tombol mulai/main lagi utuh di kedua ukuran.
- [ ] Tidak ada elemen tumpang tindih (HUD vs kontrol vs panel) di 740×360
      yang lebih sempit; teks tidak meluber keluar tombol/panel.
- [ ] Tengah layar bersih: hanya lentera + arena; notifikasi kecil di tepi
      atas, maksimal satu-dua, hilang sendiri, tidak untuk hal yang tidak ada.
- [ ] Satu informasi satu tempat: skor/nyawa/bawaan tidak diduplikasi di
      dua sudut layar.
- [ ] Ukuran sentuh: analog dan Dash nyaman untuk jempol di 740×360,
      jarak antar tombol cukup agar tidak salah tekan.
- [ ] Kontras: kunang-kunang, bayangan, pemain, lentera saling terbaca di
      atas latar; bayangan tidak menyatu dengan latar gelap.
- [ ] Safe area: elemen penting tidak mepet tepi mutlak (notch/gesture bar
      HP), ada margin aman di semua sisi.
- [ ] Orientasi landscape terkunci/terjaga; memutar HP tidak merusak layout
      atau membuat kontrol berpindah sisi.

## Kriteria lulus & laporan defect

Versi boleh diajukan ke Klein bila: autotest `AUTOTEST_PASS` exit 0 tanpa
`SCRIPT ERROR`, screenshot 844×390 + 740×360 sudah dilihat dan lolos cek
cropping/UI, dan walkthrough di atas tidak menyisakan defect blocker
(tujuan tidak jelas, kontrol salah sisi, loop ambil-antar putus, game over/
main lagi macet). Defect kosmetik dicatat, tidak menghalangi, tapi tidak
disembunyikan.

Format laporan defect ke producer (satu defect satu blok):

```text
[blocker|mayor|minor] Judul singkat
Langkah: 1) ... 2) ... 3) ...
Terjadi: ...
Seharusnya: ...
Bukti: path screenshot / baris log / state get_state()
Ukuran layar: 844x390 | 740x360 | HP Klein
```

Catatan asumsi autotest: `player_pos`/`shadow_pos` dianggap koordinat layar
arena (origin kiri-atas, satuan piksel viewport). Bila Mechanics memakai
koordinat dunia lain (mis. origin di tengah), sesuaikan batas arena di
`tests/autotest.gd` dan catat perubahannya di sini — jangan longgarkan cek
diam-diam.
