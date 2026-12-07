extends "res://scripts/adegan.gd"
# Dapur & Pabrik Pecahan (Kelas 3). Tampilan memakai gambar desain (assets/ui/k3s/).
# Latar: latar_meja.png (1677 x 938, ditampilkan 1376 x 768). Posisi elemen ditulis dalam piksel gambar desain
# dan diubah ke layar lewat _d(). Tombol pada gambar (BACAKAN, KEMBALI, BANTUAN, PETUNJUK, CEK JAWABAN)
# memakai area ketuk transparan. Semua teks berubah digambar kode dengan font Lilita One.

const UI := "res://assets/ui/k3s/"
const LATAR := UI + "latar_meja.png"
const FILE_FONT := "res://assets/font/LilitaOne-Regular.ttf"
const SX := 1376.0 / 1677.0
const SY := 768.0 / 938.0
const AREA_TUPAI := Rect2(9, 390, 267, 283)   # dipakai main.gd untuk tupai Kelas 3
const TEKS := Color("#5b2e12")
const KRIM := Color("#fff3cf")
const GELAP := Color("#4a2712")
const PIRING_W := 209.0
const PIRING_H := 151.0
const AMBIL_W := 215.0
const AMBIL_H := 69.0

var font: Font
var kue_tex: Texture2D
var bubble: Label
var tray_label: Label
var sign_label: Label

# Pos 1
var tray_left := 0
var plates: Array[int] = []
var tray_layer: Control
var tray_slots: Array[Vector3] = []
var tray_filled: Array[bool] = []   # slot nampan mana yang masih berisi kue
var plate_units: Array = []
var plate_cookie_layers: Array = []
var plate_labels: Array = []
var plate_label_fit: Array = []
var plate_areas: Array[Rect2] = []   # kotak tiap piring (koordinat layar), untuk umpan balik visual
var fx_layer: Control               # lapisan sorotan dan animasi contoh
# Pos 2
var pieces: Array[int] = []
var cake: Control
# Pos 3
var placed := 0
var cards: Array = []
var chosen := ""
var story_options: Array = []

func setup(new_task: Dictionary, title: String) -> void:
	task = new_task
	size = Vector2(1376, 768)
	font = load(FILE_FONT) as Font if ResourceLoader.exists(FILE_FONT) else ThemeDB.fallback_font
	if ResourceLoader.exists(UI + "kue.png"):
		kue_tex = load(UI + "kue.png")

	var background := TextureRect.new()
	if ResourceLoader.exists(LATAR):
		background.texture = load(LATAR)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(self, background, Rect2(0, 0, 1376, 768))

	board = Control.new()
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(self, board, Rect2(0, 0, 1376, 768))

	star_label = _lbl("", 30, Color.WHITE, GELAP)
	_put(self, star_label, _d(130, 44, 226, 94))
	trophy_label = _lbl("", 30, Color.WHITE, GELAP)
	_put(self, trophy_label, _d(1540, 44, 1625, 94))

	var title_label := _lbl(title, 20, Color.WHITE, Color("#123f7a"))
	title_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_put(self, title_label, _d(626, 26, 1046, 58))
	_fit(title_label, 338.0, 30.0, 20, 11)

	var question := _lbl(_question_text(), 26, TEKS)
	_put(self, question, _d(556, 72, 1150, 166))
	_fit(question, 484.0, 76.0, 26, 13)
	speak_text = _question_text()

	bubble = _lbl("", 22, TEKS)
	_put(self, bubble, _d(138, 398, 390, 480))

	message_box = PanelContainer.new()
	message_box.add_theme_stylebox_override("panel", _style(Color("#fff6dc"), Color("#9a6339")))
	_put(self, message_box, Rect2(380, 592, 616, 70))
	message = _text("", 20)
	message.custom_minimum_size = Vector2(590, 50)
	message_box.add_child(message)
	message_box.visible = false

	# area ketuk di atas tombol yang sudah ada pada gambar
	_hotspot(_d(1163, 22, 1368, 96), _speak, self, 30)
	_hotspot(_d(308, 818, 640, 915), func(): kembali.emit(), self, 36)
	_hotspot(_d(686, 818, 1064, 915), _show_help, self, 36)
	_hotspot(_d(1110, 818, 1456, 915), _show_hint, self, 36)

	match str(task["jenis"]):
		"bagi":
			_bubble("Ayo, bagikan kuenya sama rata!")
			tray_left = int(task["total"])
			plates.resize(int(task["wadah"]))
			plates.fill(0)
			_build_sharing()
			_hotspot(_d(678, 623, 1055, 708), _check_sharing, self, 34)
		"pecahan":
			_bubble("Ayo, susun potongan kuenya!")
			_build_fraction()
			_hotspot(_d(678, 623, 1055, 708), _check_fraction, self, 34)
		"cerita":
			_bubble("Ayo, susun langkah hitungnya!")
			cards = task["langkah"].duplicate()
			cards.append(task["pengecoh"])
			cards.shuffle()
			story_options = task["opsi"].duplicate()
			story_options.shuffle()
			_build_story()
			_hotspot(_d(678, 623, 1055, 708), _check_story, self, 34)

	board.modulate.a = 0.0
	board.create_tween().tween_property(board, "modulate:a", 1.0, 0.35)

