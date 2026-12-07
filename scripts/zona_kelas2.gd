extends "res://scripts/adegan.gd"
# Dasar zona Kelas 2 (Kota Kereta & Pasar). Dipakai oleh kereta.gd dan pasar.gd.
# Berisi bagian yang sama di kedua mekanik: latar stasiun, chip bintang/piala, papan soal lebar,
# banner pertanyaan, tupai, tombol bawah (KEMBALI, BANTUAN, PETUNJUK), uap, dan animasi masuk.
# Ukuran layar acuan 1376 x 768. Semua gambar benda memakai scripts/gambar_k2.gd (vektor, tajam di semua ukuran).

const Batu := preload("res://scripts/batu.gd")
const Gambar := preload("res://scripts/gambar_k2.gd")

const LATAR_STASIUN := "res://assets/latar_stasiun.png"   # 1672 x 941, ditampilkan 1376 x 768
const LATAR_CADANGAN := "res://assets/latar_kereta.png"
const UI := "res://assets/ui/"
const FONT_ANGKA := "res://assets/font/LilitaOne-Regular.ttf"
const TUPAI_DIAM := UI + "tupai_diam.png"
const TUPAI_SENANG := UI + "tupai_senang.png"

# Posisi elemen UI
const AREA_TUPAI := Rect2(14, 392, 214, 250)
const AREA_CHIP_BINTANG := Rect2(12, 8, 236, 66)
const AREA_CHIP_PIALA := Rect2(1128, 8, 236, 66)
const AREA_BANNER := Rect2(390, 10, 610, 122)
const AREA_PAPAN := Rect2(1014, 80, 350, 430)
const PUSAT_TEKS_PAPAN := Vector2(173, 119)    # pusat bagian krem papan, relatif terhadap papan
const UKURAN_TEKS_PAPAN := Vector2(276, 130)
const AREA_PESAN := Rect2(410, 140, 580, 70)
const AREA_KEMBALI := Rect2(785, 688, 185, 70)
const AREA_HELP := Rect2(980, 688, 185, 70)
const AREA_HINT := Rect2(1175, 688, 185, 70)

var squirrel: TextureRect
var papan: Control
var banner_node: PanelContainer
var bacakan_btn: Button
var chip_bintang: Batu.ChipHud
var chip_piala: Batu.ChipHud
var busy := false
var idle_tween: Tween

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

func _skala(n: Control, nilai: float, lama: float = 0.12) -> void:
	if not n.is_inside_tree():
		return
	n.create_tween().tween_property(n, "scale", Vector2(nilai, nilai), lama).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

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

# Tombol jawaban kayu (gaya sama dengan tombol jawaban Kelas 1). Sambungkan pressed di pemanggil.
func _tombol_kayu(value: String, area: Rect2, parent: Control) -> Button:
	var b := Button.new()
	b.text = value
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", _font())
	b.add_theme_font_size_override("font_size", 22 if value.length() > 8 else 36)
	for item in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(item, Color.WHITE)
	b.add_theme_color_override("font_outline_color", Color("#4a2712"))
	b.add_theme_constant_override("outline_size", 8)
	_wood_style(b, Color("#8a5a34"))
	_put(parent, b, area)
	b.pivot_offset = area.size / 2.0
	b.pressed.connect(func(): bunyi.emit("klik"))
	b.mouse_entered.connect(func(): _skala(b, 1.08))
	b.mouse_exited.connect(func(): _skala(b, 1.0))
	return b

# Gaya tombol kilap bawah (sama dengan Kelas 1)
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

func _tombol_kilap(value: String, warna: Color, jenis: String, area: Rect2, callback: Callable) -> void:
	var b := Button.new()
	b.text = value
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
	var ikon := Batu.IkonTombol.new()
	ikon.jenis = jenis
	ikon.huruf = _font()
	ikon.warna_tepi = warna.darkened(0.55)
	ikon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ikon)
	ikon.size = Vector2(40, 40)
	ikon.position = Vector2(10, area.size.y / 2.0 - 20.0 - 2.0)

# Tombol bawah berupa gambar (sprite). Bila gambar belum ada, dipakai tombol kilap vektor.
func _tombol_sprite(nama: String, label: String, warna: Color, jenis: String, area: Rect2, callback: Callable) -> void:
	var tekstur := _tex(UI + "k2s/" + nama + ".png")
	if tekstur == null:
		_tombol_kilap(label, warna, jenis, area, callback)
		return
	var b := TextureButton.new()
	b.texture_normal = tekstur
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_put(self, b, area)
	b.pivot_offset = area.size / 2.0
	b.mouse_entered.connect(_sprite_masuk.bind(b))
	b.mouse_exited.connect(_sprite_keluar.bind(b))
	b.button_down.connect(_skala.bind(b, 0.93, 0.08))
	b.button_up.connect(_skala.bind(b, 1.08))
	b.pressed.connect(func(): bunyi.emit("klik"))
	b.pressed.connect(callback)

