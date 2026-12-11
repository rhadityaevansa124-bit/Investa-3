extends "res://scripts/pilih_pos.gd"
# Layar Pengaturan dan Toko. Memakai bahan dan gaya yang sama dengan layar Pilih Pos
# (font Lilita One, papan kayu bergelang daun, tombol kilap, tupai di kiri bawah, animasi masuk).
# Semua digambar dengan kode di atas gambar latar peta yang diburamkan. Ukuran layar acuan: 1376 x 768.
#   setup_pengaturan(bintang, piala, musik, suara, layar_penuh)
#   setup_toko(bintang, piala)

signal ganti_musik
signal ganti_suara
signal ganti_layar
signal hapus
signal beli(id: String, harga: int)   # minta main.gd mengurangi bintang dan menyimpan pembelian
signal berubah                          # barang dipakai / dilepas (main.gd menyimpan)
signal buka_laporan
signal ganti_pemain
signal pilih_profil(id: int)
signal tambah_profil(nama: String)
signal hapus_profil(id: int)
signal buka_koleksi

const LATAR_BLUR := "res://assets/latar_blur.png"
const TokoData := preload("res://scripts/toko_data.gd")
const Aksesori := preload("res://scripts/aksesori.gd")
const KRIM := Color("#fff2cf")
const KRIM_TEPI := Color("#c9a56a")

const TEKS_PANDUAN := "1. Pilih zona Kelas 1, 2, atau 3.\n2. Pilih pos tantangan.\n3. Baca soal. Tekan BACAKAN jika ingin mendengarnya.\n4. Kelas 1: pilih jawaban. Jika benar, tupai loncat ke batu berikutnya. Jika salah, tupai mundur satu batu. Jawab soal terakhir dengan benar, tupai melompat sampai batu paling ujung! Kelas 2: ketuk gerbong atau isi peti bintang. Kelas 3: bagi kue, susun pecahan, dan susun langkah.\n5. Jawaban benar mendapat bintang. Tombol PETUNJUK dan BANTUAN membantu kamu.\n6. Selesaikan 5 soal untuk mendapat piala pos."

# Barang di toko. Harga dalam bintang. Efek tiap barang digambar scripts/aksesori.gd, kecuali "musik"
# (lagu assets/suara/bgm_peta2.wav dan bgm_soal2.wav menggantikan lagu biasa).
const BARANG: Array = [
	{"id": "topi", "ikon": "🎩", "nama": "Topi Tupai", "harga": 20, "warna": "#d4669a", "info": "Tupai bertopi tinggi"},
	{"id": "kacamata", "ikon": "👓", "nama": "Kacamata Keren", "harga": 30, "warna": "#2b8fe0", "info": "Kacamata bulat biru"},
	{"id": "syal", "ikon": "🧣", "nama": "Syal Merah", "harga": 40, "warna": "#3fb53a", "info": "Syal hangat bergaris"},
	{"id": "sepatu", "ikon": "👟", "nama": "Sepatu Lari", "harga": 50, "warna": "#f59a1b", "info": "Sepatu lari merah"},
	{"id": "pelangi", "ikon": "🌈", "nama": "Latar Pelangi", "harga": 60, "warna": "#8c5cd6", "info": "Pelangi di langit soal"},
	{"id": "musik", "ikon": "🎵", "nama": "Musik Baru", "harga": 70, "warna": "#e0533f", "info": "Lagu latar yang baru"},
]

const STIKER := {
	1: ["🌱", "🌸", "🌳"],
	2: ["🚂", "🛒", "🎁"],
	3: ["🍰", "🧁", "🍪"],
}
const NAMA_POS_STIKER := {
	1: ["Pemanasan", "Tantangan", "Ahli Angka"],
	2: ["Pemanasan", "Tantangan", "Ahli Angka"],
	3: ["Bagi Rata", "Pecahan Kue", "Cerita Bertahap"],
}
const WARNA_KELAS := [Color("#4f9f45"), Color("#d98a1f"), Color("#d4669a")]

var teks_tombol_kembali := "KEMBALI KE PETA"
var mode := "pengaturan"
var grup_panel: Control
var elemen_masuk: Array[Control] = []   # elemen yang muncul bergantian setelah panel
var dialog_aktif: Control
var gelembung_label: Label
var bintang_kini := 0
var kartu_toko: Array = []   # per barang: {k, pita, pita_teks, harga_node, info_node}

# ---------- Kelas pembantu ----------

