extends "res://scripts/adegan.gd"
# Zona Kelas 1: Lembah Angka (batu pijakan di sungai).
# Aset:
#   assets/latar_sungai.png            latar bersih
#   assets/ui/*.png                    sprite tupai dan bintang
#   assets/font/LilitaOne-Regular.ttf  font permainan (lisensi OFL, lihat OFL_LilitaOne.txt)
# Papan soal, chip bintang/piala, angka batu, dan tombol bawah digambar dengan kode
# (vektor) supaya tajam di semua ukuran layar dan tidak ada bagian yang terpotong.
# Mekanik: jawaban benar -> tupai loncat ke batu di depannya.
#          jawaban salah -> tupai mundur ke batu di belakangnya.
# Posisi tupai disimpan antar-soal dalam satu pos (static), direset oleh main.gd saat pos dimulai.
# Semua animasi dibuat dengan Tween (tanpa aset tambahan) dan dimulai di _animasi_masuk().

const LATAR := "res://assets/latar_sungai.png" # 1376 x 768
const UI := "res://assets/ui/"
const FONT_ANGKA := "res://assets/font/LilitaOne-Regular.ttf"
const TUPAI_DIAM := UI + "tupai_diam.png"
const TUPAI_SENANG := UI + "tupai_senang.png"
const TUPAI_W := 214.0
const TUPAI_H := 250.0
const RUMAH_KAKI := Vector2(150, 725)     # titik kaki tupai di tepi sungai (posisi 0)
const TINGGI_ANGKA := 0.70                # tinggi angka Lilita One (dalam em), dipakai untuk memusatkan angka

# Titik kaki tupai dan pusat riak untuk tiap batu (urutan 1 sampai 8)
const BATU: Array[Vector2] = [
	Vector2(495, 705), Vector2(666, 618), Vector2(813, 563), Vector2(946, 513),
	Vector2(1066, 423), Vector2(936, 380), Vector2(805, 365), Vector2(708, 339),
]
const BATU_LEBAR: Array[float] = [160.0, 139.0, 131.0, 124.0, 115.0, 105.0, 100.0, 72.0]
const SKALA: Array[float] = [0.60, 0.52, 0.49, 0.46, 0.43, 0.39, 0.37, 0.27]

# Pusat PERMUKAAN ATAS tiap batu (diukur dari latar_sungai.png), tempat angka diletakkan.
# Batu ke-8 sebagian tertutup pagar, jadi pusatnya dihitung dari bagian yang terlihat.
const PUSAT_ANGKA: Array[Vector2] = [
	Vector2(497, 695), Vector2(665, 605), Vector2(811, 549), Vector2(948, 502),
	Vector2(1067, 415), Vector2(938, 373), Vector2(806, 356), Vector2(710, 333),
]
# Tinggi angka dibuat sekitar dua pertiga tinggi permukaan atas batu
const UKURAN_ANGKA: Array[int] = [56, 51, 44, 44, 38, 35, 33, 24]

# Titik di air tempat kilau bintang muncul
const TITIK_KILAU: Array[Vector2] = [
	Vector2(585, 650), Vector2(700, 545), Vector2(745, 655), Vector2(560, 545),
	Vector2(835, 490), Vector2(650, 455), Vector2(900, 600), Vector2(620, 700),
]

# Posisi elemen UI (ukuran layar acuan 1376 x 768)
const AREA_CHIP_BINTANG := Rect2(12, 8, 236, 66)
const AREA_CHIP_PIALA := Rect2(1128, 8, 236, 66)
const AREA_PAPAN := Rect2(1112, 346, 256, 322)
const PUSAT_TEKS_PAPAN := Vector2(1244, 439)   # = AREA_PAPAN.position + pusat muka papan (132, 93)
const UKURAN_TEKS_PAPAN := Vector2(200, 126)   # area isi di dalam muka papan (nilai di luar ini dipotong)
const AREA_KEMBALI := Rect2(785, 688, 185, 70)
const AREA_HELP := Rect2(980, 688, 185, 70)
const AREA_HINT := Rect2(1175, 688, 185, 70)

static var posisi := 0   # 0 = tepi sungai, 1 sampai 8 = nomor batu
static var soal_ke := 0      # nomor soal sekarang (mulai 0), diisi main.gd sebelum setup
static var soal_total := 5   # jumlah soal dalam pos, diisi main.gd sebelum setup
static var bintang_lalu := -1
static var piala_lalu := -1

var squirrel: TextureRect
var papan: Control
var banner_node: PanelContainer
var bacakan_btn: Button
var chip_bintang: ChipHud
var chip_piala: ChipHud
var option_buttons: Array[Button] = []
var angka_label: Array[Control] = []
var busy := false
var idle_tween: Tween
var pulse_tween: Tween

# ---------- Komponen gambar kode ----------

# Angka yang digambar langsung: pusat angka (bukan pusat kotak teks) tepat di tengah kontrol,
# sehingga angka selalu persis di tengah permukaan batu.
class AngkaGambar extends Control:
	var teks := "":
		set(v):
			teks = v
			queue_redraw()
	var ukuran := 40
	var huruf: Font
	var warna_isi := Color.WHITE
	var warna_tepi := Color("#6a3a14")
	var tebal_tepi := 6
	var warna_bayang := Color(0, 0, 0, 0.30)
	var geser_bayang := 3.0

	func _draw() -> void:
		if huruf == null or teks == "":
			return
		var lebar := huruf.get_string_size(teks, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran).x
		var dasar := Vector2((size.x - lebar) / 2.0, size.y / 2.0 + float(ukuran) * 0.70 / 2.0 + 1.0)
		draw_string_outline(huruf, dasar + Vector2(0, geser_bayang), teks, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran, tebal_tepi, warna_bayang)
		draw_string_outline(huruf, dasar, teks, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran, tebal_tepi, warna_tepi)
		draw_string(huruf, dasar, teks, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran, warna_isi)

