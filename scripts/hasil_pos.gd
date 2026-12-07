extends Control
# Layar "POS SELESAI!" sesuai gambar desain (assets/ui/hasil/).
# Gambar desain dipotong menjadi lapisan:
#   latar.png      : seluruh layar tanpa bintang, tanpa teks dinamis, dan tanpa angka di chip kanan atas
#   bintang1..5    : lima bintang (muncul satu per satu)
#   tupai.png      : tupai (menimpa tupai pada latar, hanya bernapas dan membesar sedikit)
# Semua teks yang berubah (jumlah bintang, hasil, angka chip) digambar oleh kode dengan font Lilita One.
# Teks otomatis dikecilkan agar selalu muat di kotaknya, sehingga tidak saling menimpa.
# Ukuran layar acuan 1376 x 768. Koordinat konstanta R_* / PUSAT_* dalam piksel gambar desain (1681 x 936).
#
# Urutan animasi dan suara:
#   fanfare "hadiah" -> teks masuk -> bintang muncul satu per satu (denting "bintang1".."bintang5"
#   makin tinggi, angka chip bintang naik) -> konfeti -> lonceng "piala" bila pos ini baru pertama selesai.

signal bunyi(nama: String)
signal ulangi
signal ke_pilih_pos
signal ke_peta

const LEBAR := 1376.0
const TINGGI := 768.0
const GAMBAR_W := 1681.0
const GAMBAR_H := 936.0
const DIR := "res://assets/ui/hasil/"
const FILE_FONT := "res://assets/font/LilitaOne-Regular.ttf"
const COKELAT_JUDUL := Color("#6b2a05")
const COKELAT_ISI := Color("#7c3a0e")
const COKELAT_TEPI := Color("#3d1c08")
const WARNA_KILAU: Array[Color] = [Color("#ffc928"), Color("#ffe27a"), Color("#fff3b8")]

# Lima bintang (posisi pada gambar desain)
const R_BINTANG: Array[Rect2] = [
	Rect2(513, 327, 128, 130), Rect2(647, 311, 131, 134), Rect2(777, 298, 134, 138),
	Rect2(910, 312, 130, 132), Rect2(1043, 327, 127, 130)]
const R_TUPAI := Rect2(17, 377, 400, 364)
# Tombol: MAIN LAGI, PILIH POS, KEMBALI KE PETA KOTA
const R_TOMBOL: Array[Rect2] = [Rect2(255, 727, 370, 118), Rect2(653, 727, 370, 118), Rect2(1053, 727, 389, 123)]
# Kotak teks panel info (kotak dibatasi agar teks tidak menyentuh ikon dan tepi panel)
const R_TEKS_1 := Rect2(492, 492, 700, 56)   # "Kamu mengumpulkan N bintang." (di tengah)
const R_TEKS_2 := Rect2(613, 568, 600, 52)   # "Benar pada percobaan pertama: ..." (rata kiri)
const R_TEKS_3 := Rect2(613, 624, 600, 52)   # "Percobaan yang belum tepat: ..." (rata kiri)
# Angka pada chip kanan atas
const PUSAT_ANGKA_BINTANG := Vector2(1500, 51)
const LEBAR_ANGKA_BINTANG := 84.0
const PUSAT_ANGKA_PIALA := Vector2(1625, 51)
const LEBAR_ANGKA_PIALA := 44.0
const PUSAT_IKON_PIALA := Vector2(1582, 51)

var huruf: Font
var kanvas: Control
var bintang_node: Array[Control] = []
var teks_info: Array[Teks] = []
var teks_info_y: Array[float] = []
var teks_chip_bintang: Teks
var teks_chip_piala: Teks
var tupai: Control
var konfeti: Konfeti
var n_bintang := 5
var jumlah_bintang := 5
var pos_baru := false
var awal_bintang := 0
var akhir_bintang := 0
var awal_piala := 0
var akhir_piala := 0
var sudah_pilih := false