# Sakelar (tombol geser) NYALA / MATI
class Sakelar extends Control:
	var nyala := true
	var huruf: Font
	var nilai := 1.0:
		set(v):
			nilai = v
			queue_redraw()

	func _disk(c: Vector2, d: float, warna: Color) -> void:   # d = diameter; tepi halus
		draw_arc(c, d * 0.25, 0.0, TAU, 28, warna, d * 0.5, true)

	func balik() -> void:
		nyala = not nyala
		var t := create_tween()
		t.tween_property(self, "nilai", 1.0 if nyala else 0.0, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	func _draw() -> void:
		var hijau := Color("#3fb53a")
		var abu := Color("#a9a39a")
		var s := StyleBoxFlat.new()
		s.bg_color = abu.lerp(hijau, nilai)
		s.set_corner_radius_all(int(size.y / 2.0))
		s.set_border_width_all(4)
		s.border_color = s.bg_color.darkened(0.45)
		draw_style_box(s, Rect2(Vector2.ZERO, size))
		# teks di sisi yang tidak tertutup bulatan
		var teks := "NYALA" if nyala else "MATI"
		var u := 22
		var lebar := huruf.get_string_size(teks, HORIZONTAL_ALIGNMENT_LEFT, -1, u).x
		var pusat_x := lerpf((size.x + size.y) / 2.0, (size.x - size.y) / 2.0, nilai)
		var dasar := Vector2(pusat_x - lebar / 2.0, size.y / 2.0 + float(u) * 0.70 / 2.0)
		draw_string_outline(huruf, dasar, teks, HORIZONTAL_ALIGNMENT_LEFT, -1, u, 6, s.border_color)
		draw_string(huruf, dasar, teks, HORIZONTAL_ALIGNMENT_LEFT, -1, u, Color.WHITE)
		# bulatan penggeser
		var jari := size.y / 2.0 - 6.0
		var bola := Vector2(lerpf(size.y / 2.0, size.x - size.y / 2.0, nilai), size.y / 2.0)
		_disk(bola + Vector2(0, 2), jari * 2.0 + 6.0, Color(0, 0, 0, 0.22))
		_disk(bola, jari * 2.0 + 4.0, s.border_color)
		_disk(bola, jari * 2.0, Color.WHITE)

# Ikon bulat berwarna di tiap baris pengaturan
class IkonBaris extends Control:
	var jenis := "musik"
	var warna := Color("#d4669a")

	func _disk(c: Vector2, d: float, w: Color) -> void:
		draw_arc(c, d * 0.25, 0.0, TAU, 28, w, d * 0.5, true)

	func _draw() -> void:
		var c := size / 2.0
		_disk(c, 54.0, warna.darkened(0.45))
		_disk(c, 46.0, warna)
		var putih := Color.WHITE
		if jenis == "musik":
			var k1 := c + Vector2(-7, 10)
			var k2 := c + Vector2(8, 7)
			draw_line(k1 + Vector2(4, 0), k1 + Vector2(4, -20), putih, 4.0, true)
			draw_line(k2 + Vector2(4, 0), k2 + Vector2(4, -23), putih, 4.0, true)
			draw_line(k1 + Vector2(4, -20), k2 + Vector2(4, -23), putih, 6.0, true)
			_disk(k1, 12.0, putih)
			_disk(k2, 12.0, putih)
		elif jenis == "suara":
			var badan := PackedVector2Array([
				c + Vector2(-15, -6), c + Vector2(-8, -6), c + Vector2(2, -14),
				c + Vector2(2, 14), c + Vector2(-8, 6), c + Vector2(-15, 6),
			])
			draw_colored_polygon(badan, putih)
			draw_arc(c + Vector2(2, 0), 8.0, -0.9, 0.9, 12, putih, 3.0, true)
			draw_arc(c + Vector2(2, 0), 14.0, -0.9, 0.9, 12, putih, 3.0, true)
		else:
			var r := 13.0
			var l := 8.0
			for sx in [-1.0, 1.0]:
				for sy in [-1.0, 1.0]:
					var sudut := c + Vector2(float(sx) * r, float(sy) * r)
					draw_line(sudut, sudut + Vector2(-float(sx) * l, 0.0), putih, 4.0, true)
					draw_line(sudut, sudut + Vector2(0.0, -float(sy) * l), putih, 4.0, true)

# Ikon tempat sampah pada tombol HAPUS
class IkonSampah extends Control:
	var warna_tepi := Color("#6b1a10")

	func _draw() -> void:
		var c := size / 2.0
		var gagang := Rect2(c + Vector2(-5, -18), Vector2(10, 6))
		var tutup := Rect2(c + Vector2(-14, -13), Vector2(28, 5))
		draw_rect(gagang, Color.WHITE)
		draw_rect(gagang, warna_tepi, false, 2.0)
		draw_rect(tutup, Color.WHITE)
		draw_rect(tutup, warna_tepi, false, 2.0)
		var badan := PackedVector2Array([c + Vector2(-11, -7), c + Vector2(11, -7), c + Vector2(9, 15), c + Vector2(-9, 15)])
		draw_colored_polygon(badan, Color.WHITE)
		var garis := badan.duplicate()
		garis.append(badan[0])
		draw_polyline(garis, warna_tepi, 2.5, true)
		for dx in [-4.0, 0.0, 4.0]:
			draw_line(c + Vector2(float(dx), -3.0), c + Vector2(float(dx), 10.0), warna_tepi, 2.0, true)

# Ikon centang pada tombol MENGERTI
class IkonCentang extends Control:
	var warna_tepi := Color("#1d5a1b")

	func _draw() -> void:
		var c := size / 2.0
		var p := PackedVector2Array([c + Vector2(-13, 1), c + Vector2(-4, 11), c + Vector2(14, -10)])
		draw_polyline(p, warna_tepi, 10.0, true)
		draw_polyline(p, Color.WHITE, 5.5, true)

# Gelembung ucapan tupai di Toko
class Gelembung extends Control:
	func _draw() -> void:
		var s := StyleBoxFlat.new()
		s.bg_color = Color.WHITE
		s.set_corner_radius_all(24)
		s.set_border_width_all(4)
		s.border_color = Color("#c9a56a")
		s.shadow_color = Color(0, 0, 0, 0.22)
		s.shadow_size = 5
		s.shadow_offset = Vector2(0, 3)
		draw_style_box(s, Rect2(Vector2(20, 0), Vector2(size.x - 20.0, size.y)))
		var ekor := PackedVector2Array([Vector2(26, size.y * 0.30), Vector2(-6, size.y * 0.62), Vector2(26, size.y * 0.74)])
		draw_colored_polygon(ekor, Color.WHITE)
		draw_polyline(ekor, Color("#c9a56a"), 4.0, true)

# ---------- Pembantu ----------

# Teks biasa (rata kiri atau tengah) dengan font permainan dan tepi krem
func _teks_biasa(induk: Node, isi: String, ukuran: int, area: Rect2, rata: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, warna: Color = COKELAT, bungkus: bool = false) -> Label:
	var l := Label.new()
	l.text = isi
	l.add_theme_font_size_override("font_size", ukuran)
	l.add_theme_color_override("font_color", warna)
	l.add_theme_color_override("font_outline_color", Color(1, 0.97, 0.88))
	l.add_theme_constant_override("outline_size", maxi(3, int(float(ukuran) / 7.0)))
	l.horizontal_alignment = rata
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(induk, l, area)
	if bungkus:
		# pembungkus teks baru dinyalakan setelah ukuran label ditetapkan; bila dinyalakan lebih awal,
		# lebar masih 0 sehingga tinggi minimum membengkak dan teks terdorong keluar dari kotaknya
		l.clip_text = false
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size = area.size
	return l

func _panel_krim(induk: Node, area: Rect2, radius: int = 30) -> Panel:
	var p := Panel.new()
	var s := StyleBoxFlat.new()
	s.bg_color = KRIM
	s.set_corner_radius_all(radius)
	s.set_border_width_all(5)
	s.border_color = KRIM_TEPI
	s.shadow_color = Color(0, 0, 0, 0.30)
	s.shadow_size = 12
	s.shadow_offset = Vector2(0, 7)
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(induk, p, area)
	p.pivot_offset = area.size / 2.0
	return p

func _goyang(n: Control) -> void:
	var t := n.create_tween()
	for k in 3:
		t.tween_property(n, "rotation", 0.04, 0.05)
		t.tween_property(n, "rotation", -0.04, 0.05)
	t.tween_property(n, "rotation", 0.0, 0.05)

# ---------- Kerangka bersama ----------

func _dasar(judul: String, bintang: int, piala: int) -> void:
	size = Vector2(LEBAR, TINGGI)
	if ResourceLoader.exists(FILE_FONT):
		huruf = load(FILE_FONT) as Font
	else:
		huruf = ThemeDB.fallback_font
	var tema := Theme.new()
	tema.default_font = huruf
	theme = tema

	var latar := TextureRect.new()
	latar.texture = _tex(LATAR_BLUR)
	latar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	latar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(self, latar, Rect2(0, 0, LEBAR, TINGGI))
	_vinyet()

	# papan judul bergelang daun dan bintang
	grup_judul = _grup(Vector2(688, 74))
	_papan_kayu(grup_judul, Rect2(402, 26, 572, 96), KAYU, 22)
	_teks(grup_judul, judul, 62, Color("#ffd53a"), Color("#6a3410"), 12, Rect2(402, 20, 572, 100), 4.0)
	for sisi in [-1.0, 1.0]:
		var b := TextureRect.new()
		b.texture = _tex(FILE_BINTANG)
		b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		b.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pusat_x: float = 688.0 + float(sisi) * 322.0
		_put(grup_judul, b, Rect2(pusat_x - 36.0, 52.0, 72.0, 70.0))
		b.pivot_offset = Vector2(36, 35)
		b.rotation = deg_to_rad(float(sisi) * 14.0)
		bintang_judul.append(b)
	_daun(grup_judul, Vector2(416, 36), -140.0, 56.0)
	_daun(grup_judul, Vector2(960, 36), -40.0, 56.0)

	_susun_chip(bintang, piala)
	_susun_tupai()

# Sama seperti di pilih_pos.gd, tetapi tulisan tombolnya bisa diganti (Laporan dan Stiker kembali ke Pengaturan)
func _susun_tombol_kembali() -> void:
	grup_kembali = _grup(Vector2(688, 703))
	_papan_kayu(grup_kembali, Rect2(500, 656, 376, 94), KAYU, 24)
	_daun(grup_kembali, Vector2(498, 668), -150.0, 56.0)
	_daun(grup_kembali, Vector2(878, 668), -30.0, 56.0)
	var ikon := Batu.IkonTombol.new()
	ikon.jenis = "kembali"
	ikon.huruf = huruf
	ikon.warna_tepi = Color("#103f6b")
	var aksi_kembali := func(): kembali.emit()
	_tombol(grup_kembali, teks_tombol_kembali, Color("#2b8fe0"), Rect2(520, 666, 336, 70), 30, ikon, aksi_kembali, "kembali")

# ---------- Pengaturan ----------

func setup_pengaturan(bintang: int, piala: int, musik: bool, suara: bool, layar_penuh: bool) -> void:
	mode = "pengaturan"
	_dasar("PENGATURAN", bintang, piala)
	grup_panel = _panel_krim(self, Rect2(268, 150, 840, 420))
	_baris("musik", "Musik", Color("#d4669a"), musik, Rect2(298, 160, 780, 56), ganti_musik)
	_baris("suara", "Efek Suara", Color("#f0961c"), suara, Rect2(298, 224, 780, 56), ganti_suara)
	_baris("layar", "Layar Penuh", Color("#8c5cd6"), layar_penuh, Rect2(298, 288, 780, 56), ganti_layar)

	var ikon_panduan := Batu.IkonTombol.new()
	ikon_panduan.jenis = "tanya"
	ikon_panduan.huruf = huruf
	ikon_panduan.warna_tepi = Color("#103f6b")
	var b1 := _tombol(self, "PANDUAN", Color("#2b8fe0"), Rect2(298, 360, 380, 60), 30, ikon_panduan, _dialog_panduan, "klik")
	var ikon_hapus := IkonSampah.new()
	var b2 := _tombol(self, "HAPUS PROGRES", Color("#e0533f"), Rect2(698, 360, 380, 60), 30, ikon_hapus, _dialog_hapus, "klik")
	var b3 := _tombol(self, "LAPORAN BELAJAR", Color("#269c63"), Rect2(298, 428, 380, 60), 28, IkonLaporan.new(), func(): buka_laporan.emit(), "klik")
	var b4 := _tombol(self, "KOLEKSI STIKER", Color("#8c5cd6"), Rect2(698, 428, 380, 60), 28, IkonStiker.new(), func(): buka_koleksi.emit(), "klik")
	var b5 := _tombol(self, "GANTI PEMAIN", Color("#f0a81c"), Rect2(298, 496, 780, 60), 30, IkonStiker.new(), func(): ganti_pemain.emit(), "klik")
	for b in [b1, b2, b3, b4, b5]:
		elemen_masuk.append(b)

	_susun_tombol_kembali()
	_siapkan_menu()
	call_deferred("_animasi_menu")

# ---------- Pemain (profil) ----------
# daftar: [{"id", "nama", "bintang", "piala"}], aktif = id pemain yang sedang dipakai (0 = belum ada)

func setup_profil(bintang: int, piala: int, daftar: Array, aktif: int) -> void:
	mode = "profil"
	teks_tombol_kembali = "KEMBALI"
	_dasar("PEMAIN", bintang, piala)
	grup_panel = _panel_krim(self, Rect2(268, 150, 840, 420))
	if daftar.is_empty():
		_teks_biasa(grup_panel, "Siapa namamu?\nKetik namamu di bawah, lalu tekan TAMBAH.", 32,
			Rect2(30, 60, 780, 150), HORIZONTAL_ALIGNMENT_CENTER, COKELAT, true)
	var palet := [Color("#4f9f45"), Color("#d98a1f"), Color("#8862bd"), Color("#2b8fe0")]
	for i in mini(daftar.size(), 4):
		var d: Dictionary = daftar[i]
		var id := int(d["id"])
		var warna: Color = palet[i]
		var sedang := id == aktif
		var kartu := Button.new()
		kartu.focus_mode = Control.FOCUS_NONE
		kartu.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for st in ["normal", "hover", "pressed"]:
			var sb := StyleBoxFlat.new()
			sb.bg_color = warna.lerp(Color("#fff3d6"), 0.80 if st != "hover" else 0.70)
			sb.set_corner_radius_all(26)
			sb.set_border_width_all(7 if sedang else 4)
			sb.border_color = warna
			kartu.add_theme_stylebox_override(st, sb)
		kartu.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		var area := Rect2(20.0 + float(i % 2) * 410.0, 20.0 + float(i / 2) * 134.0, 390, 122)
		_put(grup_panel, kartu, area)
		kartu.pressed.connect(func():
			bunyi.emit("klik")
			pilih_profil.emit(id))
		kartu.mouse_entered.connect(func(): bunyi.emit("hover"))
		_teks_biasa(kartu, str(d["nama"]), 34, Rect2(16, 8, 300, 48))
		_teks_biasa(kartu, "⭐ %d     🏆 %d" % [int(d["bintang"]), int(d["piala"])], 24, Rect2(16, 56, 340, 36), HORIZONTAL_ALIGNMENT_LEFT, warna.darkened(0.3))
		if sedang:
			_teks_biasa(kartu, "● Sedang dipakai", 18, Rect2(16, 92, 300, 26), HORIZONTAL_ALIGNMENT_LEFT, Color("#2f7d3f"))
		var x_hapus := Button.new()
		x_hapus.text = "✕"
		x_hapus.focus_mode = Control.FOCUS_NONE
		x_hapus.add_theme_font_size_override("font_size", 26)
		for item in ["font_color", "font_hover_color", "font_pressed_color"]:
			x_hapus.add_theme_color_override(item, Color.WHITE)
		var sb_x := StyleBoxFlat.new()
		sb_x.bg_color = Color("#e0533f")
		sb_x.set_corner_radius_all(18)
		for st in ["normal", "hover", "pressed"]:
			x_hapus.add_theme_stylebox_override(st, sb_x)
		x_hapus.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		_put(kartu, x_hapus, Rect2(area.size.x - 54.0, 10.0, 42, 42))
		var nama_pemain := str(d["nama"])
		x_hapus.pressed.connect(func():
			bunyi.emit("klik")
			_dialog_hapus_profil(id, nama_pemain))
	if daftar.size() < 4:
		var isian := LineEdit.new()
		isian.placeholder_text = "Ketik nama pemain baru"
		isian.max_length = 12
		isian.add_theme_font_size_override("font_size", 30)
		isian.add_theme_color_override("font_color", COKELAT)
		var sb_i := StyleBoxFlat.new()
		sb_i.bg_color = Color.WHITE
		sb_i.set_corner_radius_all(24)
		sb_i.set_border_width_all(4)
		sb_i.border_color = KRIM_TEPI
		sb_i.content_margin_left = 20
		sb_i.content_margin_right = 20
		isian.add_theme_stylebox_override("normal", sb_i)
		isian.add_theme_stylebox_override("focus", sb_i)
		_put(grup_panel, isian, Rect2(20, 316, 540, 64))
		var tambah := func():
			var nama := isian.text.strip_edges()
			if nama == "":
				_goyang(isian)
				_fokus_kolom_web()
				return
			_hapus_kolom_web()
			tambah_profil.emit(nama)
		isian.text_submitted.connect(func(_t: String):
			isian.release_focus()
			tambah.call())
		# HP: keyboard layar. Android: tampilkan keyboard dan geser panel ke atas agar kolom nama tidak tertutup.
		# Browser (termasuk browser HP): keyboard layar tidak bisa dimunculkan dari kanvas, jadi di atas kolom ini
		# ditempel kotak isian HTML yang digambar sama persis dengan gaya game (lihat _pasang_kolom_web).
		if OS.has_feature("web"):
			_pasang_kolom_web(isian, tambah)
		elif DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
			isian.gui_input.connect(func(e: InputEvent):
				if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:
					isian.grab_focus()
					if isian.has_method("edit"):
						isian.call("edit")
					DisplayServer.virtual_keyboard_show(isian.text, Rect2(), DisplayServer.KEYBOARD_TYPE_DEFAULT, 12))
			isian.focus_entered.connect(func():
				DisplayServer.virtual_keyboard_show(isian.text, Rect2(), DisplayServer.KEYBOARD_TYPE_DEFAULT, 12)
				_geser_panel_keyboard(true))
			isian.focus_exited.connect(func():
				DisplayServer.virtual_keyboard_hide()
				_geser_panel_keyboard(false))
		_tombol(grup_panel, "TAMBAH", Color("#269c63"), Rect2(580, 316, 240, 64), 30, IkonCentang.new(), tambah, "klik")
	else:
		_teks_biasa(grup_panel, "Maksimal 4 pemain. Hapus salah satu untuk menambah.", 22, Rect2(20, 322, 800, 50), HORIZONTAL_ALIGNMENT_CENTER, Color("#8a5a34"))
	_susun_tombol_kembali()
	_siapkan_menu()
	call_deferred("_animasi_menu")

# ---------- Kolom nama di versi web ----------
# Kanvas game tidak bisa memunculkan keyboard HP. Karena itu di web, tepat di atas kolom nama ditempel
# kotak isian HTML asli yang digambar seperti kolom game: putih, sudut bulat, tepi krem, huruf Lilita One
# berwarna cokelat. Posisi, ukuran, kemiringan, dan transparansinya mengikuti kolom game setiap frame,
# jadi ikut animasi panel masuk, goyangan saat nama kosong, dan geseran panel saat keyboard HP muncul.
# Kolom game di bawahnya tetap menyimpan teks (dipakai tombol TAMBAH) tetapi tulisannya disembunyikan.
# Jika suatu saat kanvas sendiri yang dipenuhkan (hanya kanvas yang tampil), kolom HTML disembunyikan dan kolom game dipakai biasa.
# main.gd sengaja memenuhkan seluruh halaman (bukan kanvas) di web agar kotak isian ini tetap tampil dan keyboard HP bisa muncul.

const JS_KOLOM_NAMA := """
(function () {
	if (window.kolomNamaGame) { return; }
	var el = null;
	var gaya = null;
	var fontSiap = false;
	window.kolomNamaGame = {
		buat: function (fontB64, onUbah, onKirim, onFokus) {
			this.hapus();
			if (fontB64 && !fontSiap) {
				fontSiap = true;
				try {
					var ff = new FontFace('KotaAngkaLilita', 'url(data:font/ttf;base64,' + fontB64 + ')');
					ff.load().then(function (f) { document.fonts.add(f); }).catch(function () {});
				} catch (e) {}
			}
			gaya = document.createElement('style');
			gaya.textContent =
				'#kolom-nama-game{position:fixed;box-sizing:border-box;margin:0;outline:none;z-index:5;' +
				'background:#fff;color:#59351e;caret-color:#59351e;border-style:solid;border-color:#c9a56a;' +
				'font-family:KotaAngkaLilita,"Lilita One","Arial Rounded MT Bold",system-ui,sans-serif;font-weight:400;' +
				'transform-origin:0 0;-webkit-appearance:none;appearance:none;-webkit-tap-highlight-color:transparent;' +
				'transition:border-color .15s,box-shadow .15s;touch-action:manipulation;}' +
				'#kolom-nama-game::placeholder{color:rgba(89,53,30,.42);opacity:1;}' +
				'#kolom-nama-game:focus{border-color:#f0a81c;}' +
				'#kolom-nama-game::selection{background:rgba(240,168,28,.35);}';
			document.head.appendChild(gaya);
			el = document.createElement('input');
			el.id = 'kolom-nama-game';
			el.type = 'text';
			el.maxLength = 12;
			el.placeholder = 'Ketik nama pemain baru';
			el.autocomplete = 'off';
			el.spellcheck = false;
			el.setAttribute('autocapitalize', 'words');
			el.setAttribute('autocorrect', 'off');
			el.setAttribute('enterkeyhint', 'done');
			el.setAttribute('aria-label', 'Nama pemain baru');
			el.style.display = 'none';
			el.addEventListener('input', function () { onUbah(el.value); });
			el.addEventListener('keydown', function (e) {
				e.stopPropagation();
				if (e.key === 'Enter' && !e.isComposing) {
					e.preventDefault();
					onKirim(el.value);
				}
			});
			el.addEventListener('keyup', function (e) { e.stopPropagation(); });
			el.addEventListener('focus', function () {
				onFokus(true);
				setTimeout(function () { window.scrollTo(0, 0); }, 60);
			});
			el.addEventListener('blur', function () { onFokus(false); });
			document.body.appendChild(el);
		},
		atur: function (x, y, w, h, skala, sudut, alfa, tampil) {
			if (!el) { return; }
			if (!tampil) {
				if (document.activeElement === el) { el.blur(); }
				el.style.display = 'none';
				return;
			}
			var c = document.getElementById('canvas');
			var r = c ? c.getBoundingClientRect() : { left: 0, top: 0, width: window.innerWidth };
			var k = c && c.width ? r.width / c.width : 1;
			var s = skala * k;
			el.style.display = 'block';
			el.style.left = (r.left + x * k) + 'px';
			el.style.top = (r.top + y * k) + 'px';
			el.style.width = (w * k) + 'px';
			el.style.height = (h * k) + 'px';
			el.style.fontSize = Math.max(16, 30 * s) + 'px';
			el.style.borderWidth = Math.max(2, 4 * s) + 'px';
			el.style.borderRadius = (24 * s) + 'px';
			el.style.padding = '0 ' + (20 * s) + 'px';
			el.style.boxShadow = document.activeElement === el ? '0 0 0 ' + (5 * s) + 'px rgba(240,168,28,.28)' : 'none';
			el.style.opacity = alfa;
			el.style.pointerEvents = alfa > 0.5 ? 'auto' : 'none';
			el.style.transform = 'rotate(' + sudut + 'rad)';
		},
		isi: function (teks) { if (el && el.value !== teks) { el.value = teks; } },
		fokus: function () { if (el && el.style.display !== 'none') { el.focus(); } },
		lepas: function () { if (el) { el.blur(); } },
		hapus: function () {
			if (el) { el.remove(); el = null; }
			if (gaya) { gaya.remove(); gaya = null; }
		}
	};
})();
"""

var kolom_web: LineEdit          # kolom nama game yang sedang ditempeli kotak isian HTML
var _js_kolom                    # window.kolomNamaGame
var _cb_web: Array = []          # callback JavaScript harus disimpan agar tidak dibuang
var _aksi_tambah_web: Callable
var _kolom_pakai_html := false
var _kolom_kunci := ""           # posisi terakhir yang dikirim ke browser (agar tidak dikirim ulang tiap frame)

func _pasang_kolom_web(isian: LineEdit, tambah: Callable) -> void:
	_hapus_kolom_web()
	JavaScriptBridge.eval(JS_KOLOM_NAMA, true)
	_js_kolom = JavaScriptBridge.get_interface("kolomNamaGame")
	if _js_kolom == null:
		return
	kolom_web = isian
	_aksi_tambah_web = tambah
	_cb_web = [
		JavaScriptBridge.create_callback(_web_ubah),
		JavaScriptBridge.create_callback(_web_kirim),
		JavaScriptBridge.create_callback(_web_fokus),
	]
	var font_b64 := ""
	if huruf is FontFile and not (huruf as FontFile).data.is_empty():
		font_b64 = Marshalls.raw_to_base64((huruf as FontFile).data)
	_js_kolom.buat(font_b64, _cb_web[0], _cb_web[1], _cb_web[2])
	isian.tree_exiting.connect(_hapus_kolom_web)
	_kolom_pakai_html = false
	_pakai_kolom_html(true)

# true: kotak HTML yang menerima ketikan, kolom game hanya latar. false: kolom game dipakai biasa (layar penuh).
func _pakai_kolom_html(html: bool) -> void:
	if kolom_web == null or _kolom_pakai_html == html:
		return
	_kolom_pakai_html = html
	kolom_web.editable = not html
	kolom_web.focus_mode = Control.FOCUS_NONE if html else Control.FOCUS_ALL
	var warna_teks := Color(0, 0, 0, 0) if html else COKELAT
	kolom_web.add_theme_color_override("font_color", warna_teks)
	kolom_web.add_theme_color_override("font_placeholder_color", Color(0, 0, 0, 0) if html else Color(COKELAT, 0.42))
	kolom_web.add_theme_color_override("caret_color", warna_teks)
	if html:
		kolom_web.release_focus()
		_js_kolom.isi(kolom_web.text)
	_kolom_kunci = ""

func _process(_delta: float) -> void:
	if kolom_web == null or _js_kolom == null:
		return
	var mode_layar := DisplayServer.window_get_mode()
	var layar_penuh := mode_layar == DisplayServer.WINDOW_MODE_FULLSCREEN or mode_layar == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	_pakai_kolom_html(not layar_penuh)
	var tampil := _kolom_pakai_html and kolom_web.is_visible_in_tree() and dialog_aktif == null
	var alfa := 1.0
	var n: Node = kolom_web
	while n is CanvasItem:
		alfa *= (n as CanvasItem).modulate.a
		n = n.get_parent()
	if alfa < 0.02:
		tampil = false
	var xf := get_viewport().get_final_transform() * kolom_web.get_global_transform_with_canvas()
	var skala := xf.get_scale()
	var kunci := "%d|%.1f|%.1f|%.2f|%.3f|%.3f" % [int(tampil), xf.origin.x, xf.origin.y, skala.y, xf.get_rotation(), alfa]
	if kunci == _kolom_kunci:
		return
	_kolom_kunci = kunci
	_js_kolom.atur(xf.origin.x, xf.origin.y, kolom_web.size.x * skala.x, kolom_web.size.y * skala.y,
		skala.y, xf.get_rotation(), alfa, tampil)

func _web_ubah(args: Array) -> void:
	if kolom_web != null and not args.is_empty():
		kolom_web.text = str(args[0]).substr(0, 12)

func _web_kirim(args: Array) -> void:
	_web_ubah(args)
	if _js_kolom != null:
		_js_kolom.lepas()
	if _aksi_tambah_web.is_valid():
		_aksi_tambah_web.call_deferred()

func _web_fokus(args: Array) -> void:
	if args.is_empty():
		return
	_kolom_kunci = ""   # gambar ulang bingkai fokus
	if DisplayServer.is_touchscreen_available():
		_geser_panel_keyboard(bool(args[0]))

func _fokus_kolom_web() -> void:
	if _js_kolom != null and _kolom_pakai_html:
		_js_kolom.fokus()

func _hapus_kolom_web() -> void:
	if _js_kolom != null:
		_js_kolom.hapus()
	_js_kolom = null
	kolom_web = null
	_cb_web = []
	_aksi_tambah_web = Callable()
	_kolom_pakai_html = false

func _exit_tree() -> void:
	_hapus_kolom_web()

func _geser_panel_keyboard(naik: bool) -> void:
	if grup_panel == null or not is_inside_tree():
		return
	var t := create_tween()
	t.tween_property(grup_panel, "position:y", -300.0 if naik else 150.0, 0.2)

func _dialog_hapus_profil(id: int, nama: String) -> void:
	var ikon_batal := Batu.IkonTombol.new()
	ikon_batal.jenis = "kembali"
	ikon_batal.huruf = huruf
	ikon_batal.warna_tepi = Color("#103f6b")
	var aksi := func(): hapus_profil.emit(id)
	_buka_dialog("HAPUS PEMAIN?", "Semua data %s akan dihapus.\nLanjutkan?" % nama, 34, HORIZONTAL_ALIGNMENT_CENTER, 330.0, [
		["BATAL", Color("#2b8fe0"), Callable(), ikon_batal],
		["YA, HAPUS", Color("#e0533f"), aksi, IkonSampah.new()],
	])

# ---------- Laporan belajar (untuk guru dan orang tua) ----------
# data: {"topik": [{"nama", "b", "s"}] (terlemah dulu), "total", "persen", "pos", "beruntun"}

func setup_laporan(bintang: int, piala: int, data: Dictionary) -> void:
	mode = "laporan"
	teks_tombol_kembali = "KEMBALI"
	_dasar("LAPORAN", bintang, piala)
	grup_panel = _panel_krim(self, Rect2(188, 146, 1000, 496))
	var ringkas := "Pemain: %s   •   Soal dijawab: %d   •   Benar langsung: %d%%\nPos selesai: %d dari 9   •   Main berturut-turut: %d hari" % [
		str(data.get("nama", "-")), int(data["total"]), int(data["persen"]), int(data["pos"]), int(data["beruntun"])]
	_teks_biasa(grup_panel, ringkas, 24, Rect2(20, 12, 960, 78), HORIZONTAL_ALIGNMENT_CENTER, COKELAT, true)
	var daftar: Array = data["topik"]
	if daftar.is_empty():
		_teks_biasa(grup_panel, "Belum ada data.\nMainkan beberapa pos dulu, lalu lihat laporannya di sini.", 30,
			Rect2(40, 150, 920, 200), HORIZONTAL_ALIGNMENT_CENTER, COKELAT, true)
	else:
		_teks_biasa(grup_panel, "Topik yang perlu dilatih (persen = benar pada percobaan pertama)", 22, Rect2(20, 98, 960, 34),
			HORIZONTAL_ALIGNMENT_CENTER, Color("#8a5a34"))
		for i in mini(daftar.size(), 7):
			var d: Dictionary = daftar[i]
			var benar := int(d["b"])
			var jumlah := benar + int(d["s"])
			var pct := int(round(100.0 * float(benar) / float(maxi(jumlah, 1))))
			var warna := Color("#2f9d4f") if pct >= 80 else (Color("#e0a020") if pct >= 50 else Color("#d9473a"))
			var y := 138.0 + float(i) * 49.0
			_teks_biasa(grup_panel, str(d["nama"]), 25, Rect2(30, y, 430, 46))
			var latar_bar := Panel.new()
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color("#e6d9b8")
			sb.set_corner_radius_all(11)
			latar_bar.add_theme_stylebox_override("panel", sb)
			latar_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_put(grup_panel, latar_bar, Rect2(470, y + 12.0, 300, 22))
			if pct > 0:
				var isi_bar := Panel.new()
				var sb2 := StyleBoxFlat.new()
				sb2.bg_color = warna
				sb2.set_corner_radius_all(11)
				isi_bar.add_theme_stylebox_override("panel", sb2)
				isi_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
				_put(grup_panel, isi_bar, Rect2(470, y + 12.0, maxf(22.0, 300.0 * float(pct) / 100.0), 22))
			var status := "Bagus" if pct >= 80 else ("Cukup" if pct >= 50 else "Perlu latihan")
			_teks_biasa(grup_panel, "%d/%d  •  %d%%  %s" % [benar, jumlah, pct, status], 22, Rect2(785, y, 200, 46), HORIZONTAL_ALIGNMENT_LEFT, warna.darkened(0.25))
	_susun_tombol_kembali()
	_siapkan_menu()
	call_deferred("_animasi_menu")

# ---------- Koleksi stiker ----------

func setup_koleksi(bintang: int, piala: int, terbaik: Dictionary) -> void:
	mode = "koleksi"
	teks_tombol_kembali = "KEMBALI"
	_dasar("STIKER", bintang, piala)
	grup_panel = _panel_krim(self, Rect2(188, 146, 1000, 496))
	_teks_biasa(grup_panel, "Dapat 5 dari 5 benar pada percobaan pertama di sebuah pos untuk memenangkan stikernya!", 24,
		Rect2(20, 12, 960, 40), HORIZONTAL_ALIGNMENT_CENTER, COKELAT)
	var terkumpul := 0
	for kelas in range(1, 4):
		var x := 20.0 + float(kelas - 1) * 330.0
		var warna: Color = WARNA_KELAS[kelas - 1]
		_teks_biasa(grup_panel, "KELAS %d" % kelas, 32, Rect2(x, 62, 300, 40), HORIZONTAL_ALIGNMENT_CENTER, warna.darkened(0.2))
		for pos in range(1, 4):
			var dapat := int(terbaik.get("%d-%d" % [kelas, pos], 0)) >= 5
			if dapat:
				terkumpul += 1
			var y := 110.0 + float(pos - 1) * 102.0
			var kartu := Panel.new()
			var sb := StyleBoxFlat.new()
			sb.bg_color = warna.lerp(Color("#fff3d6"), 0.82) if dapat else Color("#ebe5d6")
			sb.set_corner_radius_all(24)
			sb.set_border_width_all(4)
			sb.border_color = warna if dapat else Color("#b9ae94")
			kartu.add_theme_stylebox_override("panel", sb)
			kartu.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_put(grup_panel, kartu, Rect2(x, y, 300, 92))
			_teks_biasa(kartu, str(STIKER[kelas][pos - 1]) if dapat else "🔒", 52, Rect2(8, 6, 84, 80), HORIZONTAL_ALIGNMENT_CENTER)
			_teks_biasa(kartu, str(NAMA_POS_STIKER[kelas][pos - 1]), 24, Rect2(100, 10, 190, 36))
			_teks_biasa(kartu, "Sempurna!" if dapat else "Belum didapat", 20, Rect2(100, 48, 190, 34),
				HORIZONTAL_ALIGNMENT_LEFT, Color("#2f7d3f") if dapat else Color("#8a7a5a"))
	_teks_biasa(grup_panel, "Stiker terkumpul: %d dari 9" % terkumpul, 30, Rect2(20, 430, 960, 50), HORIZONTAL_ALIGNMENT_CENTER, COKELAT)
	_susun_tombol_kembali()
	_siapkan_menu()
	call_deferred("_animasi_menu")

# Satu baris pengaturan: ikon, nama, dan sakelar. Seluruh baris bisa diketuk.
func _baris(jenis: String, nama: String, warna: Color, nyala: bool, area: Rect2, sinyal: Signal) -> void:
	var baris := Panel.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(1, 1, 1, 0.62)
	s.set_corner_radius_all(26)
	s.set_border_width_all(3)
	s.border_color = Color("#e3c88f")
	baris.add_theme_stylebox_override("panel", s)
	baris.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_put(self, baris, area)
	baris.pivot_offset = area.size / 2.0
	elemen_masuk.append(baris)

	var ikon := IkonBaris.new()
	ikon.jenis = jenis
	ikon.warna = warna
	ikon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(baris, ikon, Rect2(16, (area.size.y - 56.0) / 2.0, 56, 56))
	_teks_biasa(baris, nama, 38, Rect2(92, 0, 400, area.size.y))

	var sk := Sakelar.new()
	sk.huruf = huruf
	sk.nyala = nyala
	sk.nilai = 1.0 if nyala else 0.0
	sk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(baris, sk, Rect2(area.size.x - 190.0, (area.size.y - 56.0) / 2.0, 168.0, 56.0))

	baris.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			bunyi.emit("klik")
			sk.balik()
			sinyal.emit())
	baris.mouse_entered.connect(func():
		bunyi.emit("hover")
		_skala(baris, 1.02))
	baris.mouse_exited.connect(func(): _skala(baris, 1.0))