func set_score(stars: int, trophies: int) -> void:
	star_label.text = str(stars)
	trophy_label.text = str(trophies)

func _question_text() -> String:
	if task["jenis"] == "bagi":
		return "Bagikan %d kue sama rata ke %d piring. Jika ada sisa, biarkan di nampan." % [task["total"], task["wadah"]]
	if task["jenis"] == "pecahan":
		var text := "Gabungkan potongan menjadi %d/%d kue." % [task["atas"], task["bawah"]]
		if int(task["jumlah"]) > 0:
			text += " Pakai tepat %d potong." % task["jumlah"]
		return text
	return str(task["soal"])

# ---------- Pembantu tampilan ----------

# piksel gambar desain -> layar 1376 x 768
func _d(x0: float, y0: float, x1: float, y1: float) -> Rect2:
	return Rect2(x0 * SX, y0 * SY, (x1 - x0) * SX, (y1 - y0) * SY)

func _lbl(value: String, font_size: int, color: Color, outline: Color = Color.TRANSPARENT) -> Label:
	var l := _text(value, font_size, color, outline)
	l.add_theme_font_override("font", font)
	return l

# Kecilkan huruf sampai teks muat di kotak
func _fit(l: Label, w: float, h: float, max_size: int, min_size: int = 12) -> void:
	var f: Font = l.get_theme_font("font")
	var s := max_size
	while s > min_size:
		var measured := f.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_CENTER, w, s)
		if measured.y <= h and measured.x <= w + 1.0:
			break
		s -= 1
	l.add_theme_font_size_override("font_size", s)

func _bubble(value: String) -> void:
	bubble.text = value
	_fit(bubble, 205.0, 64.0, 24, 12)

