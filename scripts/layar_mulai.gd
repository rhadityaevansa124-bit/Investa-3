extends Control
# Layar Start (judul permainan) memakai gambar buatan sendiri: assets/ui/mulai/*.png
# Gambar utuh dipotong menjadi lapisan (judul, tupai, gelembung, 3 kartu, tombol MULAI,
# tombol PENGATURAN, matahari) di atas latar bersih, supaya tiap bagian bisa dianimasikan.
# Posisi akhir semua lapisan sama persis dengan gambar aslinya.
# Ukuran layar acuan: 1376 x 768 (gambar asli 1672 x 941).
#   sinyal mulai       : tombol MULAI ditekan (main.gd membuka peta kota)
#   sinyal pengaturan  : tombol PENGATURAN ditekan

signal bunyi(nama: String)
signal mulai
signal pengaturan

const FOLDER := "res://assets/ui/mulai/"
const FILE_FONT := "res://assets/font/LilitaOne-Regular.ttf"
const GELAP := Color("#4a2712")
const SKALA := 1376.0 / 1672.0                       # gambar asli -> layar
const GESER_Y := (768.0 - 941.0 * 1376.0 / 1672.0) / 2.0   # gambar dipotong rata atas-bawah

# nama: [x, y, lebar, tinggi] pada gambar asli (piksel)
const POSISI := {
	"judul": [277, 26, 1104, 343],
	"gelembung": [107, 294, 331, 148],
	"tupai": [20, 398, 412, 440],
	"kartu1": [430, 385, 346, 285],
	"kartu2": [803, 375, 344, 290],
	"kartu3": [1173, 383, 347, 297],
	"mulai": [524, 695, 660, 152],
	"atur": [1331, 804, 313, 90],
	"matahari": [1409, 17, 201, 198],
}

var font: Font
var rng := RandomNumberGenerator.new()
var vis_mulai: TextureRect
var sudah_ditekan := false
var denyut: Tween

class Kilau extends Control:
	var warna := Color.WHITE
	func _draw() -> void:
		var c := size / 2.0
		var r := size.x / 2.0
		var pts := PackedVector2Array()
		for i in 8:
			var a := TAU * float(i) / 8.0 - PI / 2.0
			var rr := r if i % 2 == 0 else r * 0.26
			pts.append(c + Vector2(cos(a), sin(a)) * rr)
		draw_colored_polygon(pts, warna)

func _ready() -> void:
	size = Vector2(1376, 768)
	mouse_filter = Control.MOUSE_FILTER_STOP
	rng.randomize()
	font = load(FILE_FONT) as Font if ResourceLoader.exists(FILE_FONT) else ThemeDB.fallback_font
	_buat_latar()
	_buat_angka()
	_buat_matahari()
	_buat_kilau()
	_buat_judul()
	_buat_kartu_zona()
	_buat_tombol()
	_buat_tupai()

# ---------- Pembantu ----------

