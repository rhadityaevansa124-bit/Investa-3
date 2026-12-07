extends Control
# Layar "Pilih Pos Tantangan" Zona Kelas 2, dibuat dari gambar desain yang dipotong menjadi lapisan
# (assets/ui/k2/*.png) supaya tiap bagian bisa bergerak seperti di Kelas 1: animasi masuk bergantian,
# kartu melayang, kartu pos aktif bercahaya, tupai melambai, kilat berdenyut, bintang judul berkilau,
# serta efek suara (sapa, lompat, muncul, kilau, hover, mulai, kembali) yang sama dengan Kelas 1.
# Ukuran layar acuan 1376 x 768. Semua koordinat konstanta dalam piksel gambar desain (1672 x 941).

signal bunyi(nama: String)
signal mulai(pos: int)
signal kembali

const Batu := preload("res://scripts/batu.gd")

const LEBAR := 1376.0
const TINGGI := 768.0
const GAMBAR_W := 1672.0
const GAMBAR_H := 941.0
const DIR := "res://assets/ui/k2/"
const FILE_FONT := "res://assets/font/LilitaOne-Regular.ttf"
const COKELAT := Color("#5a351a")

# Posisi tiap lapisan: Rect2(x, y, lebar, tinggi) pada gambar desain
const R_HEADER := Rect2(365, 15, 944, 244)
const R_CHIP_BINTANG := Rect2(30, 18, 281, 103)
const R_CHIP_PIALA := Rect2(1366, 23, 270, 99)
const R_KARTU: Array[Rect2] = [Rect2(244, 286, 427, 488), Rect2(671, 286, 433, 488), Rect2(1104, 286, 433, 488)]
const R_BADAN: Array[Rect2] = [Rect2(255, 325, 400, 445), Rect2(688, 325, 400, 445), Rect2(1120, 325, 405, 445)]
const R_MULAI: Array[Rect2] = [Rect2(288, 632, 337, 93), Rect2(720, 632, 337, 93), Rect2(1153, 632, 340, 93)]
const R_KEMBALI := Rect2(522, 805, 630, 124)
const R_TOMBOL_KEMBALI := Rect2(600, 818, 470, 92)
# Tupai sama dengan Kelas 1: gambar assets/tupai.png, Rect2(-10, 524, 240, 232) pada layar 1376 x 768
# (dikonversi ke piksel gambar desain 1672 x 941)
const FILE_TUPAI := "res://assets/tupai.png"
const R_TUPAI := Rect2(-12.15, 642.0, 291.6, 284.3)
const R_KILAT := Rect2(207, 590, 59, 61)
const INFO_PUSAT: Array[Vector2] = [Vector2(486, 604), Vector2(916, 604), Vector2(1350, 604)]
const ANGKA_BINTANG := Vector2(188, 72)
const ANGKA_PIALA := Vector2(1512, 72)
const BINTANG_JUDUL: Array[Vector2] = [Vector2(405, 140), Vector2(1268, 140)]

var huruf: Font
var aktif := 1
var grup_judul: Control
var chip_bintang: Control
var chip_piala: Control
var kartu_node: Array[Control] = []
var kartu_y: Array[float] = []
var cahaya_node: Panel
var tupai: Control
var kilat: TextureRect
var grup_kembali: Control
var kilau_node: Array[Control] = []

# ---------- Kelas pembantu ----------

# Kilau empat sudut kecil di atas bintang judul
class Kilau extends Control:
	func _draw() -> void:
		var c := size / 2.0
		var r := size.x / 2.0
		var tipis := r * 0.16
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(tipis, -tipis), c + Vector2(r, 0), c + Vector2(tipis, tipis), c + Vector2(0, r), c + Vector2(-tipis, tipis), c + Vector2(-r, 0), c + Vector2(-tipis, -tipis)]), Color(1, 1, 1, 0.95))

# ---------- Pembantu ----------

func _f(r: Rect2) -> Rect2:
	var fx := LEBAR / GAMBAR_W
	var fy := TINGGI / GAMBAR_H
	return Rect2(r.position.x * fx, r.position.y * fy, r.size.x * fx, r.size.y * fy)

func _titik(p: Vector2) -> Vector2:
	return Vector2(p.x * LEBAR / GAMBAR_W, p.y * TINGGI / GAMBAR_H)

func _put(parent: Node, n: Control, r: Rect2) -> void:
	parent.add_child(n)
	n.position = r.position
	n.size = r.size

func _tex(nama: String) -> Texture2D:
	var path := DIR + nama + ".png"
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null