# ---------- Kelas pembantu ----------

# Teks satu baris. Ukuran huruf dikecilkan otomatis sampai lebar teks muat di dalam kotak.
class Teks extends Control:
	var teks := "":
		set(v):
			teks = v
			queue_redraw()
	var huruf: Font
	var ukuran := 30
	var ukuran_min := 11
	var warna := Color.WHITE
	var warna_tepi := Color(0, 0, 0, 0)
	var tebal_tepi := 0
	var rata_kiri := false

	func _draw() -> void:
		if huruf == null or teks == "":
			return
		var u := ukuran
		var batas := size.x - float(tebal_tepi)
		var w := huruf.get_string_size(teks, HORIZONTAL_ALIGNMENT_LEFT, -1, u).x
		while w > batas and u > ukuran_min:
			u -= 1
			w = huruf.get_string_size(teks, HORIZONTAL_ALIGNMENT_LEFT, -1, u).x
		var x := float(tebal_tepi) / 2.0 if rata_kiri else (size.x - w) / 2.0
		var dasar := Vector2(x, size.y / 2.0 + float(u) * 0.35)
		if tebal_tepi > 0:
			draw_string_outline(huruf, dasar, teks, HORIZONTAL_ALIGNMENT_LEFT, -1, u, tebal_tepi, warna_tepi)
		draw_string(huruf, dasar, teks, HORIZONTAL_ALIGNMENT_LEFT, -1, u, warna)

# Kilau empat sudut
class Kilau extends Control:
	var warna := Color(1, 0.8, 0.2, 1)

	func _draw() -> void:
		var c := size / 2.0
		var r := size.x / 2.0
		var tipis := r * 0.18
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(tipis, -tipis), c + Vector2(r, 0), c + Vector2(tipis, tipis), c + Vector2(0, r), c + Vector2(-tipis, tipis), c + Vector2(-r, 0), c + Vector2(-tipis, -tipis)]), warna)

class Butir:
	var p := Vector2.ZERO
	var v := Vector2.ZERO
	var r := 0.0
	var vr := 0.0
	var w := 10.0
	var h := 6.0
	var c := Color.WHITE
	var umur := 0.0
	var maks := 2.0

# Konfeti warna-warni yang jatuh karena gravitasi
class Konfeti extends Control:
	const WARNA: Array[Color] = [Color("#ff5a5f"), Color("#ffc83d"), Color("#3ddc84"), Color("#3da9ff"), Color("#b36bff"), Color("#ff8fd0")]
	var butir: Array[Butir] = []

	func _ready() -> void:
		set_process(false)

	func luncurkan(jumlah: int, asal: Vector2, sebar: float, sudut_min: float, sudut_maks: float, kecepatan: float) -> void:
		for i in jumlah:
			var b := Butir.new()
			b.p = asal + Vector2(randf_range(-sebar, sebar), randf_range(-sebar * 0.2, sebar * 0.2))
			b.v = Vector2.from_angle(randf_range(sudut_min, sudut_maks)) * randf_range(kecepatan * 0.45, kecepatan)
			b.r = randf() * TAU
			b.vr = randf_range(-9.0, 9.0)
			b.w = randf_range(9.0, 16.0)
			b.h = randf_range(5.0, 9.0)
			b.c = WARNA[randi() % WARNA.size()]
			b.maks = randf_range(1.8, 2.8)
			butir.append(b)
		set_process(true)

	func _process(delta: float) -> void:
		var hidup: Array[Butir] = []
		for b in butir:
			b.umur += delta
			b.v = Vector2(b.v.x * (1.0 - 0.55 * delta), b.v.y + 820.0 * delta)
			b.p += b.v * delta
			b.r += b.vr * delta
			if b.umur < b.maks and b.p.y < size.y + 30.0:
				hidup.append(b)
		butir = hidup
		queue_redraw()
		if butir.is_empty():
			set_process(false)

	func _draw() -> void:
		for b in butir:
			var a := clampf((b.maks - b.umur) / 0.5, 0.0, 1.0)
			draw_set_transform(b.p, b.r, Vector2(1.0, 0.25 + 0.75 * absf(cos(b.r * 1.7))))
			draw_rect(Rect2(-b.w / 2.0, -b.h / 2.0, b.w, b.h), Color(b.c.r, b.c.g, b.c.b, a))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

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