# Isi papan soal (buah, angka, tanda operasi). Setiap emoji dan setiap kata diperlakukan sebagai
# satu "atom" yang ditata sendiri: ukuran huruf dipilih yang terbesar yang masih muat di muka papan,
# baris dibungkus dan dipusatkan, dan kontrol ini memotong (clip) isinya, sehingga tidak ada
# yang bisa keluar dari papan walaupun lebar emoji di perangkat berbeda-beda.
class IsiPapan extends Control:
	const UKURAN_MAKS := 72
	const UKURAN_MIN := 14
	const UKURAN_SATU_BARIS := 34  # ukuran terkecil yang masih diterima agar isi tetap satu baris
	const TINGGI_BARIS := 1.24     # tinggi satu baris (kali ukuran huruf)
	const LEBAR_EMOJI := 1.20      # lebar satu emoji (kali ukuran huruf), dipakai bila pengukuran lebih kecil
	const TEPI := 6.0              # ruang kosong di dalam area

	var teks := ""
	var huruf: Font
	var warna_isi := Color("#5b2d10")
	var warna_tepi := Color("#ffe9b8")
	var atom: Array = []           # tiap elemen: {"t": String, "e": bool}
	var ukuran_pakai := 20
	var baris_pakai: Array = []    # tiap elemen: {"idx": Array, "w": float}

	func _init() -> void:
		clip_contents = true

	static func _emoji(kode: int) -> bool:
		return kode >= 0x1F000 or (kode >= 0x2600 and kode <= 0x27BF) or (kode >= 0x2B00 and kode <= 0x2BFF)

	func _urai() -> Array:
		var hasil: Array = []
		var kini := ""
		for i in teks.length():
			var k := teks.unicode_at(i)
			if k == 0x20 or k == 0x09 or k == 0x0A or k == 0x00A0:
				if kini != "":
					hasil.append({"t": kini, "e": false})
					kini = ""
			elif k == 0xFE0F or k == 0x200D:
				# penyambung emoji: menempel pada emoji sebelumnya
				if kini == "" and not hasil.is_empty() and hasil[hasil.size() - 1]["e"]:
					hasil[hasil.size() - 1]["t"] = str(hasil[hasil.size() - 1]["t"]) + char(k)
			elif _emoji(k):
				if kini != "":
					hasil.append({"t": kini, "e": false})
					kini = ""
				hasil.append({"t": char(k), "e": true})
			else:
				kini += char(k)
		if kini != "":
			hasil.append({"t": kini, "e": false})
		return hasil

	func _lebar(a: Dictionary, u: int) -> float:
		if a["e"]:
			var terukur := huruf.get_string_size(str(a["t"]), HORIZONTAL_ALIGNMENT_LEFT, -1, u).x
			return maxf(float(u) * LEBAR_EMOJI, terukur)
		return huruf.get_string_size(str(a["t"]), HORIZONTAL_ALIGNMENT_LEFT, -1, u).x

	func _celah(a: Dictionary, b: Dictionary, u: int) -> float:
		if a["e"] and b["e"]:
			return float(u) * 0.10
		return float(u) * 0.30

	# Membungkus atom ke dalam baris selebar w_maks
	func _bungkus(u: int, w_maks: float) -> Array:
		var hasil: Array = []
		var idx: Array = []
		var lebar_baris := 0.0
		for i in atom.size():
			var lebar_a := _lebar(atom[i], u)
			if idx.is_empty():
				idx = [i]
				lebar_baris = lebar_a
				continue
			var tambah := _celah(atom[i - 1], atom[i], u) + lebar_a
			if lebar_baris + tambah > w_maks:
				hasil.append({"idx": idx, "w": lebar_baris})
				idx = [i]
				lebar_baris = lebar_a
			else:
				idx.append(i)
				lebar_baris += tambah
		if not idx.is_empty():
			hasil.append({"idx": idx, "w": lebar_baris})
		return hasil

	func _terlebar(baris: Array) -> float:
		var m := 0.0
		for b in baris:
			m = maxf(m, float(b["w"]))
		return m

	# Memilih ukuran terbesar yang muat, lalu menyeimbangkan panjang baris
	func susun() -> void:
		atom = _urai()
		baris_pakai = []
		if atom.is_empty() or huruf == null:
			queue_redraw()
			return
		var w_maks := size.x - TEPI * 2.0
		var h_maks := size.y - TEPI * 2.0
		var u := UKURAN_MAKS
		# persamaan dan deretan angka lebih enak dibaca dalam satu baris, selama hurufnya tidak terlalu kecil
		var satu_baris := false
		if atom.size() > 1:
			var v := UKURAN_MAKS
			while v >= UKURAN_SATU_BARIS:
				var c1 := _bungkus(v, w_maks)
				if c1.size() == 1 and float(v) * TINGGI_BARIS <= h_maks and _terlebar(c1) <= w_maks + 0.5:
					u = v
					satu_baris = true
					break
				v -= 2
		while not satu_baris and u > UKURAN_MIN:
			var coba := _bungkus(u, w_maks)
			if float(coba.size()) * float(u) * TINGGI_BARIS <= h_maks and _terlebar(coba) <= w_maks + 0.5:
				break
			u -= 2
		ukuran_pakai = maxi(u, UKURAN_MIN)
		var rapat := _bungkus(ukuran_pakai, w_maks)
		if rapat.size() > 1:
			# cari lebar terkecil yang tetap menghasilkan jumlah baris yang sama
			var rendah := 0.0
			var tinggi := w_maks
			for k in 14:
				var tengah := (rendah + tinggi) / 2.0
				if _bungkus(ukuran_pakai, tengah).size() <= rapat.size():
					tinggi = tengah
				else:
					rendah = tengah
			var seimbang := _bungkus(ukuran_pakai, tinggi)
			if seimbang.size() == rapat.size() and _terlebar(seimbang) <= w_maks + 0.5:
				rapat = seimbang
		baris_pakai = rapat
		queue_redraw()

	func _draw() -> void:
		if baris_pakai.is_empty() or huruf == null:
			return
		var u := ukuran_pakai
		var tinggi_baris := float(u) * TINGGI_BARIS
		var y0 := (size.y - tinggi_baris * float(baris_pakai.size())) / 2.0
		var tebal := maxi(3, int(float(u) / 9.0))
		for r in baris_pakai.size():
			var b: Dictionary = baris_pakai[r]
			var idx: Array = b["idx"]
			var x := (size.x - float(b["w"])) / 2.0
			var pusat_y := y0 + tinggi_baris * (float(r) + 0.5)
			var dasar_y := pusat_y + float(u) * 0.35
			for n in idx.size():
				var a: Dictionary = atom[idx[n]]
				var lebar_a := _lebar(a, u)
				var t := str(a["t"])
				if a["e"]:
					# emoji dipusatkan pada selnya
					var asli := huruf.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, u).x
					draw_string(huruf, Vector2(x + (lebar_a - asli) / 2.0, dasar_y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, u, Color.WHITE)
				else:
					var p := Vector2(x, dasar_y)
					draw_string_outline(huruf, p + Vector2(0, 2), t, HORIZONTAL_ALIGNMENT_LEFT, -1, u, tebal, Color(0, 0, 0, 0.18))
					draw_string_outline(huruf, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, u, tebal, warna_tepi)
					draw_string(huruf, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, u, warna_isi)
				x += lebar_a
				if n < idx.size() - 1:
					x += _celah(a, atom[idx[n + 1]], u)

# Chip bintang / piala di pojok atas. Ikon digambar utuh di dalam kontrol (tidak ada yang terpotong).
class ChipHud extends Control:
	var jenis := "bintang"
	var ikon: Texture2D
	var huruf: Font
	var angka := "0":
		set(v):
			angka = v
			queue_redraw()
	var pop := 1.0:
		set(v):
			pop = v
			queue_redraw()

	func _draw() -> void:
		var tengah_y := size.y / 2.0
		var pil := Rect2(30, tengah_y - 22, size.x - 32, 44)
		var kotak := StyleBoxFlat.new()
		kotak.bg_color = Color("#8a5a34")
		kotak.set_corner_radius_all(22)
		kotak.set_border_width_all(4)
		kotak.border_color = Color("#4a2712")
		kotak.shadow_color = Color(0, 0, 0, 0.30)
		kotak.shadow_size = 5
		kotak.shadow_offset = Vector2(0, 3)
		draw_style_box(kotak, pil)
		var kilau := StyleBoxFlat.new()
		kilau.bg_color = Color(1, 1, 1, 0.16)
		kilau.set_corner_radius_all(6)
		draw_style_box(kilau, Rect2(pil.position + Vector2(40, 6), Vector2(pil.size.x - 56, 7)))

		# ikon (membesar sedikit saat angka berubah)
		var pusat_ikon := Vector2(36, tengah_y)
		var skala_ikon := 1.0 + (pop - 1.0) * 0.5
		if jenis == "bintang":
			if ikon != null:
				var w := 58.0 * skala_ikon
				var h := 56.0 * skala_ikon
				draw_texture_rect(ikon, Rect2(pusat_ikon - Vector2(w, h) / 2.0, Vector2(w, h)), false)
		else:
			_piala(pusat_ikon, 28.0 * skala_ikon)

		# angka, dipusatkan di sisa ruang pil (tinggi angka tepat di tengah pil)
		var ukuran := 36.0
		var lebar := huruf.get_string_size(angka, HORIZONTAL_ALIGNMENT_LEFT, -1, int(ukuran)).x
		if lebar > 132.0:
			ukuran = ukuran * 132.0 / lebar
		ukuran = ukuran * pop
		var u := int(round(ukuran))
		var lebar_akhir := huruf.get_string_size(angka, HORIZONTAL_ALIGNMENT_LEFT, -1, u).x
		var pusat_x := (72.0 + size.x - 14.0) / 2.0
		var dasar := Vector2(pusat_x - lebar_akhir / 2.0, tengah_y + ukuran * 0.70 / 2.0)
		draw_string_outline(huruf, dasar + Vector2(0, 2), angka, HORIZONTAL_ALIGNMENT_LEFT, -1, u, 8, Color(0, 0, 0, 0.30))
		draw_string_outline(huruf, dasar, angka, HORIZONTAL_ALIGNMENT_LEFT, -1, u, 8, Color("#3b1c0a"))
		draw_string(huruf, dasar, angka, HORIZONTAL_ALIGNMENT_LEFT, -1, u, Color.WHITE)

	func _poli(titik: Array, c: Vector2, r: float, isi: Color, tepi: Color, tebal: float = 2.5) -> void:
		var p := PackedVector2Array()
		for t in titik:
			p.append(c + Vector2(t[0], t[1]) * r)
		draw_colored_polygon(p, isi)
		var garis := p.duplicate()
		garis.append(p[0])
		draw_polyline(garis, tepi, tebal, true)

	# Piala emas, semua bagian berada dalam jari-jari r dari pusat c
	func _piala(c: Vector2, r: float) -> void:
		var tepi := Color("#7a4208")
		var emas := Color("#ffc61f")
		var emas_gelap := Color("#e39a0b")
		var emas_terang := Color("#fff0a0")
		# gagang kiri dan kanan
		for s in [-1.0, 1.0]:
			var pusat_gagang := c + Vector2(s * 0.60, -0.30) * r
			var a1 := -PI / 2.0 if s > 0.0 else PI / 2.0
			var a2 := PI / 2.0 if s > 0.0 else PI * 1.5
			draw_arc(pusat_gagang, 0.28 * r, a1, a2, 20, tepi, 0.24 * r, true)
			draw_arc(pusat_gagang, 0.28 * r, a1, a2, 20, emas_gelap, 0.13 * r, true)
		# kaki dan alas
		var kaki := Rect2(c + Vector2(-0.12, 0.38) * r, Vector2(0.24, 0.34) * r)
		draw_rect(kaki, emas_gelap)
		draw_rect(kaki, tepi, false, 2.0)
		var alas := Rect2(c + Vector2(-0.46, 0.68) * r, Vector2(0.92, 0.24) * r)
		draw_rect(alas, emas)
		draw_rect(alas, tepi, false, 2.5)
		draw_rect(Rect2(alas.position + Vector2(3, 3), Vector2(alas.size.x - 6, alas.size.y * 0.3)), emas_terang)
		# mangkuk
		var kanan: Array = []
		var kiri: Array = []
		for k in 13:
			var t := float(k) / 12.0
			var x := 0.16 + 0.46 * cos(t * PI / 2.0)
			var y := -0.80 + 1.25 * t
			kanan.append([x, y])
			kiri.append([-x, y])
		kiri.reverse()
		var mangkuk: Array = kanan + kiri
		_poli(mangkuk, c, r, emas, tepi, 3.0)
		# pantulan cahaya di sisi kiri mangkuk
		draw_line(c + Vector2(-0.42, -0.62) * r, c + Vector2(-0.22, 0.12) * r, emas_terang, 0.11 * r, true)
		# bibir mangkuk
		var bibir := Rect2(c + Vector2(-0.68, -0.90) * r, Vector2(1.36, 0.16) * r)
		draw_rect(bibir, emas_terang)
		draw_rect(bibir, tepi, false, 2.5)
		# bintang kecil di mangkuk
		var bintang: Array = []
		for k in 10:
			var rr := 0.26 if k % 2 == 0 else 0.11
			var a := -PI / 2.0 + TAU * float(k) / 10.0
			bintang.append([cos(a) * rr, sin(a) * rr - 0.22])
		_poli(bintang, c, r, Color("#fff6c0"), emas_gelap, 1.6)

# Papan petunjuk kayu (muka papan, tiang, rumput, bunga) digambar vektor supaya tepinya rapi
class PapanGambar extends Control:
	const PX := 132.0   # sumbu tengah muka papan dan tiang

	func _rr(rect: Rect2, r: float, seg: int = 8) -> PackedVector2Array:
		var p := PackedVector2Array()
		var sudut := [
			[Vector2(rect.end.x - r, rect.position.y + r), -PI / 2.0],
			[Vector2(rect.end.x - r, rect.end.y - r), 0.0],
			[Vector2(rect.position.x + r, rect.end.y - r), PI / 2.0],
			[Vector2(rect.position.x + r, rect.position.y + r), PI],
		]
		for s in sudut:
			for k in seg + 1:
				var a: float = s[1] + (PI / 2.0) * float(k) / float(seg)
				p.append(s[0] + Vector2(cos(a), sin(a)) * r)
		return p

	func _elips(pusat: Vector2, jari: Vector2, warna: Color) -> void:
		var p := PackedVector2Array()
		for k in 28:
			var a := TAU * float(k) / 28.0
			p.append(pusat + Vector2(cos(a) * jari.x, sin(a) * jari.y))
		draw_colored_polygon(p, warna)

	# cakram dengan tepi halus (draw_circle tidak anti-alias)
	func _disk(c: Vector2, r: float, warna: Color) -> void:
		draw_arc(c, r * 0.5, 0.0, TAU, 24, warna, r, true)

	func _daun(dasar: Vector2, derajat: float, panjang: float, lebar: float, warna: Color) -> void:
		var sudut := deg_to_rad(derajat)
		var arah := Vector2(cos(sudut), sin(sudut))
		var tegak := Vector2(-arah.y, arah.x)
		var kiri := PackedVector2Array()
		var kanan := PackedVector2Array()
		for k in 9:
			var t := float(k) / 8.0
			var pusat := dasar + arah * panjang * t + tegak * sin(t * PI) * panjang * 0.10
			var tebal := lebar * sin(PI * pow(t, 0.8)) * 0.5
			kiri.append(pusat + tegak * tebal)
			kanan.append(pusat - tegak * tebal)
		kanan.reverse()
		kiri.append_array(kanan)
		draw_colored_polygon(kiri, warna)
		kiri.append(kiri[0])
		draw_polyline(kiri, Color("#1b6120"), 2.0, true)

	func _bunga(c: Vector2, r: float, kelopak: Color, tepi: Color, tengah: Color) -> void:
		for k in 5:
			var a := TAU * float(k) / 5.0 - PI / 2.0
			_disk(c + Vector2(cos(a), sin(a)) * r * 0.95, r * 0.62 + 1.6, tepi)
		_disk(c, r * 0.8 + 1.6, tepi)
		for k in 5:
			var a := TAU * float(k) / 5.0 - PI / 2.0
			_disk(c + Vector2(cos(a), sin(a)) * r * 0.95, r * 0.62, kelopak)
		_disk(c, r * 0.8, kelopak)
		_disk(c, r * 0.46, tengah)

	func _draw() -> void:
		var coklat_tua := Color("#5a2f12")
		var dasar_y := size.y - 24.0
		# tiang
		var tiang := Rect2(PX - 28.0, 170.0, 56.0, dasar_y - 170.0)
		draw_rect(tiang, Color("#cf8a48"))
		draw_rect(Rect2(tiang.position.x + 36.0, tiang.position.y, 20.0, tiang.size.y), Color("#b97636"))
		draw_rect(Rect2(tiang.position.x + 8.0, tiang.position.y, 5.0, tiang.size.y), Color(1, 1, 1, 0.18))
		for gx in [20.0, 31.0, 44.0]:
			draw_line(Vector2(tiang.position.x + gx, tiang.position.y + 18.0), Vector2(tiang.position.x + gx + 1.5, tiang.end.y - 24.0), Color(0.35, 0.17, 0.05, 0.35), 2.0, true)
		draw_rect(tiang, coklat_tua, false, 4.0)
		# muka papan: gradasi kayu dengan sudut membulat
		var muka := Rect2(18, 4, 228, 178)
		var titik := _rr(muka, 22.0)
		var warna := PackedColorArray()
		for t in titik:
			var f := clampf((t.y - muka.position.y) / muka.size.y, 0.0, 1.0)
			warna.append(Color("#f7b35e").lerp(Color("#e1923f"), f))
		draw_polygon(titik, warna)
		# sambungan papan (tiga lembar) dan kilau tepinya
		for sy in [63.0, 122.0]:
			draw_line(Vector2(muka.position.x + 6.0, sy), Vector2(muka.end.x - 6.0, sy), Color("#a85f20", 0.75), 3.0, true)
			draw_line(Vector2(muka.position.x + 6.0, sy + 3.5), Vector2(muka.end.x - 6.0, sy + 3.5), Color("#ffd793", 0.55), 2.0, true)
		# serat kayu halus
		var serat := [
			[30.0, 24.0, 60.0], [150.0, 40.0, 70.0], [60.0, 84.0, 80.0], [168.0, 100.0, 50.0],
			[36.0, 142.0, 56.0], [140.0, 158.0, 80.0],
		]
		for s in serat:
			var garis := PackedVector2Array()
			for k in 7:
				var x: float = s[0] + s[2] * float(k) / 6.0
				garis.append(Vector2(x, s[1] + sin(float(k) * 0.9) * 1.6))
			draw_polyline(garis, Color(0.55, 0.28, 0.08, 0.22), 2.0, true)
		# garis tepi dan sorot dalam
		var tepi := titik.duplicate()
		tepi.append(titik[0])
		draw_polyline(tepi, coklat_tua, 5.0, true)
		var dalam := _rr(Rect2(muka.position + Vector2(6, 6), muka.size - Vector2(12, 12)), 17.0)
		dalam.append(dalam[0])
		draw_polyline(dalam, Color(1, 1, 1, 0.22), 2.0, true)
		# paku
		for pk in [Vector2(36, 22), Vector2(228, 22), Vector2(36, 164), Vector2(228, 164)]:
			_disk(pk + Vector2(0, 1.5), 5.5, Color(0.25, 0.1, 0.02, 0.5))
			_disk(pk, 5.0, Color("#7a4a22"))
			_disk(pk + Vector2(-1.5, -1.5), 1.8, Color("#d9a56a"))
		# gundukan rumput yang menutupi dasar tiang
		var pusat_g := Vector2(PX, dasar_y)
		var rx := 84.0
		var ry := 19.0
		var gundukan := PackedVector2Array()
		for k in 40:
			var a := TAU * float(k) / 40.0
			gundukan.append(pusat_g + Vector2(cos(a) * rx, sin(a) * ry))
		draw_colored_polygon(gundukan, Color("#46aa38"))
		var atas := PackedVector2Array()
		for k in 21:
			var a := PI + PI * float(k) / 20.0
			atas.append(pusat_g + Vector2(cos(a) * (rx - 8.0), sin(a) * (ry - 5.0)))
		draw_polyline(atas, Color("#7fd957", 0.8), 3.0, true)
		gundukan.append(gundukan[0])
		draw_polyline(gundukan, Color("#1f6a22"), 3.0, true)
		# daun rapat di sepanjang tepi atas gundukan: belakang dulu, depan kemudian
		var hijau := [Color("#2f9a2d"), Color("#3fae35"), Color("#62cc43")]
		var n_daun := 15
		for lapis in 2:
			for i in n_daun:
				var f := float(i) / float(n_daun - 1)            # 0 (kiri) sampai 1 (kanan)
				var dx := lerpf(-rx + 10.0, rx - 10.0, f)
				var tinggi_tepi := ry * sqrt(maxf(0.0, 1.0 - pow(dx / rx, 2.0)))
				var sudut := -90.0 + (f - 0.5) * 100.0 + (6.0 if (i + lapis) % 2 == 0 else -6.0)
				var panjang := (38.0 if lapis == 0 else 26.0) + float((i * 7) % 9)
				var lebar := 17.0 if lapis == 0 else 13.0
				_daun(Vector2(PX + dx, dasar_y - tinggi_tepi * 0.7), sudut, panjang, lebar, hijau[(i + lapis) % 3])
		# bunga
		_bunga(Vector2(PX - 52.0, dasar_y - 20.0), 9.0, Color("#ff8fb5"), Color("#b0507a"), Color("#ffd84a"))
		_bunga(Vector2(PX + 50.0, dasar_y - 18.0), 9.0, Color.WHITE, Color("#8a7f95"), Color("#ffb52e"))
		_bunga(Vector2(PX + 4.0, dasar_y - 4.0), 7.0, Color("#ffd04a"), Color("#b07a12"), Color("#ff8a3a"))

# Ikon kecil di tombol bawah (panah, tanda tanya, lampu)
class IkonTombol extends Control:
	var jenis := "kembali"
	var huruf: Font
	var warna_tepi := Color("#1d5a1b")

	func _disk(c: Vector2, d: float, warna: Color) -> void:   # d = diameter; tepi halus
		draw_arc(c, d * 0.25, 0.0, TAU, 24, warna, d * 0.5, true)

	func _draw() -> void:
		var c := size / 2.0
		if jenis == "kembali":
			var pts := PackedVector2Array([
				c + Vector2(-15, 0), c + Vector2(-1, -14), c + Vector2(-1, -6),
				c + Vector2(15, -6), c + Vector2(15, 6), c + Vector2(-1, 6), c + Vector2(-1, 14),
			])
			draw_colored_polygon(pts, Color.WHITE)
			var garis := pts.duplicate()
			garis.append(pts[0])
			draw_polyline(garis, warna_tepi, 2.5, true)
		elif jenis == "tanya":
			_disk(c, 33.0, warna_tepi)
			_disk(c, 29.0, Color.WHITE)
			var u := 24
			var lebar := huruf.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, u).x
			draw_string(huruf, Vector2(c.x - lebar / 2.0, c.y + float(u) * 0.70 / 2.0), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, u, warna_tepi)
		else:
			var bola := c + Vector2(0, -4)
			_disk(bola, 27.0, Color("#9a6208"))
			_disk(bola, 23.0, Color("#ffe15a"))
			_disk(bola + Vector2(-4, -4), 7.0, Color(1, 1, 1, 0.75))
			var leher := Rect2(c + Vector2(-6, 8), Vector2(12, 7))
			draw_rect(leher, Color("#c9ced6"))
			draw_rect(leher, Color("#9a6208"), false, 2.0)

