extends Control
# Kerangka bersama zona permainan (Kelas 1, 2, dan 3).
# Semua zona memakai HUD, tombol bawah, bantuan, petunjuk, dan sinyal yang sama,
# sehingga tampilannya seragam. Ukuran layar acuan: 1376 x 768.

signal bunyi(nama: String)
signal benar
signal salah
signal kembali

const COKELAT := Color("#59351e")
const LEBAR := 1376.0
const TINGGI := 768.0
const FILE_TUPAI := "res://assets/tupai.png"

var task: Dictionary = {}
var locked := false
var board: Control       # lapisan benda permainan
var message: Label
var message_box: PanelContainer
var star_label: Label
var trophy_label: Label
var popup: Control
var speak_text := ""

# ---------- Kerangka ----------

# Dipakai Kelas 1 dan 2. Kelas 3 (dapur) membuat setup sendiri.
func setup(new_task: Dictionary, title: String) -> void:
	task = new_task
	size = Vector2(LEBAR, TINGGI)
	var back := Control.new()
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.draw.connect(_draw_background.bind(back))
	_put(self, back, Rect2(0, 0, LEBAR, TINGGI))
	board = Control.new()
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(self, board, Rect2(0, 0, LEBAR, TINGGI))
	_build_scene()
	_build_banner(title)
	_build_hud()
	message_box = PanelContainer.new()
	message_box.add_theme_stylebox_override("panel", _style(Color("#fff6dc"), Color("#9a6339")))
	_put(self, message_box, Rect2(500, 566, 700, 88))
	message = _text("", 21)
	message_box.add_child(message)
	message_box.visible = false
	_build_bottom_bar(0.0)

# Dapat diganti oleh tiap zona
func _draw_background(_canvas: Control) -> void:
	pass

func _build_scene() -> void:
	pass

func _hint_text() -> String:
	return str(task.get("hint", ""))

func _help_text() -> String:
	return ""

# Gambar latar buatan sendiri (opsional). Letakkan PNG 1376 x 768 di assets/
# dengan nama yang ditentukan zona, maka gambar itu dipakai menggantikan gambar kode.
func _draw_custom(canvas: Control, path: String) -> bool:
	if not ResourceLoader.exists(path):
		return false
	var texture := load(path) as Texture2D
	if texture == null:
		return false
	canvas.draw_texture_rect(texture, Rect2(0, 0, LEBAR, TINGGI), false)
	return true

func _build_banner(title: String) -> void:
	var banner := PanelContainer.new()
	banner.add_theme_stylebox_override("panel", _style(Color("#fff6dc"), Color("#9a6339")))
	_put(self, banner, Rect2(230, 10, 916, 196))
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_child(box)
	box.add_child(_text(title, 19, Color("#1f6985")))
	var visual := str(task.get("visual", ""))
	if visual != "":
		box.add_child(_text(visual, 40, Color("#9a5c2c")))
	var question := _text(str(task["q"]), 25)
	question.custom_minimum_size.x = 820
	box.add_child(question)
	speak_text = str(task["q"])
	_button("BACAKAN", Color("#8862bd"), Rect2(1014, 18, 124, 40), _speak, self, 18)

func _build_hud() -> void:
	star_label = _hud_chip("⭐ 0", Rect2(20, 16, 190, 58))
	trophy_label = _hud_chip("🏆 0", Rect2(1166, 16, 190, 58))

func _hud_chip(value: String, area: Rect2) -> Label:
	var chip := PanelContainer.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_theme_stylebox_override("panel", _style(Color("#8a5a34"), Color("#5a351a"), 29))
	_put(self, chip, area)
	var label := _text(value, 30, Color.WHITE, Color("#4a2712"))
	chip.add_child(label)
	return label

func set_score(stars: int, trophies: int) -> void:
	star_label.text = "⭐ %d" % stars
	trophy_label.text = "🏆 %d" % trophies

# Tombol bawah yang sama di semua zona: KEMBALI, BANTUAN, PETUNJUK.
# "cover" memperbesar tombol agar menutupi tombol bawaan pada gambar latar dapur.
func _build_bottom_bar(cover: float) -> void:
	var pad := Vector2(cover, cover)
	var areas: Array[Rect2] = [
		Rect2(496, 664, 280, 84),
		Rect2(800, 664, 270, 84),
		Rect2(1086, 664, 270, 84),
	]
	var labels: Array[String] = ["KEMBALI", "BANTUAN", "PETUNJUK"]
	var colors: Array[Color] = [Color("#e0533f"), Color("#2b8db3"), Color("#f0a81c")]
	var actions: Array[Callable] = [func(): kembali.emit(), _show_help, _show_hint]
	for i in 3:
		var a := areas[i]
		_button(labels[i], colors[i], Rect2(a.position - pad, a.size + pad * 2.0), actions[i], self, 32)