func _hs_style(color: Color, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	return s

func _hotspot(area: Rect2, callback: Callable, parent: Control, radius: int = 24, glow: bool = true) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty := _hs_style(Color(1, 1, 1, 0), radius)
	b.add_theme_stylebox_override("normal", empty)
	b.add_theme_stylebox_override("focus", empty)
	b.add_theme_stylebox_override("hover", _hs_style(Color(1, 1, 1, 0.18 if glow else 0.0), radius))
	b.add_theme_stylebox_override("pressed", _hs_style(Color(1, 1, 1, 0.32 if glow else 0.0), radius))
	if callback.is_valid():
		b.pressed.connect(func(): bunyi.emit("klik"))
		b.pressed.connect(callback)
	if glow:
		b.mouse_entered.connect(func(): bunyi.emit("hover"))
	_put(parent, b, area)
	return b

func _pop(n: Control) -> void:
	if not n.is_inside_tree():
		return
	var base: Vector2 = n.get_meta("base", Vector2.ONE)
	# hentikan animasi lama supaya ketukan cepat tidak saling menimpa
	var old_tw = n.get_meta("pop_tween", null)
	if old_tw is Tween and old_tw.is_valid():
		old_tw.kill()
	n.scale = base
	n.pivot_offset = n.size / 2.0
	var tw := n.create_tween()
	n.set_meta("pop_tween", tw)
	tw.tween_property(n, "scale", base * 1.12, 0.08)
	tw.tween_property(n, "scale", base, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _cookie(pos: Vector2, diameter: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = kue_tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.position = pos
	t.size = Vector2(diameter, diameter)
	return t

func _wood_button(value: String, color: Color, area: Rect2, callback: Callable, font_size: int) -> Button:
	var b := _button(value, color, area, callback, board, font_size)
	b.add_theme_font_override("font", font)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.clip_text = true
	return b

func _clear_board() -> void:
	for child in board.get_children():
		board.remove_child(child)
		child.queue_free()

# ---------- Seret dan letakkan ----------

func _make_draggable(source: Control, kind: String, value: int) -> void:
	source.set_drag_forwarding(_get_drag.bind(source, kind, value), Callable(), Callable())

func _make_target(target: Control, kind: String, action: Callable) -> void:
	target.set_drag_forwarding(Callable(), _can_drop.bind(kind), _on_drop.bind(action))

func _get_drag(_at: Vector2, source: Control, kind: String, value: int) -> Variant:
	if locked or (kind == "kue" and tray_left <= 0):
		return null
	if kind == "kue":
		value = _nearest_slot(source.position + _at)
		if value < 0:
			return null
	var preview := Control.new()
	if kind == "kue":
		preview.add_child(_cookie(Vector2(-26, -26), 52.0))
	else:
		var name_text := "Potongan " + _fraction_name(value) if kind == "potong" else "Langkah"
		var l := _lbl(name_text, 26, Color.WHITE, GELAP)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.position = Vector2(-60, -16)
		preview.add_child(l)
	source.set_drag_preview(preview)
	bunyi.emit("seret")
	return {"kind": kind, "value": value}

func _can_drop(_at: Vector2, data: Variant, kind: String) -> bool:
	return not locked and data is Dictionary and data.get("kind") == kind

func _on_drop(_at: Vector2, data: Variant, action: Callable) -> void:
	bunyi.emit("letakkan")
	action.call(int(data["value"]))

# ---------- Pos 1: Bagi rata ----------

func _build_sharing() -> void:
	tray_layer = Control.new()
	tray_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(board, tray_layer, Rect2(0, 0, 1376, 768))

	# tempat tiap kue di nampan (tetap menurut nomor, kue diambil dari belakang)
	var total := int(task["total"])
	var two_rows := total > 12
	var per_row := int(ceil(total / 2.0)) if two_rows else total
	var d := 44.0 if two_rows else 62.0
	for i in total:
		var r := floori(float(i) / per_row)
		var c := i % per_row
		var in_row := mini(per_row, total - r * per_row)
		var x := 839.0 + (c - (in_row - 1) / 2.0) * 77.2
		var y := 245.0 + r * 44.0 if two_rows else 265.0
		tray_slots.append(Vector3(x, y, d))
		tray_filled.append(true)

	tray_label = _lbl("", 24, TEKS)
	tray_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_put(board, tray_label, _d(722, 319, 958, 350))

	var tray_source := _hotspot(_d(340, 208, 1340, 352), _tap_tray, board, 24, false)
	_make_draggable(tray_source, "kue", 1)

	var count := plates.size()
	var spacing := minf(260.5, 800.0 / count)
	var s := minf(1.0, spacing / 225.0)
	var first := 875.0 - spacing * (count - 1) / 2.0
	for i in count:
		var cx := first + i * spacing
		var top := 459.0 - PIRING_H * s / 2.0
		var unit := Control.new()
		unit.mouse_filter = Control.MOUSE_FILTER_IGNORE
		unit.size = Vector2(PIRING_W, PIRING_H)
		unit.scale = Vector2(SX * s, SY * s)
		unit.position = Vector2((cx - PIRING_W * s / 2.0) * SX, top * SY)
		unit.set_meta("base", unit.scale)
		board.add_child(unit)
		var tex := TextureRect.new()
		if ResourceLoader.exists(UI + "piring.png"):
			tex.texture = load(UI + "piring.png")
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tex.size = Vector2(PIRING_W, PIRING_H)
		unit.add_child(tex)
		var cookie_layer := Control.new()
		cookie_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cookie_layer.size = Vector2(PIRING_W, PIRING_H)
		unit.add_child(cookie_layer)
		plate_units.append(unit)
		plate_cookie_layers.append(cookie_layer)

		var amount := _lbl("", 22, Color("#1f4a86"))
		amount.autowrap_mode = TextServer.AUTOWRAP_OFF
		var label_rect := Rect2((cx - 70.0 * s) * SX, (top + 106.0 * s) * SY, 140.0 * s * SX, 40.0 * s * SY)
		_put(board, amount, label_rect)
		plate_labels.append(amount)
		plate_label_fit.append(label_rect.size)

		var plate_area := Rect2((cx - PIRING_W * s / 2.0) * SX, top * SY, PIRING_W * s * SX, 106.0 * s * SY)
		plate_areas.append(plate_area)
		var hit := _hotspot(plate_area, _add_cookie.bind(i), board, 40, false)
		_make_target(hit, "kue", func(v: int): _add_cookie(i, v))

		var take_rect := Rect2((cx - AMBIL_W * s / 2.0) * SX, (top + (PIRING_H + 4.0) * s) * SY, AMBIL_W * s * SX, AMBIL_H * s * SY)
		var take_tex := TextureRect.new()
		if ResourceLoader.exists(UI + "ambil.png"):
			take_tex.texture = load(UI + "ambil.png")
		take_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		take_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_put(board, take_tex, take_rect)
		_hotspot(take_rect, _take_cookie.bind(i), board, 22)
	fx_layer = Control.new()
	fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(board, fx_layer, Rect2(0, 0, 1376, 768))
	_refresh_sharing(-1)

# posisi kue di piring (piksel gambar piring), pusat piring kira-kira (104.5, 56)
func _cookie_spots(n: int) -> Array:
	var spots: Array = []
	var shown := mini(n, 18)
	var d := 20.0
	var cols := 6
	var gx := 24.0
	var gy := 20.0
	if n <= 3:
		d = 42.0
		cols = 3
		gx = 46.0
		gy = 0.0
	elif n <= 6:
		d = 34.0
		cols = 3
		gx = 38.0
		gy = 34.0
	elif n <= 12:
		d = 26.0
		cols = 4
		gx = 30.0
		gy = 24.0
	var rows := int(ceil(shown / float(cols)))
	for i in shown:
		var r := floori(float(i) / cols)
		var c := i % cols
		var in_row := mini(cols, shown - r * cols)
		spots.append(Vector3(104.5 + (c - (in_row - 1) / 2.0) * gx, 56.0 + (r - (rows - 1) / 2.0) * gy, d))
	return spots

func _refresh_sharing(pop_index: int) -> void:
	_clear_fx()
	for c in tray_layer.get_children():
		tray_layer.remove_child(c)
		c.queue_free()
	for i in tray_slots.size():
		if not tray_filled[i]:
			continue
		var sl: Vector3 = tray_slots[i]
		tray_layer.add_child(_cookie(Vector2((sl.x - sl.z / 2.0) * SX, (sl.y - sl.z / 2.0) * SY), sl.z * SX))
	tray_label.text = "Nampan : %d kue" % tray_left
	_fit(tray_label, 193.0, 26.0, 24, 12)
	for i in plates.size():
		var layer: Control = plate_cookie_layers[i]
		for c in layer.get_children():
			layer.remove_child(c)
			c.queue_free()
		for p in _cookie_spots(plates[i]):
			layer.add_child(_cookie(Vector2(p.x - p.z / 2.0, p.y - p.z / 2.0), p.z))
		var label: Label = plate_labels[i]
		label.text = "%d kue" % plates[i]
		var box: Vector2 = plate_label_fit[i]
		_fit(label, box.x, box.y, 22, 10)
	if pop_index >= 0:
		_pop(plate_cookie_layers[pop_index])
		_pop(plate_labels[pop_index])

func _nearest_slot(screen_pos: Vector2) -> int:
	var best := -1
	var best_d := INF
	for i in tray_slots.size():
		if not tray_filled[i]:
			continue
		var sl: Vector3 = tray_slots[i]
		var dist := screen_pos.distance_to(Vector2(sl.x * SX, sl.y * SY))
		if dist < best_d:
			best_d = dist
			best = i
	return best

func _add_cookie(index: int, slot: int = -1) -> void:
	if locked or tray_left <= 0:
		return
	if slot < 0 or slot >= tray_filled.size() or not tray_filled[slot]:
		slot = tray_filled.rfind(true)
	tray_filled[slot] = false
	tray_left -= 1
	plates[index] += 1
	_refresh_sharing(index)

# Ketuk kue di nampan: kue masuk ke piring yang isinya paling sedikit (urut dari kiri)
func _tap_tray() -> void:
	if locked or tray_left <= 0:
		return
	var target := 0
	for i in plates.size():
		if plates[i] < plates[target]:
			target = i
	_add_cookie(target, _nearest_slot(board.get_local_mouse_position()))

func _take_cookie(index: int) -> void:
	if locked or plates[index] <= 0:
		return
	plates[index] -= 1
	var empty := tray_filled.find(false)
	if empty >= 0:
		tray_filled[empty] = true
	tray_left += 1
	_refresh_sharing(index)

# ---------- Umpan balik visual (Pos 1) ----------

func _clear_fx() -> void:
	if fx_layer == null or not is_instance_valid(fx_layer):
		return
	for c in fx_layer.get_children():
		fx_layer.remove_child(c)
		c.queue_free()

# Sorot sebuah piring dengan bingkai berwarna dan tulisan kecil di atasnya
func _flag_plate(i: int, color: Color, text: String) -> void:
	if fx_layer == null or i >= plate_areas.size():
		return
	var area: Rect2 = plate_areas[i]
	var box := Panel.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(color.r, color.g, color.b, 0.18)
	st.border_color = color
	st.set_border_width_all(5)
	st.set_corner_radius_all(40)
	box.add_theme_stylebox_override("panel", st)
	_put(fx_layer, box, area)
	var tag := _lbl(text, 26, Color.WHITE, color.darkened(0.55))
	tag.autowrap_mode = TextServer.AUTOWRAP_OFF
	_put(fx_layer, tag, Rect2(area.position.x - 30.0, area.position.y - 38.0, area.size.x + 60.0, 34.0))
	_fit(tag, area.size.x + 60.0, 34.0, 26, 12)
	for n in [box, tag]:
		n.modulate.a = 0.0
		var tw: Tween = n.create_tween()
		tw.tween_property(n, "modulate:a", 1.0, 0.15)
		for k in 2:
			tw.tween_property(n, "modulate:a", 0.5, 0.22)
			tw.tween_property(n, "modulate:a", 1.0, 0.22)
		tw.tween_interval(1.6)
		tw.tween_property(n, "modulate:a", 0.0, 0.4)
		tw.tween_callback(n.queue_free)

# Isi piring tidak sama: yang kelebihan merah (+N lebih), yang paling sedikit kuning
func _feedback_unequal() -> void:
	_clear_fx()
	var least: int = plates.min()
	for i in plates.size():
		var diff: int = plates[i] - least
		if diff > 0:
			_flag_plate(i, Color("#e0453a"), "+%d lebih" % diff)
		else:
			_flag_plate(i, Color("#f0a020"), "paling sedikit")

# Kue masih cukup dibagi lagi: kue contoh meluncur dari nampan, satu ke tiap piring
func _feedback_leftover() -> void:
	_clear_fx()
	var count := plates.size()
	if fx_layer == null or tray_left < count:
		return
	var sources: Array[Vector2] = []
	for i in tray_slots.size():
		if tray_filled[i] and sources.size() < count:
			sources.append(Vector2(tray_slots[i].x * SX, tray_slots[i].y * SY))
	var d := 44.0
	for j in count:
		var ghost := _cookie(sources[j] - Vector2(d, d) / 2.0, d)
		fx_layer.add_child(ghost)
		var area: Rect2 = plate_areas[j]
		var target := area.position + area.size / 2.0 - Vector2(d, d) / 2.0
		var tw := ghost.create_tween()
		tw.tween_interval(j * 0.22)
		tw.tween_property(ghost, "position", target, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_callback(_flag_plate.bind(j, Color("#2e9b4f"), "+1"))
		tw.tween_interval(0.5)
		tw.tween_property(ghost, "modulate:a", 0.0, 0.3)
		tw.tween_callback(ghost.queue_free)

func _check_sharing() -> void:
	if locked:
		return
	var total := int(task["total"])
	var count := int(task["wadah"])
	var each := int(total / count)
	var rest := total % count
	if plates.min() != plates.max():
		_wrong("Isi tiap piring belum sama banyak.")
		_feedback_unequal()
	elif tray_left >= count:
		_wrong("Kue di nampan masih cukup untuk dibagi 1 lagi ke tiap piring.")
		_feedback_leftover()
	else:
		var result := "%d ÷ %d = %d" % [total, count, each]
		var proof := "%d × %d = %d" % [count, each, total]
		if rest > 0:
			result += " sisa %d" % rest
			proof = "%d × %d + %d = %d" % [count, each, rest, total]
		_right("%s\nCek dengan perkalian: %s" % [result, proof])

# ---------- Pos 2: Pecahan ----------

func _fraction_name(eighths: int) -> String:
	var names := {0: "0", 1: "1/8", 2: "1/4", 4: "1/2", 6: "3/4", 8: "1"}
	return names.get(eighths, "%d/8" % eighths)

func _used() -> int:
	var total := 0
	for p in pieces:
		total += p
	return total

func _build_fraction() -> void:
	var goal_text := "Target: %d/%d kue" % [task["atas"], task["bawah"]]
	if int(task["jumlah"]) > 0:
		goal_text += "  •  Pakai tepat %d potong" % task["jumlah"]
	var goal := _lbl(goal_text, 40, KRIM, GELAP)
	_put(board, goal, _d(380, 228, 1300, 306))
	_fit(goal, 755.0, 62.0, 40, 16)

	sign_label = _lbl("", 20, TEKS)
	sign_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_put(board, sign_label, _d(722, 319, 958, 350))

	cake = Control.new()
	_put(board, cake, Rect2(388, 293, 224, 224))
	cake.draw.connect(_draw_cake.bind(cake))
	_make_target(cake, "potong", _add_piece)

	var sizes: Array = task["potongan"]
	for i in sizes.size():
		var value := int(sizes[i])
		var xc := 870.0 + (i - (sizes.size() - 1) / 2.0) * 165.0
		var b := _button("", Color("#f6dfae"), Rect2(xc - 75.0, 322, 150, 128), _add_piece.bind(value), board)
		b.draw.connect(func(): _draw_slice(b, Vector2(75, 52), 48.0, -PI / 2.0 - value * PI / 8.0, value))
		_put(b, _lbl("+ " + _fraction_name(value), 22, Color.WHITE, GELAP), Rect2(0, 96, 150, 30))
		_make_draggable(b, "potong", value)
	_wood_button("AMBIL LAGI", Color("#8a8f96"), Rect2(720, 462, 300, 40), _remove_piece, 18)
	_refresh_fraction()

func _refresh_fraction() -> void:
	var parts: Array[String] = []
	for p in pieces:
		parts.append(_fraction_name(p))
	sign_label.text = "Piring masih kosong" if parts.is_empty() else " + ".join(parts)
	_fit(sign_label, 193.0, 26.0, 20, 9)
	cake.queue_redraw()

# Sudut satu seperdelapan = PI / 4
func _draw_slice(canvas: Control, center: Vector2, radius: float, start: float, eighths: int) -> void:
	var points := PackedVector2Array([center])
	var steps := eighths * 10
	for i in steps + 1:
		points.append(center + Vector2.from_angle(start + (eighths * PI / 4.0) * i / steps) * radius)
	canvas.draw_colored_polygon(points, Color("#8a4a25"))
	points.append(center)
	canvas.draw_polyline(points, Color("#fbe3b0"), 4.0, true)
	var middle := center + Vector2.from_angle(start + eighths * PI / 8.0) * radius * 0.65
	canvas.draw_circle(middle, radius * 0.1, Color("#e5383b"))

func _draw_cake(canvas: Control) -> void:
	var center := Vector2(112, 112)
	canvas.draw_circle(center, 110.0, Color("#6f9fb8"))
	canvas.draw_circle(center, 106.0, Color("#dcf0f8"))
	var angle := -PI / 2.0
	for p in pieces:
		_draw_slice(canvas, center, 96.0, angle, p)
		angle += p * PI / 4.0
	for i in 8:
		var edge := center + Vector2.from_angle(-PI / 2.0 + i * PI / 4.0) * 96.0
		canvas.draw_dashed_line(center, edge, Color(0.35, 0.2, 0.1, 0.45), 2.0, 8.0)
	canvas.draw_arc(center, 96.0, 0.0, TAU, 80, Color("#7a4318"), 2.0, true)

func _add_piece(value: int) -> void:
	if locked:
		return
	if _used() + value > 8:
		_say("Piringnya sudah penuh. Tekan AMBIL LAGI.")
		return
	pieces.append(value)
	_refresh_fraction()

func _remove_piece() -> void:
	if locked or pieces.is_empty():
		return
	pieces.pop_back()
	_refresh_fraction()

func _check_fraction() -> void:
	if locked:
		return
	var goal := int(task["atas"]) * 8 / int(task["bawah"])
	var needed := int(task["jumlah"])
	if _used() < goal:
		_wrong("Kuenya masih kurang dari target.")
	elif _used() > goal:
		_wrong("Kuenya melebihi target.")
	elif needed > 0 and pieces.size() != needed:
		_wrong("Besarnya sudah pas! Sekarang pakai tepat %d potong." % needed)
	else:
		var parts: Array[String] = []
		for p in pieces:
			parts.append(_fraction_name(p))
		_right("%s = %d/%d" % [" + ".join(parts), task["atas"], task["bawah"]])

# ---------- Pos 3: Langkah cerita ----------

func _build_story() -> void:
	_clear_board()
	var steps: Array = task["langkah"]
	var all_placed := placed >= steps.size()

	sign_label = _lbl("Urutan: %d/%d" % [placed, steps.size()], 20, TEKS)
	sign_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_put(board, sign_label, _d(722, 319, 958, 350))
	_fit(sign_label, 193.0, 26.0, 20, 9)

	# papan nampan: kartu langkah
	if all_placed:
		var done := _lbl("Pilih jawaban akhir di meja, lalu tekan CEK JAWABAN", 28, KRIM, GELAP)
		_put(board, done, Rect2(300, 186, 776, 66))
		_fit(done, 776.0, 66.0, 28, 14)
	else:
		var n := cards.size()
		var w := minf(190.0, (780.0 - (n - 1) * 10.0) / n)
		var x0 := 292.0 + (793.0 - (n * w + (n - 1) * 10.0)) / 2.0
		for i in n:
			var card: Array = cards[i]
			var k := steps.find(card)
			if k >= 0 and k < placed:
				continue
			var b := _wood_button("%s\n%s" % [card[0], card[1]], Color("#e39a2d"), Rect2(x0 + i * (w + 10.0), 190, w, 60), _place_card.bind(i), 15)
			_make_draggable(b, "kartu", i)

	# meja: urutan langkah
	var slots := PanelContainer.new()
	slots.add_theme_stylebox_override("panel", _style(Color("#fff3d6"), Color("#9a6339")))
	_put(board, slots, Rect2(350, 303, 410, 200))
	_make_target(slots, "kartu", _place_card)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 3)
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slots.add_child(list)
	list.add_child(_lbl("URUTAN LANGKAH", 19, Color("#1f6985")))
	for i in steps.size():
		var value := "%d.  ..." % (i + 1)
		if i < placed:
			value = "%d. %s\n%s = %s" % [i + 1, steps[i][0], steps[i][1], steps[i][2]]
		var row := _lbl(value, 16, TEKS)
		row.custom_minimum_size = Vector2(390, 46)
		list.add_child(row)

	# meja: jawaban akhir
	if all_placed:
		for i in story_options.size():
			var option := str(story_options[i])
			var color := Color("#269c63") if option == chosen else Color("#2b8db3")
			_wood_button(option, color, Rect2(790, 318 + i * 58, 270, 50), _choose.bind(option), 26)
	else:
		var wait := _lbl("Susun langkahnya dulu, ya!", 26, TEKS)
		_put(board, wait, Rect2(790, 330, 270, 110))

func _place_card(index: int) -> void:
	var steps: Array = task["langkah"]
	if locked or placed >= steps.size():
		return
	if cards[index] != steps[placed]:
		_wrong("Belum langkah yang tepat. " + str(task["hint"]))
		return
	placed += 1
	message_box.visible = false
	_build_story()

func _choose(option: String) -> void:
	if locked:
		return
	chosen = option
	_build_story()

func _check_story() -> void:
	if locked:
		return
	var steps: Array = task["langkah"]
	if placed < steps.size():
		_say("Susun dulu semua langkahnya (%d dari %d)." % [placed, steps.size()])
	elif chosen == "":
		_say("Pilih jawaban akhirnya dulu, lalu tekan CEK JAWABAN.")
	elif chosen != str(task["jawab"]):
		_wrong("Lihat hasil pada langkah terakhir.")
	else:
		_right("Jawabannya %s. Kamu menyusun langkahnya dengan benar." % chosen)

# ---------- Umpan balik, HINT, HELP ----------

func _say(value: String, color: Color = COKELAT) -> void:
	message.text = value
	message.add_theme_color_override("font_color", color)
	message_box.visible = true
	var f := message.get_theme_font("font")
	var s := 20
	while s > 12 and f.get_multiline_string_size(value, HORIZONTAL_ALIGNMENT_CENTER, 590.0, s).y > 54.0:
		s -= 1
	message.add_theme_font_size_override("font_size", s)

func _wrong(reason: String) -> void:
	_say("💡 " + reason, Color("#a84d1c"))
	_bubble("Belum tepat. Coba lagi, ya!")
	var tween := board.create_tween()
	for x in [-14.0, 12.0, -8.0, 6.0, 0.0]:
		tween.tween_property(board, "position:x", x, 0.05)
	salah.emit()

func _right(explanation: String) -> void:
	locked = true
	_say("🌟 " + explanation, Color("#1b7a3d"))
	_bubble("Hebat! +1 bintang")
	benar.emit()

func _show_hint() -> void:
	if locked:
		return
	if task["jenis"] == "bagi":
		_say("💡 Beri 1 kue ke tiap piring secara bergiliran. Berhenti jika kue tidak cukup untuk semua piring.")
		if tray_left >= plates.size():
			_feedback_leftover()
	elif task["jenis"] == "pecahan":
		var goal := int(task["atas"]) * 8 / int(task["bawah"])
		_say("💡 Garis putus-putus membagi kue menjadi 8. Target %d/%d sama dengan %d bagian." % [task["atas"], task["bawah"], goal])
	else:
		_say("💡 " + str(task["hint"]))

func _help_text() -> String:
	var guide := {
		"bagi": "1. Ketuk piring, atau seret kue dari nampan ke piring.\n2. Ketuk '↓ ambil' untuk mengembalikan kue.\n3. Buat isi semua piring sama banyak.\n4. Tekan CEK JAWABAN.",
		"pecahan": "1. Ketuk potongan, atau seret ke piring besar.\n2. Tekan AMBIL LAGI untuk membuang potongan terakhir.\n3. Samakan kue dengan target.\n4. Tekan CEK JAWABAN.",
		"cerita": "1. Baca cerita di bagian atas.\n2. Ketuk atau seret kartu di papan sesuai urutan. Ada satu kartu pengecoh.\n3. Setelah semua langkah tersusun, pilih jawaban akhir.\n4. Tekan CEK JAWABAN.",
	}
	return str(guide[task["jenis"]])