# ---------- Dialog (panduan dan konfirmasi hapus) ----------

# tombol: daftar [teks, warna, aksi (Callable, boleh kosong), ikon]
func _buka_dialog(judul: String, isi: String, ukuran_isi: int, rata: HorizontalAlignment, tinggi: float, tombol: Array) -> void:
	if dialog_aktif != null:
		return
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.08, 0.2, 0.62)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_put(self, dim, Rect2(0, 0, LEBAR, TINGGI))
	dialog_aktif = dim
	var kotak := Control.new()
	kotak.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(dim, kotak, Rect2(0, 0, LEBAR, TINGGI))
	kotak.pivot_offset = Vector2(688, 384)

	var atas := 384.0 - tinggi / 2.0 + 20.0
	_panel_krim(kotak, Rect2(238, atas, 900, tinggi))
	_papan_kayu(kotak, Rect2(388, atas - 46.0, 600, 84), KAYU, 22)
	_teks(kotak, judul, 46, Color("#ffd53a"), Color("#6a3410"), 10, Rect2(388, atas - 50.0, 600, 88), 3.0)
	_teks_biasa(kotak, isi, ukuran_isi, Rect2(278, atas + 50.0, 820, tinggi - 50.0 - 100.0), rata, COKELAT, true)

	var jumlah := tombol.size()
	var lebar := 270.0
	var celah := 26.0
	var total := lebar * float(jumlah) + celah * float(jumlah - 1)
	var x0 := 688.0 - total / 2.0
	for i in jumlah:
		var t: Array = tombol[i]
		var aksi: Callable = t[2]
		var ikon: Control = t[3]
		var warna: Color = t[1]
		var teks_tombol: String = t[0]
		var bungkus := func():
			_tutup_dialog()
			if aksi.is_valid():
				aksi.call()
		_tombol(kotak, teks_tombol, warna, Rect2(x0 + float(i) * (lebar + celah), atas + tinggi - 82.0, lebar, 62), 28, ikon, bungkus, "klik")

	kotak.modulate.a = 0.0
	kotak.scale = Vector2(0.86, 0.86)
	_muncul(kotak, 0.0, 0.3)