# ---------- Pembantu ----------

func _tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null

func _font() -> Font:
	if ResourceLoader.exists(FONT_ANGKA):
		return load(FONT_ANGKA) as Font
	return ThemeDB.fallback_font

func _sprite(path: String, area: Rect2, parent: Control) -> TextureRect:
	var t := TextureRect.new()
	t.texture = _tex(path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(parent, t, area)
	return t

# Label yang selalu berpusat di titik tertentu (tidak bergeser walau teksnya lebih tinggi dari kotak)
func _center_label(value: String, font_size: int, color: Color, center: Vector2, box: Vector2, parent: Control) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	l.grow_vertical = Control.GROW_DIRECTION_BOTH
	parent.add_child(l)
	l.size = box
	l.position = center - box / 2.0
	l.pivot_offset = box / 2.0
	return l

# Gaya teks permainan: font bulat tebal, garis tepi, dan bayangan
func _gaya_angka(l: Label, isi: Color, tepi: Color, tebal_tepi: int) -> void:
	l.add_theme_font_override("font", _font())
	l.add_theme_color_override("font_color", isi)
	l.add_theme_color_override("font_outline_color", tepi)
	l.add_theme_constant_override("outline_size", tebal_tepi)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.35))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 3)
	l.add_theme_constant_override("shadow_outline_size", tebal_tepi)