# ---------- Komponen ----------

func _put(parent: Control, node: Control, area: Rect2) -> void:
	parent.add_child(node)
	node.position = area.position
	node.size = area.size
	# Label berpembungkus teks (autowrap): saat pertama diberi ukuran, lebarnya masih 0 sehingga tinggi minimumnya
	# membengkak (tiap huruf satu baris) dan teks yang rata-tengah vertikal bergeser jauh dari kotaknya
	# (angka JUMLAH UANG, rincian puluhan/satuan, rumus di bawah tombol jawaban). Ukuran dipasang ulang
	# setelah lebarnya berlaku, supaya tinggi minimum dihitung dengan benar dan label kembali ke kotaknya.
	if node is Label:
		node.set_deferred("size", area.size)

func _style(color: Color, border: Color = Color.TRANSPARENT, radius: int = 18) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	if border.a > 0:
		s.set_border_width_all(3)
		s.border_color = border
	s.set_content_margin_all(6)
	return s

func _text(value: String, font_size: int, color: Color = COKELAT, outline: Color = Color.TRANSPARENT) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	if outline.a > 0:
		l.add_theme_color_override("font_outline_color", outline)
		l.add_theme_constant_override("outline_size", 7)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _button(value: String, color: Color, area: Rect2, callback: Callable, parent: Control, font_size: int = 22) -> Button:
	var b := Button.new()
	b.text = value
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font_size)
	for item in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(item, Color.WHITE)
	b.add_theme_color_override("font_outline_color", COKELAT)
	b.add_theme_constant_override("outline_size", 5)
	b.add_theme_stylebox_override("normal", _style(color, color.darkened(0.35)))
	b.add_theme_stylebox_override("hover", _style(color.lightened(0.12), color.darkened(0.35)))
	b.add_theme_stylebox_override("pressed", _style(color.darkened(0.1), color.darkened(0.35)))
	if callback.is_valid():
		b.pressed.connect(func(): bunyi.emit("klik"))
		b.pressed.connect(callback)
	_put(parent, b, area)
	return b

func _make_squirrel(area: Rect2) -> TextureRect:
	var t := TextureRect.new()
	if ResourceLoader.exists(FILE_TUPAI):
		t.texture = load(FILE_TUPAI)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(board, t, area)
	return t

func _say(value: String, color: Color = COKELAT) -> void:
	message.text = value
	message.add_theme_color_override("font_color", color)
	message_box.visible = true

# ---------- Animasi ----------

func _jump(node: Control) -> void:
	var home := node.position
	var tween := create_tween()
	tween.tween_callback(func(): bunyi.emit("lompat"))
	tween.tween_property(node, "position:y", home.y - 70.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, "position:y", home.y, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

func _shake(node: Control) -> void:
	var base_x := node.position.x
	var tween := node.create_tween()
	for dx in [-12.0, 10.0, -6.0, 4.0, 0.0]:
		tween.tween_property(node, "position:x", base_x + dx, 0.05)

# ---------- Umpan balik, PETUNJUK, BANTUAN, BACAKAN ----------

func _wrong(reason: String) -> void:
	_say("💡 " + reason, Color("#a84d1c"))
	salah.emit()

func _right(explanation: String) -> void:
	locked = true
	_say("🌟 " + explanation, Color("#1b7a3d"))
	benar.emit()

func _show_hint() -> void:
	if locked:
		return
	_say("💡 " + _hint_text())

func _show_help() -> void:
	if popup != null:
		return
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	popup = dim
	_put(self, popup, Rect2(0, 0, LEBAR, TINGGI))
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(Color("#fff6dc"), Color("#9a6339")))
	_put(popup, panel, Rect2(288, 160, 800, 330))
	panel.add_child(_text("CARA BERMAIN\n\n" + _help_text(), 24))
	_button("MENGERTI", Color("#269c63"), Rect2(568, 512, 240, 62), _close_help, popup)

func _close_help() -> void:
	if popup != null:
		popup.queue_free()
		popup = null

# Membacakan soal dengan suara perangkat (jika tersedia) untuk anak yang belum lancar membaca
func _speak() -> void:
	var voices: PackedStringArray = DisplayServer.tts_get_voices_for_language("id")
	if voices.is_empty():
		_say("🔈 Suara pembaca belum tersedia di perangkat ini.")
		return
	DisplayServer.tts_stop()
	DisplayServer.tts_speak(speak_text, voices[0])