# Ukuran huruf terbesar (maks ... minim) yang membuat isi muat dalam lebar tertentu
func _muat(isi: String, lebar: float, maks: int, minim: int = 12) -> int:
	var u := maks
	while u > minim and huruf.get_string_size(isi, HORIZONTAL_ALIGNMENT_LEFT, -1, u).x > lebar:
		u -= 1
	return u

func _buat_teks(isi: String, r: Rect2, ukuran: int, warna: Color, kiri: bool) -> Teks:
	var t := Teks.new()
	t.huruf = huruf
	t.teks = isi
	t.ukuran = ukuran
	t.warna = warna
	t.rata_kiri = kiri
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(kanvas, t, r)
	return t

func _nanti(tunda: float, fungsi: Callable) -> void:
	var t := create_tween()
	t.tween_interval(tunda)
	t.tween_callback(fungsi)

func _nanti_di(n: Node, tunda: float, fungsi: Callable) -> void:
	var t := n.create_tween()
	t.tween_interval(tunda)
	t.tween_callback(fungsi)

# ---------- Penyusunan layar ----------

# jumlah: bintang yang diperoleh pos ini, benar_pertama dan salah: hasil pos,
# total_bintang dan total_piala: angka setelah pos ini, baru: true bila pos ini baru pertama kali selesai
func setup(jumlah: int, benar_pertama: int, salah: int, total_bintang: int, total_piala: int, baru: bool) -> void:
	size = Vector2(LEBAR, TINGGI)
	if ResourceLoader.exists(FILE_FONT):
		huruf = load(FILE_FONT) as Font
	else:
		huruf = ThemeDB.fallback_font
	jumlah_bintang = jumlah
	n_bintang = clampi(jumlah, 0, R_BINTANG.size())
	pos_baru = baru
	akhir_bintang = total_bintang
	awal_bintang = maxi(0, total_bintang - jumlah)
	akhir_piala = total_piala
	awal_piala = maxi(0, total_piala - (1 if baru else 0))

	kanvas = Control.new()
	kanvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(kanvas)
	kanvas.position = Vector2.ZERO
	kanvas.size = size
	kanvas.pivot_offset = size / 2.0

	_gambar(kanvas, "latar", Rect2(0, 0, LEBAR, TINGGI))
	_susun_info(benar_pertama, salah)
	_susun_chip()
	_susun_tupai()
	_susun_bintang()
	_susun_tombol()
	konfeti = Konfeti.new()
	konfeti.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(kanvas, konfeti, Rect2(Vector2.ZERO, size))

	# keadaan awal sebelum animasi
	kanvas.modulate.a = 0.0
	kanvas.scale = Vector2(0.94, 0.94)
	call_deferred("_animasi")

func _susun_info(benar_pertama: int, salah: int) -> void:
	var t1 := "Kamu mengumpulkan %d bintang." % jumlah_bintang
	var t2 := "Benar pada percobaan pertama: %d dari %d" % [benar_pertama, jumlah_bintang]
	var t3 := "Percobaan yang belum tepat: %d" % salah
	var r1 := _f(R_TEKS_1)
	var r2 := _f(R_TEKS_2)
	var r3 := _f(R_TEKS_3)
	# dua baris bawah memakai ukuran huruf yang sama (yang paling kecil dari keduanya)
	var u23 := mini(_muat(t2, r2.size.x, 30), _muat(t3, r3.size.x, 30))
	var u1 := _muat(t1, r1.size.x, 40)
	teks_info.append(_buat_teks(t1, r1, u1, COKELAT_JUDUL, false))
	teks_info.append(_buat_teks(t2, r2, u23, COKELAT_ISI, true))
	teks_info.append(_buat_teks(t3, r3, u23, COKELAT_ISI, true))
	for n in teks_info:
		teks_info_y.append(n.position.y)
		n.modulate.a = 0.0