func _gambar(parent: Node, nama: String, r: Rect2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = _tex(nama)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(parent, t, r)
	return t

func _lapisan(nama: String, r: Rect2) -> Control:
	var g := Control.new()
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(self, g, _f(r))
	g.pivot_offset = g.size / 2.0
	_gambar(g, nama, Rect2(Vector2.ZERO, g.size))
	return g

# Teks bertepi di dalam sebuah induk; pusat dalam piksel desain relatif terhadap induk (sudah dikonversi)
func _teks(parent: Node, isi: String, ukuran: int, warna: Color, tepi: Color, tebal: int, pusat: Vector2, lebar: float, bayang: float = 0.0) -> void:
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
	_put(parent, a, Rect2(pusat - Vector2(lebar / 2.0, 30), Vector2(lebar, 60)))

func _skala(n: Control, nilai: float, lama: float = 0.12) -> void:
	if not n.is_inside_tree():
		return
	n.create_tween().tween_property(n, "scale", Vector2(nilai, nilai), lama).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# Area ketuk tak terlihat dengan sorotan putih tipis saat disentuh
func _tombol_sorot(induk: Control, area: Rect2, aksi: Callable, suara: String) -> Panel:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for item in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(item, StyleBoxEmpty.new())
	_put(induk, b, area)
	var s := StyleBoxFlat.new()
	s.bg_color = Color(1, 1, 1, 0.20)
	s.set_corner_radius_all(int(area.size.y / 2.0))
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.visible = false
	b.add_child(p)
	p.size = area.size
	b.mouse_entered.connect(func():
		p.visible = true
		bunyi.emit("hover"))
	b.mouse_exited.connect(func(): p.visible = false)
	b.button_down.connect(func(): p.modulate.a = 1.8)
	b.button_up.connect(func(): p.modulate.a = 1.0)
	b.pressed.connect(func(): bunyi.emit(suara))
	b.pressed.connect(aksi)
	return p

# ---------- Penyusunan layar ----------

func setup(bintang: int, piala: int, terbaik: Dictionary) -> void:
	size = Vector2(LEBAR, TINGGI)
	if ResourceLoader.exists(FILE_FONT):
		huruf = load(FILE_FONT) as Font
	else:
		huruf = ThemeDB.fallback_font

	# pos yang menyala: pos pertama yang belum selesai (jika semua selesai, pos 1)
	aktif = 1
	for p in range(1, 4):
		if not terbaik.has("2-%d" % p):
			aktif = p
			break

	_gambar(self, "latar", Rect2(0, 0, LEBAR, TINGGI))
	_susun_judul()
	_susun_chip(bintang, piala)
	for i in 3:
		_susun_kartu(i, terbaik)
	_susun_tupai()
	_susun_kembali()
	_siapkan_masuk()
	call_deferred("_animasi_masuk")

func _susun_judul() -> void:
	grup_judul = _lapisan("header", R_HEADER)
	for p in BINTANG_JUDUL:
		var k := Kilau.new()
		k.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pusat := _titik(p + Vector2(18, -30)) - grup_judul.position
		_put(grup_judul, k, Rect2(pusat - Vector2(13, 13), Vector2(26, 26)))
		k.pivot_offset = Vector2(13, 13)
		k.scale = Vector2.ZERO
		kilau_node.append(k)

func _susun_chip(bintang: int, piala: int) -> void:
	chip_bintang = _lapisan("chip_bintang", R_CHIP_BINTANG)
	_teks(chip_bintang, str(bintang), 46, Color.WHITE, Color("#5a2a0c"), 9, _titik(ANGKA_BINTANG) - chip_bintang.position, 110.0, 2.0)
	chip_piala = _lapisan("chip_piala", R_CHIP_PIALA)
	_teks(chip_piala, str(piala), 46, Color.WHITE, Color("#5a2a0c"), 9, _titik(ANGKA_PIALA) - chip_piala.position, 110.0, 2.0)

func _susun_kartu(i: int, terbaik: Dictionary) -> void:
	var pos := i + 1
	var kartu := Control.new()
	kartu.mouse_filter = Control.MOUSE_FILTER_STOP
	kartu.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_put(self, kartu, _f(R_KARTU[i]))
	kartu.pivot_offset = kartu.size / 2.0
	kartu_node.append(kartu)
	kartu_y.append(kartu.position.y)

	# cahaya kuning di belakang kartu pos yang aktif (digambar lebih dulu agar berada di belakang)
	if pos == aktif:
		var badan := _f(R_BADAN[i])
		var s := StyleBoxFlat.new()
		s.bg_color = Color(1, 0.86, 0.2, 0.0)
		s.set_corner_radius_all(30)
		s.set_border_width_all(5)
		s.border_color = Color(1, 0.9, 0.35, 0.95)
		s.shadow_color = Color(1, 0.85, 0.2, 0.55)
		s.shadow_size = 18
		cahaya_node = Panel.new()
		cahaya_node.add_theme_stylebox_override("panel", s)
		cahaya_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_put(kartu, cahaya_node, Rect2(badan.position - kartu.position, badan.size))

	_gambar(kartu, "kartu%d" % pos, Rect2(Vector2.ZERO, kartu.size))

	# teks info: "5 soal" atau hasil terbaik
	var info := "5 soal"
	var ukuran := 27
	var key := "2-%d" % pos
	if terbaik.has(key):
		info = "Terbaik %d/5" % int(terbaik[key])
		ukuran = 19
	_teks(kartu, info, ukuran, COKELAT, Color(1, 0.97, 0.88), 4, _titik(INFO_PUSAT[i]) - kartu.position, 118.0)

	# tombol MULAI POS (sorotan) dan seluruh kartu bisa diketuk
	var area_mulai := _f(R_MULAI[i])
	_tombol_sorot(kartu, Rect2(area_mulai.position - kartu.position, area_mulai.size), func(): mulai.emit(pos), "mulai")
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

func _susun_tupai() -> void:
	tupai = _lapisan("tupai", R_TUPAI)
	# pakai gambar tupai yang sama dengan Kelas 1
	for c in tupai.get_children():
		if c is TextureRect:
			c.texture = load(FILE_TUPAI) as Texture2D
			c.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tupai.pivot_offset = Vector2(tupai.size.x / 2.0, tupai.size.y)
	kilat = _gambar(self, "kilat", _f(R_KILAT))

func _susun_kembali() -> void:
	grup_kembali = _lapisan("kembali", R_KEMBALI)
	var area := _f(R_TOMBOL_KEMBALI)
	_tombol_sorot(grup_kembali, Rect2(area.position - grup_kembali.position, area.size), func(): kembali.emit(), "kembali")
	grup_kembali.mouse_filter = Control.MOUSE_FILTER_IGNORE

# ---------- Animasi ----------

# Semua elemen disembunyikan dulu, lalu muncul bergantian di _animasi_masuk
func _siapkan_masuk() -> void:
	for c in [chip_bintang, chip_piala]:
		c.modulate.a = 0.0
		c.position.y -= 90.0
	grup_judul.modulate.a = 0.0
	grup_judul.position.y -= 130.0
	grup_judul.scale = Vector2(0.6, 0.6)
	for k in kartu_node:
		k.modulate.a = 0.0
		k.position.y += 90.0
		k.scale = Vector2(0.86, 0.86)
	tupai.modulate.a = 0.0
	tupai.position.x -= 300.0
	kilat.modulate.a = 0.0
	grup_kembali.modulate.a = 0.0
	grup_kembali.position.y += 140.0
	if cahaya_node != null:
		cahaya_node.modulate.a = 0.0

func _muncul(n: Control, tunda: float, lama: float, ke_pos: Vector2) -> void:
	var t := n.create_tween().set_parallel(true)
	t.tween_property(n, "modulate:a", 1.0, lama * 0.6).set_delay(tunda)
	t.tween_property(n, "position", ke_pos, lama).set_delay(tunda).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(n, "scale", Vector2.ONE, lama).set_delay(tunda).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _animasi_masuk() -> void:
	if not is_inside_tree():
		return
	var d0 := 0.40   # menunggu awan mulai menyibak
	_muncul(chip_bintang, d0, 0.5, _f(R_CHIP_BINTANG).position)
	_nanti(self, d0 + 0.20, func(): bunyi.emit("sapa"))
	_nanti(self, d0 + 0.55, func(): bunyi.emit("lompat"))
	_nanti(self, d0 + 1.00, func(): bunyi.emit("muncul"))
	_nanti(self, d0 + 1.25, func(): bunyi.emit("kilau"))
	_muncul(chip_piala, d0 + 0.08, 0.5, _f(R_CHIP_PIALA).position)
	_muncul(grup_judul, d0 + 0.10, 0.7, _f(R_HEADER).position)
	for i in kartu_node.size():
		var tunda := d0 + 0.65 + 0.14 * float(i)
		_muncul(kartu_node[i], tunda, 0.6, Vector2(kartu_node[i].position.x, kartu_y[i]))
		_nanti(self, tunda, func(): bunyi.emit("muncul"))
		_nanti(kartu_node[i], tunda + 0.7, _melayang.bind(kartu_node[i], kartu_y[i], float(i)))
	_muncul(tupai, d0 + 0.30, 0.7, _f(R_TUPAI).position)
	_nanti(tupai, d0 + 1.1, _melambai)
	_muncul(grup_kembali, d0 + 1.0, 0.55, _f(R_KEMBALI).position)
	_nanti(kilat, d0 + 1.2, _denyut.bind(kilat))
	for i in kilau_node.size():
		_nanti(kilau_node[i], d0 + 0.9 + 0.5 * float(i), _berkilau.bind(kilau_node[i]))
	if cahaya_node != null:
		_nanti(cahaya_node, d0 + 0.7, _cahaya_denyut.bind(cahaya_node))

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

# Kilau di bintang judul: membesar lalu menghilang, diulang
func _berkilau(n: Control) -> void:
	var t := n.create_tween().set_loops()
	t.tween_property(n, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(n, "scale", Vector2.ZERO, 0.35).set_trans(Tween.TRANS_SINE)
	t.tween_interval(1.3)

func _cahaya_denyut(n: Control) -> void:
	n.modulate.a = 1.0
	var t := n.create_tween().set_loops()
	t.tween_property(n, "modulate:a", 0.35, 0.9).set_trans(Tween.TRANS_SINE)
	t.tween_property(n, "modulate:a", 1.0, 0.9).set_trans(Tween.TRANS_SINE)
