extends Control
# Layar "Pilih Pos Tantangan" untuk Zona Kelas 1 (sesuai desain).
# Semua digambar dengan kode di atas latar sungai. Ukuran layar acuan: 1376 x 768.

signal bunyi(nama: String)
signal mulai(pos: int)
signal kembali

const Batu := preload("res://scripts/batu.gd")

const LEBAR := 1376.0
const TINGGI := 768.0
const LATAR := "res://assets/latar_sungai.png"
const FILE_FONT := "res://assets/font/LilitaOne-Regular.ttf"
const FILE_TUPAI := "res://assets/tupai.png"
const FILE_BINTANG := "res://assets/ui/bintang.png"
const FOTO := ["res://assets/ui/foto_pos1.png", "res://assets/ui/foto_pos2.png", "res://assets/ui/foto_pos3.png"]

const JUDUL_ZONA := "ZONA KELAS 1"
const JUDUL := "Pilih Pos Tantangan"
const DESKRIPSI := "Tambah Angka: ketuk batu pijakan untuk menyeberangi sungai."
const NAMA_POS: Array[String] = ["Pemanasan", "Tantangan", "Ahli Angka"]
const ANGKA_PAPAN: Array[String] = ["1", "5", "8"]
const OPERATOR: Array[String] = ["+", "-", "x"]
const WARNA_POS: Array[Color] = [Color("#3fb53a"), Color("#f59a1b"), Color("#8c5cd6")]
const COKELAT := Color("#5a351a")
const KAYU := Color("#8a5a34")
const KAYU_TEPI := Color("#4a2712")

const KARTU_LEBAR := 330.0
const KARTU_TINGGI := 350.0
const KARTU_Y := 262.0
const KARTU_X: Array[float] = [230.0, 589.0, 948.0]

var huruf: Font
var kartu_node: Array[Control] = []
var tupai: TextureRect
var chip_bintang
var chip_piala
var aktif := 1
var grup_zona: Control
var grup_judul: Control
var grup_gulung: Control
var grup_kembali: Control
var bintang_judul: Array[TextureRect] = []
var kilat_node: Array[Control] = []

# ---------- Kelas pembantu ----------

# Daun hias: bentuk daun runcing dengan tulang tengah
class Daun extends Control:
	var warna := Color("#46b43c")
	var sudut := 0.0

	func _draw() -> void:
		var c := size / 2.0
		var r := size.x / 2.0
		var n := 14
		var atas := PackedVector2Array()
		var bawah := PackedVector2Array()
		for k in n + 1:
			var t := float(k) / float(n)
			var x := -1.0 + 2.0 * t
			var y := sin(PI * t) * 0.46
			atas.append(c + Vector2(x, -y).rotated(sudut) * r)
			bawah.append(c + Vector2(x, y).rotated(sudut) * r)
		bawah.reverse()
		var poli := PackedVector2Array()
		poli.append_array(atas)
		poli.append_array(bawah)
		draw_colored_polygon(poli, warna)
		var garis := poli.duplicate()
		garis.append(poli[0])
		draw_polyline(garis, warna.darkened(0.45), 2.5, true)
		draw_line(c + Vector2(-0.85, 0).rotated(sudut) * r, c + Vector2(0.85, 0).rotated(sudut) * r, warna.lightened(0.35), 2.0, true)