func _sprite_masuk(b: Control) -> void:
	_skala(b, 1.08)
	b.modulate = Color(1.1, 1.1, 1.1)

func _sprite_keluar(b: Control) -> void:
	_skala(b, 1.0)
	b.modulate = Color.WHITE

# Label tebal bergaris tepi di lantai peron
func _label_lantai(value: String, area: Rect2) -> Label:
	var l := _text(value, 24, Color.WHITE, Color("#4a2712"))
	l.add_theme_font_override("font", _font())
	_put(board, l, area)
	return l

# ---------- Penyusunan layar ----------

func setup(new_task: Dictionary, title: String) -> void:
	task = new_task
	size = Vector2(LEBAR, TINGGI)

	# seluruh teks di zona ini memakai font permainan
	var tema := Theme.new()
	tema.default_font = _font()
	theme = tema

	var latar := TextureRect.new()
	var tekstur := _tex(LATAR_STASIUN)
	if tekstur == null:
		tekstur = _tex(LATAR_CADANGAN)
	latar.texture = tekstur
	latar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	latar.stretch_mode = TextureRect.STRETCH_SCALE
	latar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(self, latar, Rect2(0, 0, LEBAR, TINGGI))

	board = Control.new()
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(self, board, Rect2(0, 0, LEBAR, TINGGI))
	_build_scene()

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
	_put(self, message_box, AREA_PESAN)
	message = _text("", 17)
	message_box.add_child(message)
	message_box.visible = false

	# tombol bawah sesuai desain: KEMBALI merah, HELP biru, HINT kuning (gambar assets/ui/k2s/btn_*.png)
	_tombol_sprite("btn_kembali", "KEMBALI", Color("#d93a30"), "kembali", AREA_KEMBALI, func(): kembali.emit())
	_tombol_sprite("btn_help", "HELP", Color("#2b8fe0"), "tanya", AREA_HELP, _show_help)
	_tombol_sprite("btn_hint", "HINT", Color("#f0a81c"), "lampu", AREA_HINT, _show_hint)

	# animasi dimulai setelah layar masuk ke pohon scene
	call_deferred("_animasi_masuk")

func _buat_chip(jenis: String, area: Rect2) -> Batu.ChipHud:
	var c := Batu.ChipHud.new()
	c.jenis = jenis
	c.huruf = _font()
	c.ikon = _tex(UI + "bintang.png")
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(self, c, area)
	return c

func set_score(stars: int, trophies: int) -> void:
	chip_bintang.angka = str(stars)
	chip_piala.angka = str(trophies)
	if Batu.bintang_lalu != -1 and Batu.bintang_lalu != stars:
		_pop(chip_bintang)
	if Batu.piala_lalu != -1 and Batu.piala_lalu != trophies:
		_pop(chip_piala)
	Batu.bintang_lalu = stars
	Batu.piala_lalu = trophies