func _skala(n: Control, nilai: float, lama: float = 0.12) -> void:
	if not n.is_inside_tree():
		return
	n.create_tween().tween_property(n, "scale", Vector2(nilai, nilai), lama).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# ---------- Penyusunan layar ----------

func setup(new_task: Dictionary, title: String) -> void:
	task = new_task
	size = Vector2(LEBAR, TINGGI)

	# seluruh teks di zona ini memakai font permainan
	var tema := Theme.new()
	tema.default_font = _font()
	theme = tema

	var background := TextureRect.new()
	background.texture = _tex(LATAR)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(self, background, Rect2(0, 0, LEBAR, TINGGI))

	board = Control.new()
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(self, board, Rect2(0, 0, LEBAR, TINGGI))
	_build_scene()

	# chip bintang dan piala (digambar utuh dengan kode)
	chip_bintang = _buat_chip("bintang", AREA_CHIP_BINTANG)
	chip_piala = _buat_chip("piala", AREA_CHIP_PIALA)
	# adegan.gd mengharapkan Label; sediakan label tersembunyi agar tidak ada referensi kosong
	star_label = Label.new()
	trophy_label = Label.new()
	star_label.visible = false
	trophy_label.visible = false
	add_child(star_label)
	add_child(trophy_label)

	_build_banner(title)

	message_box = PanelContainer.new()
	message_box.add_theme_stylebox_override("panel", _style(Color("#fff6dc"), Color("#9a6339")))
	_put(self, message_box, Rect2(338, 208, 700, 74))
	message = _text("", 17)
	message_box.add_child(message)
	message_box.visible = false

	_tombol_kilap("KEMBALI", Color("#3cb53a"), "kembali", AREA_KEMBALI, func(): kembali.emit())
	_tombol_kilap("BANTUAN", Color("#2b8fe0"), "tanya", AREA_HELP, _show_help)
	_tombol_kilap("PETUNJUK", Color("#f0a81c"), "lampu", AREA_HINT, _show_hint)

	# animasi dimulai setelah layar masuk ke pohon scene
	call_deferred("_animasi_masuk")