# Pita nama pos: "POS 1" dengan bendera kotak-kotak
class Pita extends Control:
	var warna := Color("#3fb53a")
	var teks := "POS 1"
	var huruf: Font

	func _draw() -> void:
		var s := StyleBoxFlat.new()
		s.bg_color = warna
		s.set_corner_radius_all(24)
		s.set_border_width_all(4)
		s.border_width_bottom = 7
		s.border_color = warna.darkened(0.42)
		s.shadow_color = Color(0, 0, 0, 0.30)
		s.shadow_size = 5
		s.shadow_offset = Vector2(0, 3)
		draw_style_box(s, Rect2(Vector2.ZERO, size))
		var kilau := StyleBoxFlat.new()
		kilau.bg_color = Color(1, 1, 1, 0.22)
		kilau.set_corner_radius_all(6)
		draw_style_box(kilau, Rect2(Vector2(22, 8), Vector2(size.x - 44, 8)))
		# bendera
		var p := Vector2(26, 12)
		draw_rect(Rect2(p, Vector2(4, 42)), Color("#3a2a1a"))
		var sel := 9.0
		for baris in 3:
			for kolom in 4:
				var gelap := (baris + kolom) % 2 == 0
				draw_rect(Rect2(p + Vector2(4 + kolom * sel, 2 + baris * sel), Vector2(sel, sel)), Color("#1f1f1f") if gelap else Color.WHITE)
		draw_rect(Rect2(p + Vector2(4, 2), Vector2(sel * 4, sel * 3)), Color("#1f1f1f"), false, 2.0)
		# teks
		var u := 38
		var lebar := huruf.get_string_size(teks, HORIZONTAL_ALIGNMENT_LEFT, -1, u).x
		var x0 := 76.0 + (size.x - 76.0 - 18.0 - lebar) / 2.0
		var dasar := Vector2(x0, size.y / 2.0 + float(u) * 0.70 / 2.0 - 2.0)
		draw_string_outline(huruf, dasar + Vector2(0, 2), teks, HORIZONTAL_ALIGNMENT_LEFT, -1, u, 9, Color(0, 0, 0, 0.30))
		draw_string_outline(huruf, dasar, teks, HORIZONTAL_ALIGNMENT_LEFT, -1, u, 8, warna.darkened(0.55))
		draw_string(huruf, dasar, teks, HORIZONTAL_ALIGNMENT_LEFT, -1, u, Color.WHITE)