func _pop(c: Batu.ChipHud) -> void:
	if not c.is_inside_tree():
		return
	var t := c.create_tween()
	t.tween_property(c, "pop", 1.35, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(c, "pop", 1.0, 0.2)

# Diisi oleh kereta.gd dan pasar.gd
func _build_scene() -> void:
	pass

# Dipanggil di akhir animasi masuk (zona menambah animasinya sendiri)
func _animasi_adegan() -> void:
	pass

# Papan soal lebar di kanan atas. Tiang turun ke rel, jadi papan digambar di belakang kereta.
func _bangun_papan(visual: String) -> void:
	papan = Control.new()
	papan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(board, papan, AREA_PAPAN)
	papan.pivot_offset = Vector2(AREA_PAPAN.size.x / 2.0, AREA_PAPAN.size.y)
	var gambar := Gambar.PapanLebar.new()
	gambar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(papan, gambar, Rect2(Vector2.ZERO, AREA_PAPAN.size))
	var teks_papan := Batu.IsiPapan.new()
	teks_papan.huruf = _font()
	teks_papan.teks = visual if visual != "" else str(task["q"])
	teks_papan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	papan.add_child(teks_papan)
	teks_papan.size = UKURAN_TEKS_PAPAN
	teks_papan.position = PUSAT_TEKS_PAPAN - UKURAN_TEKS_PAPAN / 2.0
	teks_papan.susun()

func _bangun_tupai() -> void:
	squirrel = _sprite(TUPAI_DIAM, AREA_TUPAI, board)
	squirrel.pivot_offset = Vector2(AREA_TUPAI.size.x / 2.0, AREA_TUPAI.size.y)
	# dua goresan kuning di dekat kepala tupai (tanda seru pada desain), berdenyut pelan
	var arah_kilat := [Vector2(176.0, 372.0), Vector2(204.0, 394.0)]
	var sudut_kilat := [-0.35, 0.55]
	for i in 2:
		var k := _sprite(UI + "k2/kilat.png", Rect2(arah_kilat[i], Vector2(26.0, 27.0)), board)
		k.pivot_offset = k.size / 2.0
		k.rotation = sudut_kilat[i]
		var tw := k.create_tween().set_loops()
		tw.tween_property(k, "modulate:a", 0.3, 0.7).set_delay(0.15 * float(i)).set_trans(Tween.TRANS_SINE)
		tw.tween_property(k, "modulate:a", 1.0, 0.7).set_trans(Tween.TRANS_SINE)

# Banner pertanyaan di langit: judul, pertanyaan, dan tombol BACAKAN
func _build_banner(title: String) -> void:
	banner_node = PanelContainer.new()
	banner_node.add_theme_stylebox_override("panel", _style(Color("#fff6dc"), Color("#9a6339")))
	_put(self, banner_node, AREA_BANNER)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner_node.add_child(box)
	box.add_child(_text(title, 17, Color("#1f6985")))
	var question := _text(str(task["q"]), 24)
	question.custom_minimum_size.x = 560
	box.add_child(question)
	speak_text = str(task["q"])
	bacakan_btn = _button("BACAKAN", Color("#8862bd"), Rect2(AREA_BANNER.end.x - 124.0, 16, 112, 34), _speak, self, 17)

# ---------- Animasi ----------

func _animasi_masuk() -> void:
	if not is_inside_tree():
		await tree_entered
	await get_tree().process_frame
	# banner meluncur turun
	banner_node.position.y = -230.0
	bacakan_btn.position.y = -222.0
	var masuk := create_tween().set_parallel(true)
	masuk.tween_property(banner_node, "position:y", AREA_BANNER.position.y, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	masuk.tween_property(bacakan_btn, "position:y", 16.0, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# papan tumbuh dari tanah lalu bergoyang pelan
	papan.scale = Vector2.ZERO
	papan.create_tween().tween_property(papan, "scale", Vector2.ONE, 0.6).set_delay(0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# tupai melompat kecil saat muncul, lalu bernapas pelan
	squirrel.scale = Vector2(0.6, 0.6)
	var halo := squirrel.create_tween()
	halo.tween_property(squirrel, "scale", Vector2.ONE, 0.45).set_delay(0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	halo.tween_callback(_idle_mulai)
	var tunda := create_tween()
	tunda.tween_interval(0.9)
	tunda.tween_callback(_papan_goyang)
	_animasi_adegan()

func _papan_goyang() -> void:
	var t := papan.create_tween().set_loops()
	t.tween_property(papan, "rotation", 0.012, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(papan, "rotation", -0.012, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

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

# Tupai senang dan melompat
func _tupai_senang() -> void:
	var tekstur := _tex(TUPAI_SENANG)
	if tekstur != null:
		squirrel.texture = tekstur
	_idle_henti()
	_jump(squirrel)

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

# Kepulan uap putih yang naik, membesar, lalu memudar
func _uap(asal: Vector2, jumlah: int, besar: float) -> void:
	for i in jumlah:
		var p := Panel.new()
		var gaya := StyleBoxFlat.new()
		gaya.bg_color = Color(1, 1, 1, 0.93)
		gaya.set_corner_radius_all(100)
		gaya.set_border_width_all(2)
		gaya.border_color = Color(0.82, 0.88, 0.95, 0.9)
		p.add_theme_stylebox_override("panel", gaya)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var d := besar * randf_range(0.75, 1.15)
		p.size = Vector2(d, d)
		p.pivot_offset = p.size / 2.0
		p.position = asal - p.size / 2.0
		p.scale = Vector2(0.4, 0.4)
		board.add_child(p)
		var tunda := 0.12 * float(i)
		var tujuan := asal + Vector2(randf_range(10.0, 80.0), -randf_range(70.0, 150.0))
		var t := p.create_tween().set_parallel(true)
		t.tween_property(p, "position", tujuan - p.size / 2.0, 1.7).set_delay(tunda).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		t.tween_property(p, "scale", Vector2(1.7, 1.7), 1.7).set_delay(tunda)
		t.tween_property(p, "modulate:a", 0.0, 0.9).set_delay(tunda + 0.8)
		t.chain().tween_callback(p.queue_free)

# Benda bergoyang saat salah
func _goyang(n: Control) -> void:
	n.pivot_offset = n.size / 2.0
	var t := n.create_tween()
	for i in 3:
		t.tween_property(n, "rotation", 0.12, 0.05)
		t.tween_property(n, "rotation", -0.12, 0.05)
	t.tween_property(n, "rotation", 0.0, 0.05)