func _tutup_dialog() -> void:
	if dialog_aktif != null:
		dialog_aktif.queue_free()
		dialog_aktif = null

func _dialog_panduan() -> void:
	var ok := IkonCentang.new()
	_buka_dialog("PANDUAN BERMAIN", TEKS_PANDUAN, 22, HORIZONTAL_ALIGNMENT_LEFT, 440.0, [["MENGERTI", Color("#3cb53a"), Callable(), ok]])

func _dialog_hapus() -> void:
	var ikon_batal := Batu.IkonTombol.new()
	ikon_batal.jenis = "kembali"
	ikon_batal.huruf = huruf
	ikon_batal.warna_tepi = Color("#103f6b")
	var ikon_ya := IkonSampah.new()
	var aksi_hapus := func(): hapus.emit()
	_buka_dialog("HAPUS PROGRES?", "Semua bintang dan piala pemain ini akan dihapus.\nLanjutkan?", 34, HORIZONTAL_ALIGNMENT_CENTER, 330.0, [
		["BATAL", Color("#2b8fe0"), Callable(), ikon_batal],
		["YA, HAPUS", Color("#e0533f"), aksi_hapus, ikon_ya],
	])

# ---------- Toko ----------

func setup_toko(bintang: int, piala: int) -> void:
	mode = "toko"
	bintang_kini = bintang
	_dasar("TOKO", bintang, piala)
	grup_panel = _panel_krim(self, Rect2(240, 150, 896, 420))
	for i in BARANG.size():
		_kartu_barang(i)

	# gelembung ucapan tupai
	var g := Gelembung.new()
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(self, g, Rect2(224, 580, 270, 70))
	gelembung_label = _teks_biasa(g, "Ketuk barang untuk membeli atau memakainya!", 20, Rect2(34, 4, 224, 62), HORIZONTAL_ALIGNMENT_CENTER, COKELAT, true)
	elemen_masuk.append(g)
	g.pivot_offset = Vector2(0, 35)

	_susun_tombol_kembali()
	_siapkan_menu()
	call_deferred("_animasi_menu")