# Foto kartu dengan papan kayu bertuliskan angka dan operasi ("1 +", "5 -", "8 x")
class FotoPos extends Control:
	var foto: Texture2D
	var angka := "1"
	var operasi := "+"
	var huruf: Font

	func _draw() -> void:
		if foto != null:
			draw_texture_rect(foto, Rect2(Vector2.ZERO, size), false)
		var bingkai := StyleBoxFlat.new()
		bingkai.draw_center = false
		bingkai.set_corner_radius_all(15)
		bingkai.set_border_width_all(3)
		bingkai.border_color = Color("#e6cf9a")
		draw_style_box(bingkai, Rect2(Vector2.ZERO, size))

		var cx := size.x / 2.0
		# tiang
		for dx in [-34.0, 34.0]:
			var tiang := Rect2(Vector2(cx + dx - 9.0, 84), Vector2(18, size.y - 84 - 6))
			draw_rect(Rect2(tiang.position + Vector2(0, 3), tiang.size), Color(0, 0, 0, 0.22))
			draw_rect(tiang, Color("#a8723b"))
			draw_rect(tiang, Color("#5a351a"), false, 2.5)
		# rumput di kaki papan
		draw_rect(Rect2(Vector2(cx - 80, size.y - 18), Vector2(160, 12)), Color("#58b43c"))
		# papan
		var papan := Rect2(Vector2(cx - 82, 14), Vector2(164, 84))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("#d9a566")
		sb.set_corner_radius_all(11)
		sb.set_border_width_all(4)
		sb.border_color = Color("#7a4a22")
		sb.shadow_color = Color(0, 0, 0, 0.28)
		sb.shadow_size = 4
		sb.shadow_offset = Vector2(0, 4)
		draw_style_box(sb, papan)
		for gy in [papan.position.y + 28.0, papan.position.y + 56.0]:
			draw_line(Vector2(papan.position.x + 10, gy), Vector2(papan.end.x - 10, gy), Color("#b9834a"), 2.0, true)
		for sudut in [Vector2(10, 10), Vector2(papan.size.x - 10, 10), Vector2(10, papan.size.y - 10), Vector2(papan.size.x - 10, papan.size.y - 10)]:
			draw_circle(papan.position + sudut, 3.0, Color("#7a4a22"))

		# angka dan tanda operasi
		var u := 56
		var lebar := huruf.get_string_size(angka, HORIZONTAL_ALIGNMENT_LEFT, -1, u).x
		var lebar_op := 38.0
		var celah := 12.0
		var total := lebar + celah + lebar_op
		var x0 := papan.get_center().x - total / 2.0
		var dasar := Vector2(x0, papan.get_center().y + float(u) * 0.70 / 2.0)
		draw_string(huruf, dasar + Vector2(0, 2), angka, HORIZONTAL_ALIGNMENT_LEFT, -1, u, Color(1, 0.9, 0.65, 0.8))
		draw_string(huruf, dasar, angka, HORIZONTAL_ALIGNMENT_LEFT, -1, u, Color("#5a351a"))
		var pusat_op := Vector2(x0 + lebar + celah + lebar_op / 2.0, papan.get_center().y)
		_operator(pusat_op + Vector2(0, 2), Color(1, 0.9, 0.65, 0.8))
		_operator(pusat_op, Color("#5a351a"))

	func _operator(c: Vector2, warna: Color) -> void:
		var tebal := 9.0
		var r := 17.0
		if operasi == "+":
			draw_rect(Rect2(c + Vector2(-r, -tebal / 2.0), Vector2(r * 2.0, tebal)), warna)
			draw_rect(Rect2(c + Vector2(-tebal / 2.0, -r), Vector2(tebal, r * 2.0)), warna)
		elif operasi == "-":
			draw_rect(Rect2(c + Vector2(-r, -tebal / 2.0), Vector2(r * 2.0, tebal)), warna)
		else:
			var k := r * 0.82
			draw_line(c + Vector2(-k, -k), c + Vector2(k, k), warna, tebal, true)
			draw_line(c + Vector2(-k, k), c + Vector2(k, -k), warna, tebal, true)

# Badan kartu: bayangan, isi krem, tepi warna, dan cahaya berdenyut bila aktif
class Kartu extends Control:
	var warna := Color("#3fb53a")
	var menyala := false
	var cahaya := 0.0:
		set(v):
			cahaya = v
			queue_redraw()

	func _draw() -> void:
		var badan := Rect2(Vector2.ZERO, size)
		if menyala:
			for i in 4:
				var g := StyleBoxFlat.new()
				g.bg_color = Color(1, 0.86, 0.2, (0.20 - float(i) * 0.04) * cahaya)
				g.set_corner_radius_all(36 + i * 5)
				draw_style_box(g, badan.grow(float(4 + i * 5)))
		var s := StyleBoxFlat.new()
		s.bg_color = warna.lerp(Color("#fff3d6"), 0.86)
		s.set_corner_radius_all(32)
		s.set_border_width_all(6)
		s.border_color = Color("#f0b72a") if menyala else warna.lightened(0.05)
		s.shadow_color = Color(0, 0, 0, 0.32)
		s.shadow_size = 10
		s.shadow_offset = Vector2(0, 8)
		draw_style_box(s, badan)
		if menyala:
			var dalam := StyleBoxFlat.new()
			dalam.draw_center = false
			dalam.set_corner_radius_all(28)
			dalam.set_border_width_all(3)
			dalam.border_color = Color(1, 0.95, 0.6, 0.9)
			draw_style_box(dalam, badan.grow(-6.0))

class IkonMain extends Control:
	var warna_tepi := Color("#1d5a1b")

	func _draw() -> void:
		var c := size / 2.0
		var pts := PackedVector2Array([c + Vector2(-9, -15), c + Vector2(-9, 15), c + Vector2(15, 0)])
		draw_colored_polygon(pts, Color.WHITE)
		var garis := pts.duplicate()
		garis.append(pts[0])
		draw_polyline(garis, warna_tepi, 2.5, true)