# Lapisan gambar pada posisi akhirnya; mengembalikan simpul dan posisi akhirnya
func _lapisan(nama: String) -> TextureRect:
	var p: Array = POSISI[nama]
	var t := TextureRect.new()
	var path := FOLDER + nama + ".png"
	if ResourceLoader.exists(path):
		t.texture = load(path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(t)
	t.size = Vector2(p[2], p[3]) * SKALA
	t.position = Vector2(p[0] * SKALA, p[1] * SKALA + GESER_Y)
	t.pivot_offset = t.size / 2.0
	return t

func _teks(nilai: String, ukuran: int, warna: Color, tepi: Color = Color.TRANSPARENT, tebal_tepi: int = 0) -> Label:
	var l := Label.new()
	l.text = nilai
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", ukuran)
	l.add_theme_color_override("font_color", warna)
	if tebal_tepi > 0:
		l.add_theme_color_override("font_outline_color", tepi)
		l.add_theme_constant_override("outline_size", tebal_tepi)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

# Tombol tak terlihat di atas sebuah lapisan (ikut bergerak dan membesar bersama lapisannya)
func _area_tekan(induk: Control, bagian_kiri: float, bagian_lebar: float) -> Button:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for kunci in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(kunci, StyleBoxEmpty.new())
	induk.add_child(b)
	b.position = Vector2(induk.size.x * bagian_kiri, 0)
	b.size = Vector2(induk.size.x * bagian_lebar, induk.size.y)
	return b

# ---------- Pemandangan ----------

func _buat_latar() -> void:
	var latar := TextureRect.new()
	if ResourceLoader.exists(FOLDER + "latar.png"):
		latar.texture = load(FOLDER + "latar.png")
	latar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	latar.stretch_mode = TextureRect.STRETCH_SCALE
	latar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(latar)
	latar.position = Vector2(0, GESER_Y)
	latar.size = Vector2(1672.0, 941.0) * SKALA

func _buat_matahari() -> void:
	var m := _lapisan("matahari")
	m.create_tween().set_loops().tween_property(m, "rotation", TAU, 70.0).from(0.0)
	var d := m.create_tween().set_loops()
	d.tween_property(m, "scale", Vector2(1.05, 1.05), 2.2).set_trans(Tween.TRANS_SINE)
	d.tween_property(m, "scale", Vector2(0.97, 0.97), 2.2).set_trans(Tween.TRANS_SINE)

# Angka dan tanda hitung melayang pelan dari bawah ke atas (di belakang semua lapisan)
func _buat_angka() -> void:
	var isi := ["1", "2", "3", "+", "−", "×", "÷", "½"]
	var warna := [Color("#e8604c"), Color("#2b8db3"), Color("#3fa34d"), Color("#f0a020"), Color("#8c5cd6")]
	for i in isi.size():
		var gelembung := Panel.new()
		gelembung.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ukuran := rng.randf_range(54.0, 84.0)
		var w: Color = warna[i % warna.size()]
		var st := StyleBoxFlat.new()
		st.bg_color = Color(w.r, w.g, w.b, 0.72)
		st.set_corner_radius_all(int(ukuran / 2.0))
		st.border_color = Color(1, 1, 1, 0.9)
		st.set_border_width_all(4)
		gelembung.add_theme_stylebox_override("panel", st)
		add_child(gelembung)
		gelembung.size = Vector2(ukuran, ukuran)
		gelembung.position = Vector2(50.0 + (1250.0 - ukuran) * float(i) / float(isi.size() - 1) + rng.randf_range(-35.0, 35.0), 800.0)
		gelembung.pivot_offset = Vector2(ukuran, ukuran) / 2.0
		var t := _teks(isi[i], int(ukuran * 0.6), Color.WHITE, GELAP, 6)
		gelembung.add_child(t)
		t.size = Vector2(ukuran, ukuran)
		var tw := gelembung.create_tween().set_loops()
		tw.tween_interval(rng.randf_range(0.0, 4.0))
		tw.tween_property(gelembung, "position:y", -120.0, rng.randf_range(10.0, 15.0)).from(800.0)
		var goyang := gelembung.create_tween().set_loops()
		goyang.tween_property(gelembung, "rotation", 0.2, 1.3).set_trans(Tween.TRANS_SINE)
		goyang.tween_property(gelembung, "rotation", -0.2, 1.3).set_trans(Tween.TRANS_SINE)

func _buat_kilau() -> void:
	for i in 14:
		var k := Kilau.new()
		k.mouse_filter = Control.MOUSE_FILTER_IGNORE
		k.warna = Color(1, 1, 0.85, 0.95) if i % 2 == 0 else Color.WHITE
		var u := rng.randf_range(18.0, 36.0)
		add_child(k)
		k.size = Vector2(u, u)
		k.position = Vector2(rng.randf_range(30.0, 1330.0), rng.randf_range(20.0, 560.0))
		k.pivot_offset = Vector2(u, u) / 2.0
		k.scale = Vector2.ZERO
		var tw := k.create_tween().set_loops()
		tw.tween_interval(rng.randf_range(0.2, 3.5))
		tw.tween_property(k, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(k, "rotation", 0.8, 0.9).from(-0.4)
		tw.tween_property(k, "scale", Vector2.ZERO, 0.4).set_trans(Tween.TRANS_SINE)
		tw.tween_interval(rng.randf_range(1.0, 3.0))

# ---------- Judul ----------

func _buat_judul() -> void:
	var j := _lapisan("judul")
	var akhir := j.position.y
	j.position.y = akhir - 520.0
	var tw := j.create_tween()
	tw.tween_interval(0.25)
	tw.tween_property(j, "position:y", akhir, 0.9).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(bunyi.emit.bind("muncul"))
	tw.tween_callback(func():
		var g := j.create_tween().set_loops()
		g.tween_property(j, "position:y", akhir + 7.0, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		g.tween_property(j, "position:y", akhir - 6.0, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT))

# ---------- Kartu zona ----------

func _kartu(nama: String, tunda: float) -> void:
	var k := _lapisan(nama)
	var akhir := k.position.y
	k.position.y = akhir + 620.0
	var tw := k.create_tween()
	tw.tween_interval(tunda)
	tw.tween_property(k, "position:y", akhir, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		var b := k.create_tween().set_loops()
		b.tween_interval(tunda * 0.5)
		b.tween_property(k, "position:y", akhir - 7.0, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		b.tween_property(k, "position:y", akhir + 4.0, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT))

func _buat_kartu_zona() -> void:
	_kartu("kartu1", 2.0)
	_kartu("kartu2", 2.15)
	_kartu("kartu3", 2.3)

# ---------- Tupai ----------

func _buat_tupai() -> void:
	var tupai := _lapisan("tupai")
	tupai.mouse_filter = Control.MOUSE_FILTER_STOP
	tupai.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tupai.pivot_offset = Vector2(tupai.size.x / 2.0, tupai.size.y)
	var x_akhir := tupai.position.x
	var y_akhir := tupai.position.y
	tupai.position.x = x_akhir - 520.0

	# gelembung sapaan (muncul setelah tupai tiba), berputar dari ujung ekornya
	var gel := _lapisan("gelembung")
	gel.pivot_offset = Vector2(gel.size.x * 0.85, gel.size.y)
	gel.scale = Vector2.ZERO

	var tw := tupai.create_tween()
	tw.tween_interval(1.0)
	tw.tween_callback(bunyi.emit.bind("sapa"))
	tw.tween_property(tupai, "position:x", x_akhir, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		gel.create_tween().tween_property(gel, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var n := tupai.create_tween().set_loops()
		n.tween_property(tupai, "scale", Vector2(1.03, 0.97), 1.1).set_trans(Tween.TRANS_SINE)
		n.tween_property(tupai, "scale", Vector2(0.99, 1.02), 1.1).set_trans(Tween.TRANS_SINE))
	# ketuk tupai: melompat
	tupai.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			bunyi.emit("lompat")
			var j := tupai.create_tween()
			j.tween_property(tupai, "position:y", y_akhir - 80.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			j.tween_property(tupai, "position:y", y_akhir, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN))

# ---------- Tombol ----------

func _buat_tombol() -> void:
	# MULAI (muncul dari bawah, lalu berdenyut)
	vis_mulai = _lapisan("mulai")
	var y_mulai := vis_mulai.position.y
	vis_mulai.position.y = y_mulai + 700.0
	var area := _area_tekan(vis_mulai, 0.12, 0.76)
	area.pressed.connect(_mulai_ditekan)
	area.mouse_entered.connect(bunyi.emit.bind("hover"))
	var tw := vis_mulai.create_tween()
	tw.tween_interval(2.6)
	tw.tween_callback(bunyi.emit.bind("muncul"))
	tw.tween_property(vis_mulai, "position:y", y_mulai, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		if sudah_ditekan:
			return
		denyut = vis_mulai.create_tween().set_loops()
		denyut.tween_property(vis_mulai, "scale", Vector2(1.06, 1.06), 0.7).set_trans(Tween.TRANS_SINE)
		denyut.tween_property(vis_mulai, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE))

func _mulai_ditekan() -> void:
	if sudah_ditekan:
		return
	sudah_ditekan = true
	if denyut != null and denyut.is_valid():
		denyut.kill()
	vis_mulai.scale = Vector2.ONE
	bunyi.emit("mulai")
	var tw := vis_mulai.create_tween()
	tw.tween_property(vis_mulai, "scale", Vector2(0.92, 0.92), 0.08)
	tw.tween_property(vis_mulai, "scale", Vector2(1.12, 1.12), 0.12)
	tw.tween_callback(mulai.emit)