func _kartu_barang(i: int) -> void:
	var data: Dictionary = BARANG[i]
	var warna := Color(str(data["warna"]))
	var nama := str(data["nama"])
	var harga := str(data["harga"])
	var kolom := i % 3
	var baris := floori(float(i) / 3.0)
	var area := Rect2(268.0 + float(kolom) * 288.0, 176.0 + float(baris) * 192.0, 264.0, 176.0)

	var k := Panel.new()
	var s := StyleBoxFlat.new()
	s.bg_color = warna.lerp(Color("#fff3d6"), 0.84)
	s.set_corner_radius_all(26)
	s.set_border_width_all(5)
	s.border_color = warna
	s.shadow_color = Color(0, 0, 0, 0.25)
	s.shadow_size = 6
	s.shadow_offset = Vector2(0, 4)
	k.add_theme_stylebox_override("panel", s)
	k.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_put(self, k, area)
	k.pivot_offset = area.size / 2.0
	elemen_masuk.append(k)

	# ikon barang, nama, dan harga (bintang)
	var ikon_barang := Aksesori.IkonBarang.new()
	ikon_barang.id = str(data["id"])
	ikon_barang.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(k, ikon_barang, Rect2(area.size.x / 2.0 - 45.0, 14.0, 90.0, 82.0))
	_teks_biasa(k, nama, 25, Rect2(8, 98, area.size.x - 16.0, 34), HORIZONTAL_ALIGNMENT_CENTER)
	var lebar_harga := huruf.get_string_size(harga, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	var mulai_x := (area.size.x - (lebar_harga + 40.0)) / 2.0
	var bintang := TextureRect.new()
	bintang.texture = _tex(FILE_BINTANG)
	bintang.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bintang.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bintang.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(k, bintang, Rect2(mulai_x, 134, 34, 33))

	# baris harga (bintang + angka) disembunyikan setelah barang dibeli, diganti keterangan status
	var harga_node: Array = [bintang, null]
	var info_node := _teks_biasa(k, "", 20, Rect2(6, 132, area.size.x - 12.0, 36), HORIZONTAL_ALIGNMENT_CENTER, Color("#3a7a2a"))
	info_node.visible = false

	# pita status di pojok kanan atas: DIMILIKI / DIPAKAI
	var pita := Panel.new()
	var sp := StyleBoxFlat.new()
	sp.bg_color = Color("#3fb53a")
	sp.set_corner_radius_all(14)
	sp.set_border_width_all(3)
	sp.border_color = Color("#1f6a1c")
	pita.add_theme_stylebox_override("panel", sp)
	pita.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(k, pita, Rect2(area.size.x - 118.0, -12.0, 110.0, 28))
	var pita_teks := _teks(pita, "DIPAKAI", 17, Color.WHITE, Color("#1f4a14"), 5, Rect2(0, 0, 110, 28))
	pita.visible = false

	var harga_label := _teks(k, harga, 28, Color.WHITE, Color("#6a3a14"), 6, Rect2(mulai_x + 38.0, 132, lebar_harga + 12.0, 38))
	harga_node[1] = harga_label
	kartu_toko.append({"k": k, "style": s, "pita": pita, "pita_style": sp, "pita_teks": pita_teks, "harga_node": harga_node, "info_node": info_node, "warna": warna})
	_segarkan_kartu(i)

	k.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_ketuk_barang(i))
	k.mouse_entered.connect(func():
		bunyi.emit("hover")
		_skala(k, 1.04))
	k.mouse_exited.connect(func(): _skala(k, 1.0))