# Garis kilat kuning kecil sebagai penanda
class Kilat extends Control:
	var arah: Array[float] = []
	var panjang := 28.0

	func _draw() -> void:
		for a in arah:
			var d := Vector2.from_angle(a)
			var dari := d * 16.0
			var ke := d * (16.0 + panjang)
			draw_line(dari, ke, Color("#d9820f"), 11.0, true)
			draw_line(dari, ke, Color("#ffd23f"), 7.0, true)

# Kilau tipis di bagian atas tombol (kesan kaca/modern)
class Kilap extends Control:
	func _draw() -> void:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(1, 1, 1, 0.30)
		s.set_corner_radius_all(6)
		draw_style_box(s, Rect2(Vector2(size.x * 0.12, 7), Vector2(size.x * 0.76, 8)))

# ---------- Pembantu ----------

func _put(parent: Node, n: Control, r: Rect2) -> void:
	parent.add_child(n)
	n.position = r.position
	n.size = r.size

func _tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null

func _grup(pivot: Vector2) -> Control:
	var g := Control.new()
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(self, g, Rect2(0, 0, LEBAR, TINGGI))
	g.pivot_offset = pivot
	return g

func _teks(parent: Node, isi: String, ukuran: int, warna: Color, tepi: Color, tebal: int, area: Rect2, bayang: float = 0.0) -> Control:
	var a := Batu.AngkaGambar.new()
	a.huruf = huruf
	a.teks = isi
	a.ukuran = ukuran
	a.warna_isi = warna
	a.warna_tepi = tepi
	a.tebal_tepi = tebal
	a.geser_bayang = bayang
	a.warna_bayang = Color(0, 0, 0, 0.30 if bayang > 0.0 else 0.0)
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(parent, a, area)
	return a

func _daun(parent: Node, pusat: Vector2, sudut_derajat: float, ukuran: float = 46.0) -> void:
	var d := Daun.new()
	d.sudut = deg_to_rad(sudut_derajat)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(parent, d, Rect2(pusat - Vector2(ukuran, ukuran) / 2.0, Vector2(ukuran, ukuran)))

func _kilat(pusat: Vector2, sudut_derajat: Array) -> void:
	var k := Kilat.new()
	for a in sudut_derajat:
		k.arah.append(deg_to_rad(float(a)))
	k.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(self, k, Rect2(pusat, Vector2(1, 1)))
	kilat_node.append(k)

func _papan_kayu(parent: Node, area: Rect2, warna: Color, radius: int = 18) -> void:
	var p := Panel.new()
	var s := StyleBoxFlat.new()
	s.bg_color = warna
	s.set_corner_radius_all(radius)
	s.set_border_width_all(4)
	s.border_color = KAYU_TEPI
	s.shadow_color = Color(0, 0, 0, 0.30)
	s.shadow_size = 8
	s.shadow_offset = Vector2(0, 5)
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(parent, p, area)
	var l := Panel.new()
	var sl := StyleBoxFlat.new()
	sl.bg_color = Color(1, 1, 1, 0.14)
	sl.set_corner_radius_all(5)
	l.add_theme_stylebox_override("panel", sl)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(parent, l, Rect2(area.position + Vector2(18, 7), Vector2(area.size.x - 36, 6)))