func _susun_chip() -> void:
	teks_chip_bintang = _teks_chip(PUSAT_ANGKA_BINTANG, LEBAR_ANGKA_BINTANG, str(awal_bintang))
	teks_chip_piala = _teks_chip(PUSAT_ANGKA_PIALA, LEBAR_ANGKA_PIALA, str(awal_piala))

func _teks_chip(pusat: Vector2, lebar: float, isi: String) -> Teks:
	var r := _f(Rect2(pusat - Vector2(lebar / 2.0, 26.0), Vector2(lebar, 52.0)))
	var t := _buat_teks(isi, r, 32, Color.WHITE, false)
	t.warna_tepi = COKELAT_TEPI
	t.tebal_tepi = 7
	t.pivot_offset = t.size / 2.0
	return t

func _susun_tupai() -> void:
	tupai = _gambar(kanvas, "tupai", _f(R_TUPAI))
	# berporos di kaki agar hanya meregang ke atas (selalu menutupi tupai pada latar)
	tupai.pivot_offset = Vector2(tupai.size.x * 0.55, tupai.size.y)

func _susun_bintang() -> void:
	for i in n_bintang:
		var s := _gambar(kanvas, "bintang%d" % (i + 1), _f(R_BINTANG[i]))
		s.pivot_offset = s.size / 2.0
		s.scale = Vector2.ZERO
		bintang_node.append(s)

func _susun_tombol() -> void:
	_tombol(R_TOMBOL[0], func(): ulangi.emit())
	_tombol(R_TOMBOL[1], func(): ke_pilih_pos.emit())
	_tombol(R_TOMBOL[2], func(): ke_peta.emit())

# Area ketuk tak terlihat dengan sorotan putih tipis saat disentuh
func _tombol(area_gambar: Rect2, aksi: Callable) -> void:
	var area := _f(area_gambar)
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for item in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(item, StyleBoxEmpty.new())
	_put(kanvas, b, area)
	var s := StyleBoxFlat.new()
	s.bg_color = Color(1, 1, 1, 0.20)
	s.set_corner_radius_all(int(area.size.y * 0.42))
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
	b.pressed.connect(func(): _pilih(aksi))

func _pilih(aksi: Callable) -> void:
	if sudah_pilih:
		return
	sudah_pilih = true
	bunyi.emit("klik")
	_nanti(0.12, aksi)

# ---------- Animasi ----------

func _animasi() -> void:
	if not is_inside_tree():
		return
	# layar masuk
	var masuk := kanvas.create_tween().set_parallel(true)
	masuk.tween_property(kanvas, "modulate:a", 1.0, 0.30)
	masuk.tween_property(kanvas, "scale", Vector2.ONE, 0.50).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# fanfare hadiah
	_nanti(0.10, func(): bunyi.emit("hadiah"))

	# teks panel info masuk bergantian
	for i in teks_info.size():
		var n := teks_info[i]
		var y0 := teks_info_y[i]
		n.position.y = y0 + 16.0
		var d := 0.55 + 0.16 * float(i)
		var t := n.create_tween().set_parallel(true)
		t.tween_property(n, "modulate:a", 1.0, 0.35).set_delay(d)
		t.tween_property(n, "position:y", y0, 0.40).set_delay(d).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# bintang muncul satu per satu
	var mulai := 0.95
	var jeda := 0.30
	for i in n_bintang:
		_nanti(mulai + jeda * float(i), _muncul_bintang.bind(i))
	_nanti(mulai + jeda * float(n_bintang) + 0.10, _hadiah_akhir)
	_nanti_di(tupai, 1.2, _tupai_bernapas)