# Tampilan kartu sesuai status: belum dibeli (harga), dimiliki (ketuk untuk pakai), atau dipakai
func _segarkan_kartu(i: int) -> void:
	var data: Dictionary = BARANG[i]
	var d: Dictionary = kartu_toko[i]
	var id := str(data["id"])
	var punya := TokoData.punya(id)
	var pakai := TokoData.pakai_ya(id)
	for n in d["harga_node"]:
		(n as Control).visible = not punya
	var info: Control = d["info_node"]
	info.visible = punya
	(info as Label).text = "Ketuk untuk melepas" if pakai else "Ketuk untuk memakai"
	var pita: Control = d["pita"]
	pita.visible = punya
	var gaya: StyleBoxFlat = d["pita_style"]
	gaya.bg_color = Color("#3fb53a") if pakai else Color("#8a8f96")
	gaya.border_color = Color("#1f6a1c") if pakai else Color("#4a4f56")
	(d["pita_teks"] as Control).set("teks", "DIPAKAI" if pakai else "DIMILIKI")

func _ketuk_barang(i: int) -> void:
	var data: Dictionary = BARANG[i]
	var d: Dictionary = kartu_toko[i]
	var id := str(data["id"])
	var nama := str(data["nama"])
	var harga := int(data["harga"])
	var k: Control = d["k"]
	if TokoData.punya(id):
		TokoData.ganti_pakai(id)
		bunyi.emit("klik")
		_segarkan_kartu(i)
		gelembung_label.text = "%s dipakai!" % nama if TokoData.pakai_ya(id) else "%s dilepas." % nama
		berubah.emit()
		return
	if bintang_kini < harga:
		bunyi.emit("salah")
		_goyang(k)
		gelembung_label.text = "Bintangmu kurang %d lagi. Ayo main lagi!" % (harga - bintang_kini)
		return
	bunyi.emit("klik")
	beli.emit(id, harga)   # main.gd mengurangi bintang lalu memanggil setelah_beli()