func _gaya_tombol(warna: Color, ditekan: bool, kiri: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = warna
	s.set_corner_radius_all(30)
	s.set_border_width_all(3)
	s.border_width_top = 7 if ditekan else 3
	s.border_width_bottom = 3 if ditekan else 7
	s.border_color = warna.darkened(0.45)
	s.set_content_margin(SIDE_LEFT, kiri)
	s.set_content_margin(SIDE_RIGHT, 8)
	s.shadow_color = Color(0, 0, 0, 0.28)
	s.shadow_size = 4
	s.shadow_offset = Vector2(0, 3)
	return s

func _skala(n: Control, nilai: float, lama: float = 0.12) -> void:
	if not n.is_inside_tree():
		return
	n.create_tween().tween_property(n, "scale", Vector2(nilai, nilai), lama).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _tombol(induk: Node, teks: String, warna: Color, area: Rect2, ukuran: int, ikon: Control, callback: Callable, suara: String = "klik") -> Button:
	var b := Button.new()
	b.text = teks
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", huruf)
	b.add_theme_font_size_override("font_size", ukuran)
	for item in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(item, Color.WHITE)
	b.add_theme_color_override("font_outline_color", warna.darkened(0.55))
	b.add_theme_constant_override("outline_size", 7)
	b.add_theme_stylebox_override("normal", _gaya_tombol(warna, false, 52))
	b.add_theme_stylebox_override("hover", _gaya_tombol(warna.lightened(0.10), false, 52))
	b.add_theme_stylebox_override("pressed", _gaya_tombol(warna.darkened(0.06), true, 52))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_put(induk, b, area)
	b.pivot_offset = area.size / 2.0
	b.mouse_entered.connect(func(): _skala(b, 1.05))
	b.mouse_exited.connect(func(): _skala(b, 1.0))
	b.button_down.connect(func(): _skala(b, 0.95, 0.08))
	b.button_up.connect(func(): _skala(b, 1.05))
	b.mouse_entered.connect(func(): bunyi.emit("hover"))
	b.pressed.connect(func(): bunyi.emit(suara))
	b.pressed.connect(callback)
	var kilap := Kilap.new()
	kilap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(kilap)
	kilap.size = area.size
	kilap.position = Vector2.ZERO
	ikon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ikon)
	ikon.size = Vector2(40, 40)
	ikon.position = Vector2(12, area.size.y / 2.0 - 22.0)
	return b

# ---------- Penyusunan layar ----------

func setup(bintang: int, piala: int, terbaik: Dictionary) -> void:
	size = Vector2(LEBAR, TINGGI)
	if ResourceLoader.exists(FILE_FONT):
		huruf = load(FILE_FONT) as Font
	else:
		huruf = ThemeDB.fallback_font
	var tema := Theme.new()
	tema.default_font = huruf
	theme = tema

	# pos yang menyala: pos pertama yang belum selesai (jika semua selesai, pos 1)
	aktif = 1
	for p in range(1, 4):
		if not terbaik.has("1-%d" % p):
			aktif = p
			break

	var latar := TextureRect.new()
	latar.texture = _tex(LATAR)
	latar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	latar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(self, latar, Rect2(0, 0, LEBAR, TINGGI))
	_vinyet()

	_susun_judul()
	_susun_chip(bintang, piala)
	for i in 3:
		_susun_kartu(i, terbaik)
	_susun_tupai()
	_susun_tombol_kembali()
	_siapkan_masuk()
	call_deferred("_animasi_masuk")