func _muncul_bintang(i: int) -> void:
	if i >= bintang_node.size():
		return
	var s := bintang_node[i]
	bunyi.emit("bintang%d" % (i + 1))
	s.rotation = deg_to_rad(-28.0)
	var t := s.create_tween().set_parallel(true)
	t.tween_property(s, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(s, "rotation", 0.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_percikan(s.position + s.size / 2.0, 7)
	teks_chip_bintang.teks = str(mini(akhir_bintang, awal_bintang + i + 1))
	_pop(teks_chip_bintang)
	_nanti_di(s, 0.60, _bintang_berdenyut.bind(s, float(i)))

func _bintang_berdenyut(s: Control, fase: float) -> void:
	var t := s.create_tween().set_loops()
	t.tween_interval(fase * 0.12)
	t.tween_property(s, "scale", Vector2(1.06, 1.06), 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(s, "scale", Vector2.ONE, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# kilau acak di bintang
	_kilau_acak(s)

func _kilau_acak(s: Control) -> void:
	var t := s.create_tween().set_loops()
	t.tween_interval(randf_range(1.6, 3.0))
	t.tween_callback(func():
		if is_inside_tree():
			_percikan(s.position + s.size / 2.0 + Vector2(randf_range(-30.0, 30.0), randf_range(-30.0, 30.0)), 2))

# Setelah bintang terakhir: konfeti, dan lonceng piala bila pos ini baru pertama selesai
func _hadiah_akhir() -> void:
	if not is_inside_tree():
		return
	teks_chip_bintang.teks = str(akhir_bintang)
	konfeti.luncurkan(34, Vector2(110.0, TINGGI - 70.0), 40.0, -PI * 0.42, -PI * 0.12, 1000.0)
	konfeti.luncurkan(34, Vector2(LEBAR - 110.0, TINGGI - 70.0), 40.0, -PI * 0.88, -PI * 0.58, 1000.0)
	konfeti.luncurkan(30, Vector2(LEBAR / 2.0, -20.0), LEBAR * 0.38, PI * 0.35, PI * 0.65, 160.0)
	var t := tupai.create_tween()
	t.tween_property(tupai, "scale", Vector2(1.04, 1.09), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(tupai, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if pos_baru:
		bunyi.emit("piala")
		teks_chip_piala.teks = str(akhir_piala)
		_pop(teks_chip_piala)
		_percikan(_titik(PUSAT_IKON_PIALA), 10)
	else:
		bunyi.emit("kilau")

func _tupai_bernapas() -> void:
	var t := tupai.create_tween().set_loops()
	t.tween_property(tupai, "scale", Vector2(1.0, 1.03), 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(tupai, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _pop(n: Control) -> void:
	n.pivot_offset = n.size / 2.0
	n.scale = Vector2(1.45, 1.45)
	n.create_tween().tween_property(n, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# Percikan kilau emas ke segala arah dari satu titik
func _percikan(pusat: Vector2, jumlah: int) -> void:
	for i in jumlah:
		var k := Kilau.new()
		k.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ukuran := randf_range(14.0, 30.0)
		k.size = Vector2(ukuran, ukuran)
		k.pivot_offset = k.size / 2.0
		k.warna = WARNA_KILAU[randi() % WARNA_KILAU.size()]
		kanvas.add_child(k)
		var arah := Vector2.from_angle(randf() * TAU)
		k.position = pusat + arah * randf_range(8.0, 36.0) - k.size / 2.0
		k.scale = Vector2.ZERO
		var tujuan := pusat + arah * randf_range(55.0, 105.0) - k.size / 2.0
		var t := k.create_tween().set_parallel(true)
		t.tween_property(k, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(k, "position", tujuan, 0.60).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(k, "rotation", randf_range(-1.5, 1.5), 0.60)
		t.tween_property(k, "modulate:a", 0.0, 0.30).set_delay(0.30)
		t.chain().tween_callback(k.queue_free)