# Dipanggil main.gd setelah pembelian berhasil
func setelah_beli(id: String, sisa_bintang: int) -> void:
	bintang_kini = sisa_bintang
	chip_bintang.angka = str(sisa_bintang)
	for i in BARANG.size():
		_segarkan_kartu(i)
		if str(BARANG[i]["id"]) == id:
			var k: Control = kartu_toko[i]["k"]
			gelembung_label.text = "%s sudah jadi milikmu!" % str(BARANG[i]["nama"])
			bunyi.emit("piala")
			_goyang(k)
			_skala(k, 1.08, 0.12)
			_nanti(k, 0.25, func(): _skala(k, 1.0, 0.2))

# ---------- Animasi masuk ----------

func _siapkan_menu() -> void:
	for c in [chip_bintang, chip_piala]:
		c.modulate.a = 0.0
		c.position = Vector2(c.position.x, c.position.y - 90.0)
	grup_judul.modulate.a = 0.0
	grup_judul.scale = Vector2(0.5, 0.5)
	grup_panel.modulate.a = 0.0
	grup_panel.scale = Vector2(0.92, 0.92)
	for n in elemen_masuk:
		n.modulate.a = 0.0
		n.scale = Vector2(0.85, 0.85)
	tupai.modulate.a = 0.0
	tupai.position.x = -300.0
	grup_kembali.modulate.a = 0.0
	grup_kembali.position.y = 140.0
	for k in kilat_node:
		k.modulate.a = 0.0