func _buat_chip(jenis: String, area: Rect2) -> ChipHud:
	var c := ChipHud.new()
	c.jenis = jenis
	c.huruf = _font()
	c.ikon = _tex(UI + "bintang.png")
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(self, c, area)
	return c

func set_score(stars: int, trophies: int) -> void:
	chip_bintang.angka = str(stars)
	chip_piala.angka = str(trophies)
	if bintang_lalu != -1 and bintang_lalu != stars:
		_pop(chip_bintang)
	if piala_lalu != -1 and piala_lalu != trophies:
		_pop(chip_piala)
	bintang_lalu = stars
	piala_lalu = trophies

func _pop(c: ChipHud) -> void:
	if not c.is_inside_tree():
		return
	var t := c.create_tween()
	t.tween_property(c, "pop", 1.35, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(c, "pop", 1.0, 0.2)

func _build_scene() -> void:
	# papan soal. Gambar dan teks dalam satu node supaya bergerak bersama.
	papan = Control.new()
	papan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(board, papan, AREA_PAPAN)
	papan.pivot_offset = Vector2(AREA_PAPAN.size.x / 2.0, AREA_PAPAN.size.y)
	var gambar := PapanGambar.new()
	gambar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(papan, gambar, Rect2(Vector2.ZERO, AREA_PAPAN.size))
	var visual := str(task.get("visual", ""))
	if visual == "":
		visual = str(task["q"])
	_sign_text(visual)
	# angka pada batu: tepat di tengah permukaan atas batu
	for i in BATU.size():
		angka_label.append(_angka_batu(i))
	# tupai
	squirrel = _sprite(TUPAI_DIAM, Rect2(0, 0, TUPAI_W, TUPAI_H), board)
	_place_squirrel(_feet(posisi), _scale(posisi))

func _angka_batu(i: int) -> AngkaGambar:
	var a := AngkaGambar.new()
	a.teks = str(i + 1)
	a.ukuran = UKURAN_ANGKA[i]
	a.huruf = _font()
	a.warna_isi = Color("#fff3c4")
	a.warna_tepi = Color("#6a3a14")
	a.tebal_tepi = maxi(4, int(float(UKURAN_ANGKA[i]) / 6.0))
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var kotak := Vector2(110, 90)
	board.add_child(a)
	a.size = kotak
	a.position = PUSAT_ANGKA[i] - kotak / 2.0
	a.pivot_offset = kotak / 2.0
	return a

# Isi papan: buah, angka, dan tanda dibuat oleh IsiPapan (ditata otomatis dan dipotong di muka papan)
func _sign_text(value: String) -> void:
	var pusat := PUSAT_TEKS_PAPAN - AREA_PAPAN.position
	var isi := IsiPapan.new()
	isi.huruf = _font()
	isi.teks = value
	isi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	papan.add_child(isi)
	isi.size = UKURAN_TEKS_PAPAN
	isi.position = pusat - UKURAN_TEKS_PAPAN / 2.0
	isi.susun()

# Banner soal di langit: judul, pertanyaan, dan tiga pilihan jawaban
func _build_banner(title: String) -> void:
	banner_node = PanelContainer.new()
	banner_node.add_theme_stylebox_override("panel", _style(Color("#fff6dc"), Color("#9a6339")))
	_put(self, banner_node, Rect2(378, 10, 620, 190))
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner_node.add_child(box)
	box.add_child(_text(title, 19, Color("#1f6985")))
	var question := _text(str(task["q"]), 24)
	question.custom_minimum_size.x = 580
	box.add_child(question)
	speak_text = str(task["q"])

	var options: Array = task["opts"].duplicate()
	options.shuffle()
	var longest := 0
	for o in options:
		longest = maxi(longest, str(o).length())
	var wide := longest > 8
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	for o in options:
		var text := str(o)
		var b := Button.new()
		b.text = text
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.custom_minimum_size = Vector2(190 if wide else 150, 58)
		b.add_theme_font_override("font", _font())
		b.add_theme_font_size_override("font_size", 22 if wide else 36)
		for item in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
			b.add_theme_color_override(item, Color.WHITE)
		b.add_theme_color_override("font_outline_color", Color("#4a2712"))
		b.add_theme_constant_override("outline_size", 8)
		_wood_style(b, Color("#8a5a34"))
		b.pressed.connect(_on_option.bind(b, text))
		b.mouse_entered.connect(func():
			b.pivot_offset = b.size / 2.0
			_skala(b, 1.08))
		b.mouse_exited.connect(func(): _skala(b, 1.0))
		row.add_child(b)
		option_buttons.append(b)
	bacakan_btn = _button("BACAKAN", Color("#8862bd"), Rect2(874, 18, 114, 34), _speak, self, 17)

func _wood_box(color: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(26)
	s.set_border_width_all(3)
	s.border_width_bottom = 6
	s.border_color = Color("#5a351a")
	s.set_content_margin_all(6)
	return s

func _wood_style(b: Button, color: Color) -> void:
	b.add_theme_stylebox_override("normal", _wood_box(color))
	b.add_theme_stylebox_override("hover", _wood_box(color.lightened(0.14)))
	b.add_theme_stylebox_override("pressed", _wood_box(color.darkened(0.12)))
	b.add_theme_stylebox_override("disabled", _wood_box(Color("#b9604f")))

# Gaya tombol kilap: tepi bawah tebal seperti tombol permainan, bergeser turun saat ditekan
func _gaya_kilap(warna: Color, ditekan: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = warna
	s.set_corner_radius_all(35)
	s.set_border_width_all(3)
	s.border_width_top = 7 if ditekan else 3
	s.border_width_bottom = 3 if ditekan else 7
	s.border_color = warna.darkened(0.45)
	s.set_content_margin(SIDE_LEFT, 50)
	s.set_content_margin(SIDE_RIGHT, 8)
	s.shadow_color = Color(0, 0, 0, 0.28)
	s.shadow_size = 4
	s.shadow_offset = Vector2(0, 3)
	return s

# Tombol bawah (KEMBALI, BANTUAN, PETUNJUK): membesar saat disentuh, mengecil saat ditekan
func _tombol_kilap(teks: String, warna: Color, jenis: String, area: Rect2, callback: Callable) -> void:
	var b := Button.new()
	b.text = teks
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", _font())
	b.add_theme_font_size_override("font_size", 24)
	for item in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(item, Color.WHITE)
	b.add_theme_color_override("font_outline_color", warna.darkened(0.55))
	b.add_theme_constant_override("outline_size", 7)
	b.add_theme_stylebox_override("normal", _gaya_kilap(warna, false))
	b.add_theme_stylebox_override("hover", _gaya_kilap(warna.lightened(0.10), false))
	b.add_theme_stylebox_override("pressed", _gaya_kilap(warna.darkened(0.06), true))
	b.mouse_entered.connect(func(): _skala(b, 1.08))
	b.mouse_exited.connect(func(): _skala(b, 1.0))
	b.button_down.connect(func(): _skala(b, 0.93, 0.08))
	b.button_up.connect(func(): _skala(b, 1.08))
	b.pressed.connect(func(): bunyi.emit("klik"))
	b.pressed.connect(callback)
	_put(self, b, area)
	b.pivot_offset = area.size / 2.0
	var ikon := IkonTombol.new()
	ikon.jenis = jenis
	ikon.huruf = _font()
	ikon.warna_tepi = warna.darkened(0.55)
	ikon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ikon)
	ikon.size = Vector2(40, 40)
	ikon.position = Vector2(10, area.size.y / 2.0 - 20.0 - 2.0)

# ---------- Animasi ----------

func _animasi_masuk() -> void:
	if not is_inside_tree():
		await tree_entered
	await get_tree().process_frame
	# banner meluncur turun, tombol jawaban muncul satu per satu
	banner_node.position.y = -230.0
	bacakan_btn.position.y = -222.0
	var masuk := create_tween().set_parallel(true)
	masuk.tween_property(banner_node, "position:y", 10.0, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	masuk.tween_property(bacakan_btn, "position:y", 18.0, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in option_buttons.size():
		var b := option_buttons[i]
		b.pivot_offset = b.size / 2.0
		b.scale = Vector2.ZERO
		b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.4).set_delay(0.4 + 0.1 * i).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# papan tumbuh dari tanah lalu bergoyang pelan
	papan.scale = Vector2.ZERO
	papan.create_tween().tween_property(papan, "scale", Vector2.ONE, 0.6).set_delay(0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# angka batu muncul bergantian
	for i in angka_label.size():
		var l := angka_label[i]
		l.scale = Vector2.ZERO
		l.create_tween().tween_property(l, "scale", Vector2.ONE, 0.35).set_delay(0.3 + 0.07 * i).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# tupai melompat kecil saat muncul
	squirrel.scale = Vector2(0.6, 0.6)
	var halo := squirrel.create_tween()
	halo.tween_property(squirrel, "scale", Vector2.ONE, 0.45).set_delay(0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	halo.tween_callback(_idle_mulai)
	# animasi yang berjalan terus: papan, kilau air, pijar batu tujuan
	var tunda := create_tween()
	tunda.tween_interval(0.9)
	tunda.tween_callback(_papan_goyang)
	tunda.tween_callback(_pulse_next)
	var kilau := create_tween().set_loops()
	kilau.tween_interval(0.7)
	kilau.tween_callback(_kilau)

func _papan_goyang() -> void:
	var t := papan.create_tween().set_loops()
	t.tween_property(papan, "rotation", 0.022, 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(papan, "rotation", -0.022, 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

# Tupai bernapas pelan saat diam
func _idle_mulai() -> void:
	_idle_henti()
	idle_tween = squirrel.create_tween().set_loops()
	idle_tween.tween_property(squirrel, "scale", Vector2(1.03, 0.97), 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	idle_tween.tween_property(squirrel, "scale", Vector2(0.985, 1.025), 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _idle_henti() -> void:
	if idle_tween != null:
		idle_tween.kill()
		idle_tween = null
	squirrel.scale = Vector2.ONE

# Angka batu tujuan berdenyut supaya anak tahu ke mana tupai akan loncat
func _pulse_next() -> void:
	if pulse_tween != null:
		pulse_tween.kill()
		pulse_tween = null
	for item in angka_label:
		item.scale = Vector2.ONE
	if posisi >= angka_label.size():
		return
	var tujuan := angka_label[posisi]
	pulse_tween = tujuan.create_tween().set_loops()
	pulse_tween.tween_property(tujuan, "scale", Vector2(1.22, 1.22), 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pulse_tween.tween_property(tujuan, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

# Bintang kecil berkilau di permukaan air
func _kilau() -> void:
	var s := _bintang_kecil(26.0)
	var titik := TITIK_KILAU[randi() % TITIK_KILAU.size()] + Vector2(randf_range(-25.0, 25.0), randf_range(-15.0, 15.0))
	s.position = titik - s.size / 2.0
	s.scale = Vector2.ZERO
	board.add_child(s)
	board.move_child(s, 0)
	var t := s.create_tween()
	t.tween_property(s, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(s, "rotation", 0.8, 0.9)
	t.tween_property(s, "scale", Vector2.ZERO, 0.45).set_trans(Tween.TRANS_SINE)
	t.tween_callback(s.queue_free)

func _bintang_kecil(ukuran: float) -> TextureRect:
	var s := TextureRect.new()
	s.texture = _tex(UI + "bintang.png")
	s.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	s.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.size = Vector2(ukuran, ukuran)
	s.pivot_offset = s.size / 2.0
	return s

# Percikan bintang saat jawaban benar
func _percik(pusat: Vector2, jumlah: int, jauh: float, ukuran: float) -> void:
	for i in jumlah:
		var s := _bintang_kecil(ukuran)
		s.position = pusat - s.size / 2.0
		board.add_child(s)
		var arah := Vector2.from_angle(TAU * float(i) / float(jumlah) + randf() * 0.5)
		var tujuan := pusat + arah * jauh * randf_range(0.7, 1.2) - s.size / 2.0
		var t := s.create_tween().set_parallel(true)
		t.tween_property(s, "position", tujuan, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(s, "rotation", randf_range(-2.5, 2.5), 0.75)
		t.tween_property(s, "modulate:a", 0.0, 0.5).set_delay(0.3)
		t.chain().tween_callback(s.queue_free)

# Riak air yang melebar di sekitar batu
func _riak(pusat: Vector2, lebar: float, tunda: float = 0.0) -> void:
	var p := Panel.new()
	var gaya := StyleBoxFlat.new()
	gaya.bg_color = Color(1, 1, 1, 0.0)
	gaya.set_border_width_all(4)
	gaya.border_color = Color(1, 1, 1, 0.9)
	gaya.set_corner_radius_all(120)
	p.add_theme_stylebox_override("panel", gaya)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size = Vector2(lebar, lebar * 0.38)
	p.pivot_offset = p.size / 2.0
	p.position = pusat - p.size / 2.0
	p.modulate.a = 0.0
	board.add_child(p)
	board.move_child(p, 0)
	var t := p.create_tween().set_parallel(true)
	t.tween_property(p, "modulate:a", 1.0, 0.05).set_delay(tunda)
	t.tween_property(p, "scale", Vector2(1.9, 1.9), 0.8).set_delay(tunda).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(p, "modulate:a", 0.0, 0.6).set_delay(tunda + 0.2)
	t.chain().tween_callback(p.queue_free)

# Tombol jawaban bergoyang saat salah
func _goyang_tombol(b: Button) -> void:
	b.pivot_offset = b.size / 2.0
	var t := b.create_tween()
	for i in 3:
		t.tween_property(b, "rotation", 0.12, 0.05)
		t.tween_property(b, "rotation", -0.12, 0.05)
	t.tween_property(b, "rotation", 0.0, 0.05)

# ---------- Posisi dan lompatan tupai ----------

func _feet(index: int) -> Vector2:
	if index <= 0:
		return RUMAH_KAKI
	return BATU[index - 1] + Vector2(0, 8)

func _scale(index: int) -> float:
	if index <= 0:
		return 1.0
	return SKALA[index - 1]

func _place_squirrel(feet: Vector2, s: float) -> void:
	var w := TUPAI_W * s
	var h := TUPAI_H * s
	squirrel.size = Vector2(w, h)
	squirrel.pivot_offset = Vector2(w / 2.0, h)   # tumpuan di kaki, agar menekuk dari bawah
	squirrel.position = Vector2(feet.x - w / 2.0, feet.y - h)

# Satu frame lompatan: berpindah, mengecil/membesar sesuai jarak, dan memanjang di udara
func _hop(progress: float, dari: Vector2, skala_dari: float, ke: Vector2, skala_ke: float, tinggi: float) -> void:
	var busur := sin(progress * PI)
	var feet := dari.lerp(ke, progress) + Vector2(0, -busur * tinggi)
	_place_squirrel(feet, lerpf(skala_dari, skala_ke, progress))
	squirrel.scale = Vector2(1.0 - 0.10 * busur, 1.0 + 0.14 * busur)

# Loncat dari posisi sekarang ke posisi baru (jongkok, melompat, mendarat), lalu panggil selesai
# Bisa melewati beberapa batu sekaligus (dipakai di soal terakhir): lompat batu demi batu
# dalam satu rangkaian sampai tiba di new_pos.
func _move_to(new_pos: int, ceria: bool, selesai: Callable) -> void:
	_idle_henti()
	if pulse_tween != null:
		pulse_tween.kill()
		pulse_tween = null
	var tween := create_tween()
	var arah := 1 if new_pos > posisi else -1
	var banyak := absi(new_pos - posisi)
	var cepat := banyak > 1
	var idx := posisi
	for k in banyak:
		var berikut := idx + arah
		_tambah_loncat(tween, idx, berikut, ceria, cepat, k == banyak - 1)
		idx = berikut
	tween.tween_callback(selesai)
	tween.tween_callback(_idle_mulai)
	tween.tween_callback(_pulse_next)
	posisi = new_pos

# Menambahkan satu lompatan (jongkok, melompat, mendarat) ke rangkaian tween
func _tambah_loncat(tween: Tween, dari_i: int, ke_i: int, ceria: bool, cepat: bool, penutup: bool) -> void:
	var dari := _feet(dari_i)
	var ke := _feet(ke_i)
	var tinggi := clampf(dari.distance_to(ke) * 0.35, 40.0, 110.0)
	tween.tween_callback(func(): bunyi.emit("lompat"))
	tween.tween_property(squirrel, "scale", Vector2(1.12, 0.84), 0.07 if cepat else 0.1)
	tween.tween_method(_hop.bind(dari, _scale(dari_i), ke, _scale(ke_i), tinggi), 0.0, 1.0, 0.4 if cepat else 0.6)
	tween.tween_callback(_mendarat.bind(ke_i, ceria and penutup))
	tween.tween_property(squirrel, "scale", Vector2(1.18, 0.8), 0.07)
	tween.tween_property(squirrel, "scale", Vector2.ONE, 0.3 if penutup else 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _mendarat(index: int, ceria: bool) -> void:
	bunyi.emit("letakkan")
	if index < 1:
		return
	var pusat := BATU[index - 1]
	var lebar := BATU_LEBAR[index - 1]
	_riak(pusat + Vector2(0, lebar * 0.1), lebar * 1.05)
	_riak(pusat + Vector2(0, lebar * 0.1), lebar * 1.05, 0.18)
	if ceria:
		if index >= BATU.size():
			_percik(pusat + Vector2(0, -30), 18, 150.0, 34.0)   # perayaan di batu terakhir
		else:
			_percik(pusat + Vector2(0, -50), 9, 100.0, 32.0)

# ---------- Menjawab ----------

func _on_option(button: Button, value: String) -> void:
	if locked or busy or button.disabled:
		return
	if value == str(task["a"]):
		locked = true
		busy = true
		squirrel.texture = _tex(TUPAI_SENANG)
		var maju := mini(posisi + 1, BATU.size())
		var kata := "Tupai maju ke batu berikutnya!"
		if soal_ke >= soal_total - 1:
			# soal terakhir: tupai terus melompat sampai batu paling ujung
			maju = BATU.size()
			kata = "Hebat! Tupai melompat sampai batu terakhir!"
		elif maju >= BATU.size():
			kata = "Tupai sampai di batu terakhir!"
		_move_to(maju, true, _right.bind("Jawabannya %s. %s" % [value, kata]))
		return
	# salah: pilihan dimatikan dan bergoyang, tupai mundur satu batu
	button.disabled = true
	_goyang_tombol(button)
	if posisi <= 0:
		_wrong("Belum tepat. Tupai tetap di tepi sungai. Coba lagi!\n" + str(task["hint"]))
		_shake(squirrel)
		return
	busy = true
	_wrong("Belum tepat. Tupai mundur ke batu di belakangnya.\n" + str(task["hint"]))
	_move_to(maxi(posisi - 1, 0), false, func(): busy = false)

func _help_text() -> String:
	return "1. Baca soal di papan dan di bagian atas. Tekan BACAKAN jika ingin mendengarnya.\n2. Ketuk jawaban yang benar.\n3. Jika benar, tupai loncat ke batu di depannya.\n4. Jika salah, tupai mundur ke batu di belakangnya. Baca petunjuk lalu coba lagi.\n5. Jawab soal terakhir dengan benar, tupai melompat sampai batu paling ujung!"