# Tepi layar sedikit digelapkan agar kartu terlihat lebih menonjol
func _vinyet() -> void:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.7, 1.0])
	g.colors = PackedColorArray([Color(0.04, 0.12, 0.28, 0.0), Color(0.04, 0.12, 0.28, 0.0), Color(0.04, 0.12, 0.28, 0.28)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 256
	gt.height = 144
	var tr := TextureRect.new()
	tr.texture = gt
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(self, tr, Rect2(0, 0, LEBAR, TINGGI))

func _susun_chip(bintang: int, piala: int) -> void:
	chip_bintang = Batu.ChipHud.new()
	chip_bintang.jenis = "bintang"
	chip_bintang.huruf = huruf
	chip_bintang.ikon = _tex(FILE_BINTANG)
	chip_bintang.angka = str(bintang)
	chip_bintang.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(self, chip_bintang, Rect2(12, 8, 236, 66))
	chip_piala = Batu.ChipHud.new()
	chip_piala.jenis = "piala"
	chip_piala.huruf = huruf
	chip_piala.angka = str(piala)
	chip_piala.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(self, chip_piala, Rect2(1128, 8, 236, 66))

func _susun_judul() -> void:
	var bintang := _tex(FILE_BINTANG)
	# papan kecil "ZONA KELAS 1"
	grup_zona = _grup(Vector2(688, 41))
	_papan_kayu(grup_zona, Rect2(540, 14, 296, 54), Color("#a06a38"), 12)
	_teks(grup_zona, JUDUL_ZONA, 30, Color("#fff0c8"), Color("#4a2712"), 8, Rect2(540, 14, 296, 54), 2.0)
	_daun(grup_zona, Vector2(534, 22), -150.0, 52.0)
	_daun(grup_zona, Vector2(842, 22), -30.0, 52.0)
	# papan besar dengan judul emas
	grup_judul = _grup(Vector2(688, 106))
	_papan_kayu(grup_judul, Rect2(352, 58, 672, 96), KAYU, 22)
	_teks(grup_judul, JUDUL, 62, Color("#ffd53a"), Color("#6a3410"), 12, Rect2(352, 52, 672, 100), 4.0)
	for sisi in [-1.0, 1.0]:
		var b := TextureRect.new()
		b.texture = bintang
		b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		b.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pusat_x: float = 688.0 + float(sisi) * 352.0
		_put(grup_judul, b, Rect2(pusat_x - 36, 84, 72, 70))
		b.pivot_offset = Vector2(36, 35)
		b.rotation = deg_to_rad(float(sisi) * 14.0)
		bintang_judul.append(b)
	_daun(grup_judul, Vector2(366, 66), -140.0, 56.0)
	_daun(grup_judul, Vector2(1010, 66), -40.0, 56.0)
	# gulungan keterangan
	grup_gulung = _grup(Vector2(688, 181))
	var gulung := Panel.new()
	var sg := StyleBoxFlat.new()
	sg.bg_color = Color("#fff2cf")
	sg.set_corner_radius_all(24)
	sg.set_border_width_all(3)
	sg.border_color = Color("#c9a56a")
	sg.shadow_color = Color(0, 0, 0, 0.25)
	sg.shadow_size = 7
	sg.shadow_offset = Vector2(0, 4)
	gulung.add_theme_stylebox_override("panel", sg)
	gulung.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(grup_gulung, gulung, Rect2(344, 158, 688, 46))
	_teks(grup_gulung, DESKRIPSI, 21, COKELAT, Color(1, 0.97, 0.88), 0, Rect2(344, 158, 688, 46))
	_daun(grup_gulung, Vector2(346, 192), 150.0, 44.0)
	_daun(grup_gulung, Vector2(1030, 192), 30.0, 44.0)

func _susun_kartu(i: int, terbaik: Dictionary) -> void:
	var warna: Color = WARNA_POS[i]
	var pos := i + 1
	var kartu := Kartu.new()
	kartu.warna = warna
	kartu.menyala = (pos == aktif)
	kartu.cahaya = 1.0
	# seluruh kartu bisa diketuk, dan sedikit terangkat saat disentuh
	kartu.mouse_filter = Control.MOUSE_FILTER_STOP
	kartu.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_put(self, kartu, Rect2(KARTU_X[i], KARTU_Y, KARTU_LEBAR, KARTU_TINGGI))
	kartu.pivot_offset = Vector2(KARTU_LEBAR / 2.0, KARTU_TINGGI / 2.0)
	kartu_node.append(kartu)
	kartu.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			bunyi.emit("mulai")
			mulai.emit(pos))
	kartu.mouse_entered.connect(func():
		bunyi.emit("hover")
		_skala(kartu, 1.03))
	kartu.mouse_exited.connect(func():
		if not Rect2(Vector2.ZERO, kartu.size).has_point(kartu.get_local_mouse_position()):
			_skala(kartu, 1.0))

	# foto dengan papan angka
	var foto := FotoPos.new()
	foto.foto = _tex(FOTO[i])
	foto.angka = ANGKA_PAPAN[i]
	foto.operasi = OPERATOR[i]
	foto.huruf = huruf
	foto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(kartu, foto, Rect2(18, 38, 294, 150))

	# nama pos
	_teks(kartu, NAMA_POS[i], 31, COKELAT, Color(1, 0.97, 0.88), 6, Rect2(18, 192, 294, 42))

	# baris info: bintang + "5 soal" atau hasil terbaik
	var info := "5 soal"
	var key := "1-%d" % pos
	if terbaik.has(key):
		info = "Terbaik %d/5" % int(terbaik[key])
	var lebar_info := huruf.get_string_size(info, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	var mulai_x := 165.0 - (lebar_info + 40.0) / 2.0
	var ikon := TextureRect.new()
	ikon.texture = _tex(FILE_BINTANG)
	ikon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ikon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ikon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(kartu, ikon, Rect2(mulai_x, 236, 34, 33))
	_teks(kartu, info, 26, COKELAT, Color(1, 0.97, 0.88), 5, Rect2(mulai_x + 38.0, 234, lebar_info + 12.0, 38))

	# pita "POS n"
	var pita := Pita.new()
	pita.warna = warna
	pita.teks = "POS %d" % pos
	pita.huruf = huruf
	pita.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(kartu, pita, Rect2(33, -32, 264, 62))

	# tombol MULAI POS (anak dari kartu, jadi ikut bergerak bersama kartu)
	var ikon_main := IkonMain.new()
	ikon_main.warna_tepi = warna.darkened(0.55)
	var aksi_mulai := func(): mulai.emit(pos)
	_tombol(kartu, "MULAI POS", warna, Rect2(22, 280, 286, 58), 29, ikon_main, aksi_mulai, "mulai")

	if i == 0:
		_kilat(Vector2(196, 262), [-100.0, -65.0, -30.0])

func _susun_tupai() -> void:
	tupai = TextureRect.new()
	tupai.texture = _tex(FILE_TUPAI)
	tupai.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tupai.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tupai.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(self, tupai, Rect2(-10, 524, 240, 232))
	tupai.pivot_offset = Vector2(120, 232)
	_kilat(Vector2(178, 542), [-105.0, -65.0])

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
	_tombol(grup_kembali, "KEMBALI KE PETA", Color("#2b8fe0"), Rect2(520, 666, 336, 70), 30, ikon, aksi_kembali, "kembali")

# ---------- Animasi ----------

# Semua elemen disembunyikan dulu, lalu muncul bergantian di _animasi_masuk
func _siapkan_masuk() -> void:
	for c in [chip_bintang, chip_piala]:
		c.modulate.a = 0.0
		c.position = Vector2(c.position.x, c.position.y - 90.0)
	grup_zona.modulate.a = 0.0
	grup_zona.position.y = -150.0
	grup_judul.modulate.a = 0.0
	grup_judul.scale = Vector2(0.5, 0.5)
	grup_gulung.modulate.a = 0.0
	grup_gulung.scale = Vector2(0.02, 1.0)
	for k in kartu_node:
		k.modulate.a = 0.0
		k.position.y += 90.0
		k.scale = Vector2(0.86, 0.86)
	tupai.modulate.a = 0.0
	tupai.position.x = -300.0
	grup_kembali.modulate.a = 0.0
	grup_kembali.position.y = 140.0
	for k in kilat_node:
		k.modulate.a = 0.0

func _muncul(n: Control, tunda: float, lama: float, ke_pos: Vector2 = Vector2.INF) -> void:
	var t := n.create_tween().set_parallel(true)
	t.tween_property(n, "modulate:a", 1.0, lama * 0.6).set_delay(tunda)
	if ke_pos != Vector2.INF:
		t.tween_property(n, "position", ke_pos, lama).set_delay(tunda).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(n, "scale", Vector2.ONE, lama).set_delay(tunda).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _animasi_masuk() -> void:
	if not is_inside_tree():
		return
	var d0 := 0.40   # menunggu awan mulai menyibak
	_muncul(chip_bintang, d0, 0.5, Vector2(12, 8))
	_nanti(self, d0 + 0.20, func(): bunyi.emit("sapa"))
	_nanti(self, d0 + 0.55, func(): bunyi.emit("lompat"))
	_nanti(self, d0 + 1.00, func(): bunyi.emit("muncul"))
	_nanti(self, d0 + 1.25, func(): bunyi.emit("kilau"))
	_muncul(chip_piala, d0 + 0.08, 0.5, Vector2(1128, 8))
	_muncul(grup_zona, d0 + 0.05, 0.6, Vector2.ZERO)
	_muncul(grup_judul, d0 + 0.20, 0.6)
	_muncul(grup_gulung, d0 + 0.50, 0.45)
	for i in kartu_node.size():
		var tunda := d0 + 0.65 + 0.14 * float(i)
		_muncul(kartu_node[i], tunda, 0.6, Vector2(KARTU_X[i], KARTU_Y))
		_nanti(self, tunda, func(): bunyi.emit("muncul"))
		_nanti(kartu_node[i], tunda + 0.7, _melayang.bind(kartu_node[i], KARTU_Y, float(i)))
	_muncul(tupai, d0 + 0.30, 0.7, Vector2(-10, 524))
	_nanti(tupai, d0 + 1.1, _melambai)
	_muncul(grup_kembali, d0 + 1.0, 0.55, Vector2.ZERO)
	for k in kilat_node:
		_nanti(k, d0 + 1.2, _denyut.bind(k))
	for b in bintang_judul:
		_nanti(b, d0 + 0.9, _berkilau.bind(b))
	# cahaya pos aktif berdenyut
	var k_aktif := kartu_node[aktif - 1]
	_nanti(k_aktif, d0 + 0.7, _cahaya_denyut.bind(k_aktif))

# Menjalankan fungsi setelah jeda; ikut berhenti bila node sudah dihapus
func _nanti(n: Node, tunda: float, fungsi: Callable) -> void:
	var t := n.create_tween()
	t.tween_interval(tunda)
	t.tween_callback(fungsi)

func _melayang(n: Control, y0: float, fase: float) -> void:
	var lama := 1.3 + fase * 0.15
	var t := n.create_tween().set_loops()
	t.tween_property(n, "position:y", y0 - 4.0, lama).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(n, "position:y", y0 + 2.0, lama).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _melambai() -> void:
	var t := tupai.create_tween().set_loops()
	t.tween_property(tupai, "rotation", deg_to_rad(2.5), 0.8).set_trans(Tween.TRANS_SINE)
	t.tween_property(tupai, "rotation", deg_to_rad(-2.5), 0.8).set_trans(Tween.TRANS_SINE)

func _denyut(n: Control) -> void:
	n.modulate.a = 1.0
	var t := n.create_tween().set_loops()
	t.tween_property(n, "modulate:a", 0.35, 0.5)
	t.tween_property(n, "modulate:a", 1.0, 0.5)

func _berkilau(n: Control) -> void:
	var t := n.create_tween().set_loops()
	t.tween_property(n, "scale", Vector2(1.14, 1.14), 0.7).set_trans(Tween.TRANS_SINE)
	t.tween_property(n, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE)

func _cahaya_denyut(n: Control) -> void:
	var t := n.create_tween().set_loops()
	t.tween_property(n, "cahaya", 0.35, 0.9).set_trans(Tween.TRANS_SINE)
	t.tween_property(n, "cahaya", 1.0, 0.9).set_trans(Tween.TRANS_SINE)