func _animasi_menu() -> void:
	if not is_inside_tree():
		return
	var d0 := 0.05
	_muncul(chip_bintang, d0, 0.5, Vector2(12, 8))
	_muncul(chip_piala, d0 + 0.08, 0.5, Vector2(1128, 8))
	_muncul(grup_judul, d0 + 0.05, 0.6)
	_muncul(grup_panel, d0 + 0.25, 0.5)
	_nanti(self, d0 + 0.1, func(): bunyi.emit("sapa"))
	for i in elemen_masuk.size():
		var tunda := d0 + 0.5 + 0.08 * float(i)
		_muncul(elemen_masuk[i], tunda, 0.45)
		_nanti(self, tunda, func(): bunyi.emit("muncul"))
	_muncul(tupai, d0 + 0.3, 0.7, Vector2(-10, 524))
	_nanti(tupai, d0 + 1.1, _melambai)
	_muncul(grup_kembali, d0 + 0.9, 0.55, Vector2.ZERO)
	for kl in kilat_node:
		_nanti(kl, d0 + 1.2, _denyut.bind(kl))
	for b in bintang_judul:
		_nanti(b, d0 + 0.9, _berkilau.bind(b))

# Ikon tombol LAPORAN BELAJAR (batang grafik)
class IkonLaporan extends Control:
	func _draw() -> void:
		var c := size / 2.0
		for i in 3:
			var tinggi := 10.0 + float(i) * 8.0
			draw_rect(Rect2(c.x - 15.0 + float(i) * 11.0, c.y + 14.0 - tinggi, 8.0, tinggi), Color.WHITE)
		draw_line(c + Vector2(-18, 15), c + Vector2(18, 15), Color.WHITE, 2.5, true)

# Ikon tombol KOLEKSI STIKER (bintang)
class IkonStiker extends Control:
	func _draw() -> void:
		var c := size / 2.0
		var titik := PackedVector2Array()
		for i in 10:
			var r := 17.0 if i % 2 == 0 else 7.5
			var a := -PI / 2.0 + float(i) * PI / 5.0
			titik.append(c + Vector2(cos(a), sin(a)) * r)
		draw_colored_polygon(titik, Color("#ffe14a"))
		titik.append(titik[0])
		draw_polyline(titik, Color("#7a4a12"), 2.0, true)
