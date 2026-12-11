extends Control
# Petualangan Kota Angka
# Alur: Peta Kota -> Pilih Pos -> 5 Soal -> Ringkasan -> Peta Kota

const Soal := preload("res://scripts/soal.gd")
const SoalDapur := preload("res://scripts/soal_dapur.gd")
const Dapur := preload("res://scripts/dapur.gd")
const Batu := preload("res://scripts/batu.gd")
const PilihPos := preload("res://scripts/pilih_pos.gd")
const PilihPosDesain := preload("res://scripts/pilih_pos_desain.gd")
const PilihPosDapur := preload("res://scripts/pilih_pos_dapur.gd")
const Awan := preload("res://scripts/awan.gd")
const LayarMenu := preload("res://scripts/layar_menu.gd")
const LayarMulai := preload("res://scripts/layar_mulai.gd")
const EfekPeta := preload("res://scripts/efek_peta.gd")
const HasilPos := preload("res://scripts/hasil_pos.gd")
const Kereta := preload("res://scripts/kereta.gd")
const Pasar := preload("res://scripts/pasar.gd")
const TokoData := preload("res://scripts/toko_data.gd")
const Aksesori := preload("res://scripts/aksesori.gd")
const FILE_LATAR_DAPUR_BLUR := "res://assets/latar_dapur_blur.png"
const GAMBAR_PETA := preload("res://assets/peta_utama.png")
const GAMBAR_LATAR := preload("res://assets/latar_blur.png")
# Audio dan tupai dimuat saat game berjalan, agar script tetap terbaca
# walaupun ada file yang belum selesai diimpor
const FOLDER_SUARA := "res://assets/suara/"
const NAMA_SFX: Array[String] = ["klik", "seret", "letakkan", "lompat", "benar", "salah", "selesai", "awan_tutup", "awan_buka", "muncul", "sapa", "kilau", "hover", "mulai", "kembali", "hadiah", "ding", "bintang1", "bintang2", "bintang3", "bintang4", "bintang5", "piala", "kereta_tiba", "kereta_pergi"]
const FILE_TUPAI := "res://assets/tupai.png"
const VOLUME_MUSIK := {"peta": -12.0, "soal": -16.0, "peta2": -13.0, "soal2": -17.0, "latar": -12.0} # makin kecil, makin pelan
const POSISI_TUPAI := Vector2(24, 584)
# Semua posisi tombol di peta memakai piksel gambar asli
const UKURAN_PETA := Vector2(1376, 768)
const FILE_LAMA := "user://progres.cfg"      # sebelum ada profil pemain; dipindahkan menjadi profil pertama
const FILE_PROFIL := "user://profil.cfg"
const MAKS_PROFIL := 4
const BONUS_HARIAN := 10
const WARNA_POS: Array[Color] = [Color("#4f9f45"), Color("#d98a1f"), Color("#8862bd")]
const NAMA_POS: Array[String] = ["Pemanasan", "Tantangan", "Ahli Angka"]
const NAMA_POS_DAPUR: Array[String] = ["Bagi Rata", "Pecahan Kue", "Cerita Bertahap"]

var current_class := 1
var current_stage := 1
var question_index := 0
var first_try_count := 0
var wrong_count := 0
var missed_this_question := false
var total_stars := 0
var best: Dictionary = {} # "kelas-pos" -> hasil terbaik (benar pada percobaan pertama)
var sound_on := true
var music_on := true
var music_player: AudioStreamPlayer
var screen_id := 0 # mencegah jeda lama melompatkan halaman

var home: AspectRatioContainer
var home_layer: Control
var star_label: Label
var trophy_label: Label
var page: Control
var top_bar: HBoxContainer
var content: VBoxContainer
var fx_layer: Control
var sfx: Dictionary = {}
var sfx_players: Array[AudioStreamPlayer] = []
var next_player := 0
var current_track := ""
var volume_tween: Tween
var mascot: TextureRect
var mascot_home := POSISI_TUPAI
var track_diminta := "peta"   # lagu yang diminta layar; lagu nyata bisa "peta2"/"soal2" bila Musik Baru dipakai
var jeda_aksesori := 0.0
var soal_pos: Array = [] # soal acak untuk pos yang sedang dimainkan
var laporan: Dictionary = {}   # topik -> {"b": benar pada percobaan pertama, "s": salah}, untuk Laporan Belajar
var hari_terakhir := -1        # nomor hari terakhir bermain (untuk hadiah harian)
var beruntun := 0              # jumlah hari berturut-turut bermain
var harian_selesai := -1       # nomor hari saat Tantangan Harian terakhir diselesaikan
var mode_harian := false       # true saat pos yang dimainkan adalah Tantangan Harian
var hadiah_dicek := false      # hadiah harian dicek sekali per sesi
var tombol_harian: Button
var harian_hari := -1          # tantangan harian ditetapkan sekali per hari agar tidak berubah di tengah jalan
var harian_kelas := 0
var harian_pos := 0
var harian_topik := ""
var profil: Array = []         # [{"id": int, "nama": String}]
var profil_aktif := 0          # 0 = belum ada pemain yang dipilih
var adegan = null # zona yang sedang tampil (Batu, Kereta, atau Dapur)
var page_background: TextureRect
var jump_tween: Tween
var efek # lapisan efek animasi di peta kota
var awan # lapisan awan untuk pindah halaman
var dalam_transisi := false # true saat layar diganti di balik awan
var awan_sibuk := false

func _process(delta: float) -> void:
	# pasang aksesori Toko pada tupai dan pelangi pada layar permainan (sekali saja untuk tiap gambar)
	jeda_aksesori -= delta
	if jeda_aksesori > 0.0:
		return
	jeda_aksesori = 0.05
	Aksesori.pasang_semua(self)
	if adegan != null and is_instance_valid(adegan) and adegan is Control:
		var layar_permainan: bool = adegan.has_method("_build_scene") or adegan.has_method("setup_pos") or adegan.get("task") != null
		if layar_permainan:
			Aksesori.pasang_pelangi(adegan)

func _ready() -> void:
	_muat_daftar_profil()
	_buat_ajakan_putar()
	_build_page()
	_build_home()
	_build_mascot()
	fx_layer = Control.new()
	fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fx_layer)
	_full(fx_layer)
	awan = Awan.new()
	add_child(awan)
	_full(awan)
	_build_audio()
	# layar awal: mulai tertutup awan, lalu awan menyibak
	awan.tutup_instan()
	dalam_transisi = true
	_show_start()
	dalam_transisi = false
	awan_sibuk = true
	await get_tree().process_frame
	await get_tree().process_frame
	_play("awan_buka")
	await awan.buka()
	awan_sibuk = false

# ---------- Kerangka ----------

func _full(node: Control) -> void:
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _build_page() -> void:
	page = Control.new()
	add_child(page)
	_full(page)
	var background := TextureRect.new()
	page_background = background
	background.texture = GAMBAR_LATAR
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	page.add_child(background)
	_full(background)
	var margin := MarginContainer.new()
	page.add_child(margin)
	_full(margin)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 40)
	for side in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 22)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)
	top_bar = HBoxContainer.new()
	column.add_child(top_bar)
	content = VBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 14)
	column.add_child(content)

func _build_home() -> void:
	var border := ColorRect.new()
	border.color = Color("#3f8f3a")
	home = AspectRatioContainer.new()
	home.ratio = UKURAN_PETA.x / UKURAN_PETA.y
	add_child(border)
	_full(border)
	add_child(home)
	_full(home)
	home.visibility_changed.connect(func(): border.visible = home.visible)

	home_layer = Control.new()
	home.add_child(home_layer)
	var map := TextureRect.new()
	map.texture = GAMBAR_PETA
	map.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map.stretch_mode = TextureRect.STRETCH_SCALE
	map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	home_layer.add_child(map)
	_full(map)
	efek = EfekPeta.new()
	_place(efek, Rect2(0, 0, UKURAN_PETA.x, UKURAN_PETA.y))
	efek.kilau.connect(func():
		if home.visible and not awan_sibuk:
			_play("kilau"))

	# Zona kelas: area gambar dan papan nama
	_hotspot(Rect2(110, 275, 345, 200), func(): _show_stages(1, true), false)
	_hotspot(Rect2(164, 479, 178, 58), func(): _show_stages(1, true))
	_hotspot(Rect2(480, 210, 425, 345), func(): _show_stages(2, true), false)
	_hotspot(Rect2(609, 558, 179, 57), func(): _show_stages(2, true))
	_hotspot(Rect2(975, 210, 340, 335), func(): _show_stages(3, true), false)
	_hotspot(Rect2(1062, 548, 178, 57), func(): _show_stages(3, true))
	# Tupai: ketuk untuk melihatnya melompat
	_hotspot(Rect2(10, 545, 230, 215), _tupai_peta_diketuk, false)
	# Tombol bawah
	_hotspot(Rect2(801, 663, 272, 85), _show_shop)
	_hotspot(Rect2(1094, 663, 265, 85), _show_settings)

	_buat_tombol_harian()
	star_label = _counter(Rect2(96, 36, 86, 40))
	trophy_label = _counter(Rect2(1250, 36, 82, 40))
	home_layer.resized.connect(_resize_counters)

# ---------- Hadiah harian dan Tantangan Harian ----------

# Nomor hari menurut jam perangkat (hari baru mulai tengah malam waktu setempat)
func _nomor_hari() -> int:
	var d := Time.get_datetime_dict_from_system(false)
	d["hour"] = 0
	d["minute"] = 0
	d["second"] = 0
	return int(Time.get_unix_time_from_datetime_dict(d)) / 86400

# Buka game di hari baru: dapat bintang hadiah. Makin sering berturut-turut, makin banyak (4 sampai 8).
func _cek_hadiah_harian() -> void:
	if hadiah_dicek:
		return
	hadiah_dicek = true
	var hari := _nomor_hari()
	if hari == hari_terakhir:
		return
	if hari - hari_terakhir == 1:
		beruntun += 1
	else:
		beruntun = 1
	hari_terakhir = hari
	var bonus := 3 + mini(beruntun, 5)
	total_stars += bonus
	_save_progress()
	await get_tree().create_timer(3.4).timeout
	if not home.visible:
		return
	_burst_stars(12)
	_tampil_toast("Hadiah harian +%d ⭐\nMain berturut-turut: %d hari" % [bonus, beruntun], 3.2, "🎁", true)

func _buat_tombol_harian() -> void:
	tombol_harian = Button.new()
	tombol_harian.focus_mode = Control.FOCUS_NONE
	tombol_harian.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tombol_harian.add_theme_color_override("font_color", Color.WHITE)
	tombol_harian.add_theme_color_override("font_hover_color", Color.WHITE)
	tombol_harian.add_theme_color_override("font_pressed_color", Color.WHITE)
	tombol_harian.add_theme_color_override("font_outline_color", Color("#7a3a0a"))
	tombol_harian.add_theme_constant_override("outline_size", 6)
	if ResourceLoader.exists("res://assets/font/LilitaOne-Regular.ttf"):
		tombol_harian.add_theme_font_override("font", load("res://assets/font/LilitaOne-Regular.ttf") as Font)
	tombol_harian.mouse_entered.connect(_play.bind("hover"))
	tombol_harian.pressed.connect(_play.bind("klik"))
	tombol_harian.pressed.connect(_mulai_harian)
	_place(tombol_harian, Rect2(501, 663, 277, 86))
	_segarkan_tombol_harian()

func _segarkan_tombol_harian() -> void:
	if tombol_harian == null:
		return
	var selesai := harian_selesai == _nomor_hari()
	var warna := Color("#8bc34a") if selesai else Color("#f5a31c")
	tombol_harian.text = "TANTANGAN SELESAI ✓" if selesai else "TANTANGAN HARIAN\n+%d ⭐" % BONUS_HARIAN
	for state in ["normal", "hover", "pressed"]:
		var sb := _style(warna.lightened(0.1) if state == "hover" else warna, 30, Color("#fff6dc"))
		sb.set_content_margin_all(6)
		tombol_harian.add_theme_stylebox_override(state, sb)
	tombol_harian.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

# Tantangan Harian: latihan di topik yang paling lemah menurut Laporan Belajar (minimal 3 soal sudah dijawab).
# Belum ada data: pos yang berganti setiap hari. Selesaikan untuk bonus bintang (sekali sehari).
func _tentukan_tantangan() -> void:
	var hari := _nomor_hari()
	if harian_hari == hari and harian_kelas > 0:
		return
	harian_hari = hari
	harian_kelas = hari % 3 + 1
	harian_pos = (hari / 3) % 3 + 1
	harian_topik = ""
	var terlemah := ""
	var terbaik_skor := 2.0
	var terbaik_jumlah := 0
	for kunci in laporan:
		var d: Dictionary = laporan[kunci]
		var jumlah := int(d["b"]) + int(d["s"])
		if jumlah < 3 or str(kunci).split("|").size() != 2:
			continue
		var skor := float(d["b"]) / float(jumlah)
		if skor < terbaik_skor or (is_equal_approx(skor, terbaik_skor) and jumlah > terbaik_jumlah):
			terlemah = str(kunci)
			terbaik_skor = skor
			terbaik_jumlah = jumlah
	if terlemah != "":
		var bagian := terlemah.split("|")
		var kelas := int(bagian[0])
		var kandidat: Array = []
		for pos in range(1, 4):
			for tugas in _soal_untuk(kelas, pos):
				if Soal.topik_dari(tugas, kelas) == bagian[1]:
					kandidat.append(pos)
					break
		if not kandidat.is_empty():
			harian_kelas = kelas
			harian_pos = int(kandidat[randi() % kandidat.size()])
			harian_topik = bagian[1]
	_save_progress()

func _mulai_harian() -> void:
	if harian_selesai == _nomor_hari():
		_tampil_toast("Tantangan hari ini sudah selesai\nSampai jumpa besok!", 2.6, "✅")
		return
	if not _lewat_awan(_mulai_harian):
		return
	_tentukan_tantangan()
	mode_harian = true
	if harian_topik != "":
		_tampil_toast("Tantangan hari ini\nLatihan %s" % harian_topik.to_lower(), 2.6, "🎯")
	else:
		var nama_pos: String = NAMA_POS_DAPUR[harian_pos - 1] if harian_kelas == 3 else NAMA_POS[harian_pos - 1]
		_tampil_toast("Tantangan hari ini\nKelas %d • %s" % [harian_kelas, nama_pos], 2.6, "🎯")
	_start_stage(harian_kelas, harian_pos)

# Notifikasi kecil berbentuk kapsul: ikon di kiri, judul dan keterangan di kanan (pisahkan dengan "\n").
# prestasi = true memutar satu bunyi "ding" yang singkat.
func _tampil_toast(teks: String, lama: float = 3.2, ikon: String = "✨", prestasi: bool = false) -> void:
	if prestasi:
		_play("ding")
	var bagian := teks.split("\n", false, 1)
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.14, 0.27, 0.94)
	sb.set_corner_radius_all(44)
	sb.set_border_width_all(2)
	sb.border_color = Color(1, 1, 1, 0.18)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 14
	sb.shadow_offset = Vector2(0, 6)
	sb.content_margin_left = 14
	sb.content_margin_right = 34
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", sb)
	var baris := HBoxContainer.new()
	baris.mouse_filter = Control.MOUSE_FILTER_IGNORE
	baris.add_theme_constant_override("separation", 16)
	panel.add_child(baris)
	var lingkar := PanelContainer.new()
	lingkar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lingkar.custom_minimum_size = Vector2(64, 64)
	var sb_i := StyleBoxFlat.new()
	sb_i.bg_color = Color("#ffb21e")
	sb_i.set_corner_radius_all(32)
	lingkar.add_theme_stylebox_override("panel", sb_i)
	var emoji := Label.new()
	emoji.text = ikon
	emoji.add_theme_font_size_override("font_size", 34)
	emoji.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	emoji.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	emoji.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lingkar.add_child(emoji)
	baris.add_child(lingkar)
	var kolom := VBoxContainer.new()
	kolom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kolom.alignment = BoxContainer.ALIGNMENT_CENTER
	kolom.add_theme_constant_override("separation", 2)
	baris.add_child(kolom)
	var font: Font = null
	if ResourceLoader.exists("res://assets/font/LilitaOne-Regular.ttf"):
		font = load("res://assets/font/LilitaOne-Regular.ttf") as Font
	var judul := Label.new()
	judul.text = bagian[0] if bagian.size() > 0 else ""
	judul.add_theme_font_size_override("font_size", 30)
	judul.add_theme_color_override("font_color", Color.WHITE)
	judul.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if font != null:
		judul.add_theme_font_override("font", font)
	kolom.add_child(judul)
	if bagian.size() > 1:
		var ket := Label.new()
		ket.text = bagian[1]
		ket.add_theme_font_size_override("font_size", 21)
		ket.add_theme_color_override("font_color", Color("#b8c7ee"))
		ket.mouse_filter = Control.MOUSE_FILTER_IGNORE
		kolom.add_child(ket)
	panel.modulate.a = 0.0
	fx_layer.add_child(panel)
	await get_tree().process_frame
	var x := (size.x - panel.size.x) / 2.0
	panel.position = Vector2(x, 60.0)
	var masuk := panel.create_tween().set_parallel(true)
	masuk.tween_property(panel, "modulate:a", 1.0, 0.25)
	masuk.tween_property(panel, "position:y", 104.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(0.45 + lama).timeout
	if not is_instance_valid(panel):
		return
	var keluar := panel.create_tween().set_parallel(true)
	keluar.tween_property(panel, "modulate:a", 0.0, 0.35)
	keluar.tween_property(panel, "position:y", 70.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	keluar.chain().tween_callback(panel.queue_free)

func _tupai_peta_diketuk() -> void:
	_play("lompat")
	_burst_stars(10)

func _place(node: Control, area: Rect2) -> void:
	home_layer.add_child(node)
	node.anchor_left = area.position.x / UKURAN_PETA.x
	node.anchor_top = area.position.y / UKURAN_PETA.y
	node.anchor_right = area.end.x / UKURAN_PETA.x
	node.anchor_bottom = area.end.y / UKURAN_PETA.y
	node.offset_left = 0
	node.offset_top = 0
	node.offset_right = 0
	node.offset_bottom = 0

func _hotspot(area: Rect2, callback: Callable, highlight: bool = true) -> void:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	if highlight:
		b.mouse_entered.connect(_play.bind("hover"))
		b.add_theme_stylebox_override("hover", _style(Color(1, 1, 1, 0.18), 24))
		b.add_theme_stylebox_override("pressed", _style(Color(1, 1, 1, 0.35), 24))
	b.pressed.connect(_play.bind("klik"))
	b.pressed.connect(callback)
	_place(b, area)

func _counter(area: Rect2) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_outline_color", Color("#4a2712"))
	_place(l, area)
	return l

func _resize_counters() -> void:
	var scale_factor := home_layer.size.y / UKURAN_PETA.y
	if tombol_harian != null:
		tombol_harian.add_theme_font_size_override("font_size", maxi(8, int(25.0 * scale_factor)))
		tombol_harian.add_theme_constant_override("outline_size", maxi(2, int(6.0 * scale_factor)))
	for l in [star_label, trophy_label]:
		l.add_theme_font_size_override("font_size", maxi(8, int(30.0 * scale_factor)))
		l.add_theme_constant_override("outline_size", maxi(2, int(7.0 * scale_factor)))

# ---------- Komponen tampilan ----------

func _style(color: Color, radius: int = 22, border_color: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	if border_color.a > 0:
		s.set_border_width_all(4)
		s.border_color = border_color
	s.set_content_margin_all(12)
	return s

func _label(text: String, font_size: int = 24, color: Color = Color("#59351e")) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(1, 0.97, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _panel(color: Color = Color("#fff6dc")) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _style(color, 24, Color("#9a6339")))
	return p

func _button(text: String, color: Color, callback: Callable = Callable()) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(210, 62)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 24)
	for item in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(item, Color.WHITE)
	var normal := _style(color, 18)
	normal.border_width_bottom = 6
	normal.border_color = color.darkened(0.35)
	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = color.lightened(0.12)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.add_theme_stylebox_override("disabled", _style(Color("#a9a9a9"), 18))
	if callback.is_valid():
		b.pressed.connect(_play.bind("klik"))
		b.pressed.connect(callback)
	return b

func _row(parent: Control, gap: int = 20) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", gap)
	parent.add_child(row)
	return row

func _card_box(parent: Control) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	parent.add_child(box)
	return box

func _remove_children(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()

func _clear() -> void:
	screen_id += 1
	_remove_children(content)
	_remove_children(top_bar)
	home.visible = false
	page.visible = true
	_hide_mascot()
	mascot_home = POSISI_TUPAI
	mascot.position = mascot_home
	mascot.size = Vector2(176, 170)
	if ResourceLoader.exists(FILE_TUPAI):
		mascot.texture = load(FILE_TUPAI)
	page_background.texture = GAMBAR_LATAR
	if adegan != null:
		remove_child(adegan)
		adegan.queue_free()
		adegan = null

func _use_kitchen_background() -> void:
	if ResourceLoader.exists(FILE_LATAR_DAPUR_BLUR):
		page_background.texture = load(FILE_LATAR_DAPUR_BLUR)

func _refresh_top(title_text: String) -> void:
	_remove_children(top_bar)
	var title := _label(title_text, 32, Color("#713e20"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(title)
	var stats := _label("⭐ %d     🏆 %d" % [total_stars, best.size()], 26, Color("#713e20"))
	stats.autowrap_mode = TextServer.AUTOWRAP_OFF
	top_bar.add_child(stats)

# ---------- Transisi awan ----------

# Awan hanya dipakai di dua tempat: saat game dibuka (_ready) dan saat memilih zona dari peta
# (_show_stages dengan dari_peta = true). Halaman lain berpindah langsung tanpa awan.
# Mengembalikan true bila perubahan layar boleh dijalankan sekarang (di balik awan). Jika false,
# awan dijalankan dulu dan fungsi dipanggil ulang setelah layar tertutup.
func _lewat_awan(ulang: Callable, cepat: bool = false) -> bool:
	if dalam_transisi:
		return true
	if awan_sibuk:
		return false
	_jalankan_awan(ulang, cepat)
	return false

func _jalankan_awan(ulang: Callable, cepat: bool) -> void:
	awan_sibuk = true
	_play("awan_tutup")
	await awan.tutup(0.5 if cepat else 0.75)
	dalam_transisi = true
	ulang.call()
	dalam_transisi = false
	await get_tree().process_frame
	await get_tree().process_frame
	_play("awan_buka")
	await awan.buka(0.6 if cepat else 0.85)
	awan_sibuk = false

# ---------- 0. Layar Start ----------

func _show_start() -> void:
	_clear()
	page.visible = false
	_play_music("peta")
	adegan = LayarMulai.new()
	add_child(adegan)
	move_child(adegan, mascot.get_index())
	adegan.bunyi.connect(_play)
	adegan.mulai.connect(_start_ke_peta, CONNECT_DEFERRED)
	adegan.pengaturan.connect(_show_settings, CONNECT_DEFERRED)

# MULAI: awan menutup, lalu peta kota (pilih zona kelas) tampil
func _start_ke_peta() -> void:
	if not _lewat_awan(_start_ke_peta):
		return
	_masuk_permainan()

# ---------- 1. Peta Kota ----------

func _show_home() -> void:
	mode_harian = false
	_clear()
	page.visible = false
	home.visible = true
	_play_music("peta")
	_cek_hadiah_harian()
	_segarkan_tombol_harian()
	_hitung_naik(star_label, total_stars)
	_hitung_naik(trophy_label, best.size())
	efek.mulai_ulang()
	_animasi_peta()

# Peta memperbesar lalu perlahan mundur ke ukuran normal saat awan menyibak
func _animasi_peta() -> void:
	await get_tree().process_frame
	home_layer.pivot_offset = home_layer.size / 2.0
	home_layer.scale = Vector2(1.08, 1.08)
	var t := home_layer.create_tween()
	t.tween_interval(0.15)
	t.tween_property(home_layer, "scale", Vector2.ONE, 1.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

# Angka bintang dan piala menghitung naik dari 0
func _hitung_naik(label: Label, nilai: int) -> void:
	label.text = str(nilai)
	if nilai <= 0:
		return
	label.text = "0"
	var t := label.create_tween()
	t.tween_interval(0.7)
	t.tween_method(func(v: float): label.text = str(int(round(v))), 0.0, float(nilai), 0.9)

# Layar Toko dan Pengaturan digambar oleh scripts/layar_menu.gd (gaya sama dengan Pilih Pos)
func _buka_layar_menu(kembali_ke: Callable = Callable()) -> void:
	_clear()
	page.visible = false
	adegan = LayarMenu.new()
	add_child(adegan)
	move_child(adegan, mascot.get_index())
	adegan.bunyi.connect(_play)
	adegan.kembali.connect(kembali_ke if kembali_ke.is_valid() else _show_home, CONNECT_DEFERRED)

func _show_shop() -> void:
	_buka_layar_menu()
	adegan.beli.connect(_beli_barang)
	adegan.berubah.connect(_barang_berubah)
	adegan.setup_toko(total_stars, best.size())

# Beli barang: bintang dikurangi, barang tersimpan dan langsung dipakai
func _beli_barang(id: String, harga: int) -> void:
	if total_stars < harga or TokoData.punya(id):
		return
	total_stars -= harga
	TokoData.beli(id)
	_save_progress()
	_barang_berubah()
	adegan.setelah_beli(id, total_stars)

# Pakai / lepas barang: simpan, dan ganti lagu bila yang berubah adalah Musik Baru
func _barang_berubah() -> void:
	_save_progress()
	_play_music(track_diminta)

func _show_settings() -> void:
	_buka_layar_menu()
	adegan.ganti_musik.connect(_toggle_music)
	adegan.ganti_suara.connect(_toggle_sound)
	adegan.ganti_layar.connect(_toggle_fullscreen)
	adegan.hapus.connect(_reset_progress, CONNECT_DEFERRED)
	adegan.buka_laporan.connect(_show_laporan, CONNECT_DEFERRED)
	adegan.ganti_pemain.connect(_show_profil.bind(false), CONNECT_DEFERRED)
	adegan.buka_koleksi.connect(_show_koleksi, CONNECT_DEFERRED)
	var layar_penuh := _status_layar_penuh()
	adegan.setup_pengaturan(total_stars, best.size(), music_on, sound_on, layar_penuh)

# Laporan Belajar: topik diurutkan dari yang paling lemah
func _show_laporan() -> void:
	_buka_layar_menu(_show_settings)
	var daftar: Array = []
	var total := 0
	var benar_semua := 0
	for nama in laporan:
		var d: Dictionary = laporan[nama]
		var bagian := str(nama).split("|")
		var tampil := "Kelas %s • %s" % [bagian[0], bagian[1]] if bagian.size() == 2 else str(nama)
		daftar.append({"nama": tampil, "b": int(d["b"]), "s": int(d["s"])})
		total += int(d["b"]) + int(d["s"])
		benar_semua += int(d["b"])
	daftar.sort_custom(func(x, y):
		var px := float(x["b"]) / float(maxi(int(x["b"]) + int(x["s"]), 1))
		var py := float(y["b"]) / float(maxi(int(y["b"]) + int(y["s"]), 1))
		return px < py)
	var persen := int(round(100.0 * float(benar_semua) / float(maxi(total, 1))))
	adegan.setup_laporan(total_stars, best.size(), {"topik": daftar, "total": total, "persen": persen, "pos": best.size(), "beruntun": beruntun, "nama": _nama_aktif()})

func _show_koleksi() -> void:
	_buka_layar_menu(_show_settings)
	adegan.setup_koleksi(total_stars, best.size(), best)

func _toggle_music() -> void:
	music_on = not music_on
	if not music_on:
		music_player.stop()
	elif music_player.stream != null:
		music_player.play()
	_save_progress()

func _toggle_sound() -> void:
	sound_on = not sound_on
	_save_progress()

# Browser HP hanya mengizinkan layar penuh setelah disentuh pengguna
func _input(event: InputEvent) -> void:
	if (event is InputEventScreenTouch or event is InputEventMouseButton) and event.pressed:
		_masuk_layar_penuh()

func _masuk_layar_penuh() -> void:
	if OS.has_feature("web"):
		# PENTING: di web, DisplayServer.window_set_mode(FULLSCREEN) hanya membuat KANVAS yang penuh. Dalam keadaan itu
		# semua elemen HTML lain ikut hilang, termasuk kotak isian nama pemain, sehingga keyboard HP tidak bisa muncul.
		# Karena itu di web yang dipenuhkan adalah seluruh halaman (documentElement), bukan kanvas.
		_web_layar_penuh(true)
	elif OS.has_feature("mobile"):
		if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

func _status_layar_penuh() -> bool:
	if OS.has_feature("web"):
		return bool(JavaScriptBridge.eval("!!(document.fullscreenElement||document.webkitFullscreenElement)", true))
	return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN

# Browser: masuk/keluar layar penuh untuk seluruh halaman. Saat masuk, HP yang masih tegak dikunci ke posisi miring
# (hanya bisa saat layar penuh; iPhone tidak mengizinkan kunci ini dan memang tidak punya layar penuh).
func _web_layar_penuh(masuk: bool) -> void:
	if not OS.has_feature("web"):
		return
	if masuk:
		JavaScriptBridge.eval("(function(){var e=document.documentElement;var kunci=function(){if(window.innerHeight>window.innerWidth&&screen.orientation&&screen.orientation.lock){screen.orientation.lock('landscape').catch(function(){});}};if(document.fullscreenElement||document.webkitFullscreenElement){kunci();return;}var minta=e.requestFullscreen||e.webkitRequestFullscreen;if(minta){try{var p=minta.call(e);if(p&&p.then){p.then(kunci).catch(function(){});}else{kunci();}}catch(x){}}})();", true)
	else:
		JavaScriptBridge.eval("(function(){var k=document.exitFullscreen||document.webkitExitFullscreen;if((document.fullscreenElement||document.webkitFullscreenElement)&&k){try{var p=k.call(document);if(p&&p.catch){p.catch(function(){});}}catch(x){}}})();", true)

# Ajakan memutar HP bila layar masih tegak
var ajakan_putar: CanvasLayer

func _buat_ajakan_putar() -> void:
	if not (OS.has_feature("web") or OS.has_feature("mobile")):
		return
	ajakan_putar = CanvasLayer.new()
	ajakan_putar.layer = 100
	add_child(ajakan_putar)
	var latar := ColorRect.new()
	latar.color = Color("#12204a")
	latar.set_anchors_preset(Control.PRESET_FULL_RECT)
	ajakan_putar.add_child(latar)
	var tengah := CenterContainer.new()
	tengah.set_anchors_preset(Control.PRESET_FULL_RECT)
	latar.add_child(tengah)
	var kolom := VBoxContainer.new()
	kolom.add_theme_constant_override("separation", 14)
	tengah.add_child(kolom)
	var ikon := Label.new()
	ikon.text = "📱"
	ikon.add_theme_font_size_override("font_size", 96)
	ikon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kolom.add_child(ikon)
	var judul := Label.new()
	judul.text = "Putar HP-mu ke samping"
	judul.add_theme_font_size_override("font_size", 40)
	judul.add_theme_color_override("font_color", Color.WHITE)
	judul.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if ResourceLoader.exists("res://assets/font/LilitaOne-Regular.ttf"):
		judul.add_theme_font_override("font", load("res://assets/font/LilitaOne-Regular.ttf") as Font)
	kolom.add_child(judul)
	var ket := Label.new()
	ket.text = "Game ini dimainkan dengan layar mendatar"
	ket.add_theme_font_size_override("font_size", 24)
	ket.add_theme_color_override("font_color", Color("#b8c7ee"))
	ket.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kolom.add_child(ket)
	get_tree().root.size_changed.connect(_segarkan_ajakan_putar)
	_segarkan_ajakan_putar()

func _segarkan_ajakan_putar() -> void:
	if ajakan_putar == null:
		return
	var ukuran := DisplayServer.window_get_size()
	ajakan_putar.visible = ukuran.y > ukuran.x

func _toggle_fullscreen() -> void:
	if OS.has_feature("web"):
		_web_layar_penuh(not _status_layar_penuh())
		return
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

func _reset_progress() -> void:
	total_stars = 0
	best.clear()
	laporan.clear()
	beruntun = 0
	hari_terakhir = -1
	harian_selesai = -1
	harian_hari = -1
	harian_kelas = 0
	harian_pos = 0
	harian_topik = ""
	TokoData.hapus_semua()
	_play_music(track_diminta)
	_save_progress()
	_show_home()

# ---------- 2. Pilih Pos ----------

func _show_stages(grade: int, dari_peta: bool = false) -> void:
	if dari_peta and not _lewat_awan(_show_stages.bind(grade, false)):
		return
	current_class = grade
	mode_harian = false
	_clear()
	_play_music("peta")
	if grade <= 3:
		_show_stages_bergambar(grade)
		return
	_refresh_top("ZONA KELAS %d" % grade)
	var descriptions: Array[String] = [
		"Lembah Angka: ketuk batu pijakan untuk menyeberangi sungai.",
		"Kota Kereta: pilih gerbong dan isi peti bintang.",
		"Dapur & Pabrik Pecahan: bagi rata, pecahan, dan langkah cerita.",
	]
	content.add_child(_label("PILIH POS TANTANGAN", 40))
	content.add_child(_label(descriptions[grade - 1], 22))
	if grade == 3:
		_use_kitchen_background()
		_refresh_top("DAPUR & PABRIK PECAHAN")
	var row := _row(content, 28)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for stage in range(1, 4):
		var color := WARNA_POS[stage - 1]
		var card := _panel()
		card.custom_minimum_size = Vector2(320, 320)
		card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(card)
		var box := _card_box(card)
		box.add_child(_label("🏁 POS %d" % stage, 34, color.darkened(0.2)))
		var stage_name := NAMA_POS[stage - 1]
		if grade == 3:
			stage_name = NAMA_POS_DAPUR[stage - 1]
		box.add_child(_label(stage_name, 24))
		var key := "%d-%d" % [grade, stage]
		var info := "5 soal"
		if best.has(key):
			info = "🏆 Selesai • terbaik %d/5" % int(best[key])
		box.add_child(_label(info, 20))
		box.add_child(_button("MULAI POS", color, _start_stage.bind(grade, stage)))
	_row(content).add_child(_button("KEMBALI KE PETA", Color("#268dbb"), _show_home))

# Kelas 1: pilih_pos.gd (digambar kode). Kelas 2: pilih_pos_desain.gd. Kelas 3: pilih_pos_dapur.gd (gambar desain per lapisan)
func _show_stages_bergambar(grade: int) -> void:
	page.visible = false
	match grade:
		1:
			adegan = PilihPos.new()
		2:
			adegan = PilihPosDesain.new()
		_:
			adegan = PilihPosDapur.new()
	add_child(adegan)
	move_child(adegan, mascot.get_index())
	adegan.setup(total_stars, best.size(), best)
	adegan.bunyi.connect(_play)
	adegan.mulai.connect(func(pos: int): _start_stage(grade, pos), CONNECT_DEFERRED)
	adegan.kembali.connect(_show_home, CONNECT_DEFERRED)

# ---------- 3. Soal ----------

func _start_stage(grade: int, stage: int) -> void:
	current_class = grade
	current_stage = stage
	question_index = 0
	first_try_count = 0
	wrong_count = 0
	Batu.posisi = 0 # tupai Kelas 1 mulai dari tepi sungai
	# soal diacak setiap pos dimulai (main lagi = soal baru)
	soal_pos = _soal_untuk(current_class, current_stage)
	_show_question()

# Soal baru (acak) untuk satu pos
func _soal_untuk(kelas: int, pos: int) -> Array:
	if kelas == 3:
		match pos:
			1:
				return SoalDapur.acak_bagi()
			2:
				return SoalDapur.acak_pecahan()
			_:
				return SoalDapur.acak_cerita()
	return Soal.acak(kelas, pos, Soal.DATA[kelas][pos])

func _stage_tasks() -> Array:
	if not soal_pos.is_empty():
		return soal_pos
	if current_class == 3:
		return SoalDapur.DATA[current_stage]
	return Soal.DATA[current_class][current_stage]

func _stage_name(stage: int) -> String:
	if current_class == 3:
		return NAMA_POS_DAPUR[stage - 1]
	return NAMA_POS[stage - 1]

# Satu alur untuk ketiga zona: Batu (Kelas 1), Kereta (Kelas 2), Dapur (Kelas 3)
func _show_question() -> void:
	_clear()
	_play_music("soal")
	missed_this_question = false
	page.visible = false
	var tasks := _stage_tasks()
	var word := "TUGAS" if current_class == 3 else "SOAL"
	var title := "KELAS %d • %s • %s %d DARI %d" % [current_class, _stage_name(current_stage).to_upper(), word, question_index + 1, tasks.size()]
	match current_class:
		1:
			Batu.soal_ke = question_index
			Batu.soal_total = tasks.size()
			adegan = Batu.new()
		2:
			# Kelas 2: kereta (pilih, kelompok) atau pasar (bayar, urut)
			var jenis := str(tasks[question_index].get("jenis", "pilih"))
			if jenis == "bayar" or jenis == "urut":
				adegan = Pasar.new()
			else:
				adegan = Kereta.new()
		_:
			adegan = Dapur.new()
	add_child(adegan)
	move_child(adegan, mascot.get_index())
	adegan.setup(tasks[question_index], title)
	adegan.set_score(total_stars, best.size())
	adegan.bunyi.connect(_play)
	adegan.benar.connect(_on_adegan_right)
	adegan.salah.connect(_on_adegan_wrong)
	adegan.kembali.connect(_show_stages.bind(current_class), CONNECT_DEFERRED)
	if current_class == 3:
		# tupai berada di tempat yang sama seperti pada gambar dapur
		if ResourceLoader.exists("res://assets/ui/k3s/tupai.png"):
			mascot.texture = load("res://assets/ui/k3s/tupai.png")
		mascot_home = Dapur.AREA_TUPAI.position
		mascot.position = mascot_home
		mascot.size = Dapur.AREA_TUPAI.size
		mascot.visible = true

func _on_adegan_wrong() -> void:
	wrong_count += 1
	missed_this_question = true
	_play("salah")

func _catat_hasil(benar_pertama: bool) -> void:
	var tugas := _stage_tasks()
	if question_index >= tugas.size():
		return
	var topik := Soal.topik_dari(tugas[question_index], current_class)
	var kunci := "%d|%s" % [current_class, topik]
	var d: Dictionary = laporan.get(kunci, {"b": 0, "s": 0})
	if benar_pertama:
		d["b"] = int(d["b"]) + 1
	else:
		d["s"] = int(d["s"]) + 1
	laporan[kunci] = d

func _on_adegan_right() -> void:
	total_stars += 1
	_catat_hasil(not missed_this_question)
	if not missed_this_question:
		first_try_count += 1
	_save_progress()
	adegan.set_score(total_stars, best.size())
	_play("benar")
	_burst_stars(14)
	if current_class == 3:
		_jump_mascot(1, 0.25)
	var this_screen := screen_id
	var wait := 3.2 if current_class == 3 else 2.4 # waktu membaca penjelasan
	await get_tree().create_timer(wait).timeout
	if this_screen != screen_id:
		return
	_next_question()

func _next_question() -> void:
	question_index += 1
	if question_index >= _stage_tasks().size():
		_show_result()
	else:
		_show_question()

# ---------- 4. Ringkasan ----------

# Layar hasil memakai gambar desain (scripts/hasil_pos.gd). Suara hadiah, denting bintang, dan lonceng piala
# dimainkan oleh layar itu lewat sinyal bunyi.
func _show_result() -> void:
	_clear()
	var total := _stage_tasks().size()
	var key := "%d-%d" % [current_class, current_stage]
	var pos_baru := not best.has(key) # piala baru hanya untuk pos yang baru pertama kali selesai
	best[key] = maxi(first_try_count, int(best.get(key, 0)))
	var bonus_harian := 0
	if mode_harian:
		mode_harian = false
		if harian_selesai != _nomor_hari():
			harian_selesai = _nomor_hari()
			bonus_harian = BONUS_HARIAN
			total_stars += bonus_harian
	_save_progress()
	page.visible = false
	adegan = HasilPos.new()
	add_child(adegan)
	move_child(adegan, mascot.get_index())
	adegan.bunyi.connect(_play)
	adegan.ulangi.connect(_start_stage.bind(current_class, current_stage), CONNECT_DEFERRED)
	adegan.ke_pilih_pos.connect(_show_stages.bind(current_class), CONNECT_DEFERRED)
	adegan.ke_peta.connect(_show_home, CONNECT_DEFERRED)
	adegan.setup(total, first_try_count, wrong_count, total_stars, best.size(), pos_baru)
	_play_music("peta")
	_duck_music(3.6)
	if bonus_harian > 0:
		await get_tree().create_timer(1.2).timeout
		_tampil_toast("Tantangan Harian selesai!\nBonus +%d ⭐" % bonus_harian, 3.2, "🏆", true)

# ---------- Efek dan suara ----------

func _shake(node: Control) -> void:
	var tween := node.create_tween()
	for x in [-16.0, 14.0, -10.0, 8.0, -4.0, 0.0]:
		tween.tween_property(node, "position:x", x, 0.05)

func _burst_stars(amount: int) -> void:
	var center := size / 2.0
	for i in amount:
		var star := Label.new()
		star.text = "⭐"
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		star.add_theme_font_size_override("font_size", randi_range(24, 48))
		star.position = center
		fx_layer.add_child(star)
		var target := center + Vector2.from_angle(randf() * TAU) * randf_range(180, 520)
		var tween := star.create_tween().set_parallel(true)
		tween.tween_property(star, "position", target, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(star, "modulate:a", 0.0, 0.9).set_ease(Tween.EASE_IN)
		tween.chain().tween_callback(star.queue_free)

func _load_audio(file_name: String) -> AudioStream:
	var path := FOLDER_SUARA + file_name + ".wav"
	if ResourceLoader.exists(path):
		return load(path) as AudioStream
	push_warning("Audio belum diimpor: " + path)
	return null

func _build_audio() -> void:
	for sfx_name in NAMA_SFX:
		sfx[sfx_name] = _load_audio(sfx_name)
	# Beberapa pemutar agar efek suara tidak saling memotong
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		sfx_players.append(p)
	music_player = AudioStreamPlayer.new()
	add_child(music_player)
	music_player.finished.connect(music_player.play) # ulangi terus

func _play_music(track_dasar: String) -> void:
	track_diminta = track_dasar
	var track := "latar"   # musik_latar.wav dipakai di peta maupun saat mengerjakan soal
	if TokoData.pakai_ya("musik") and ResourceLoader.exists(FOLDER_SUARA + "bgm_" + track_dasar + "2.wav"):
		track = track_dasar + "2"   # Musik Baru dari Toko
	if volume_tween:
		volume_tween.kill()
	music_player.volume_db = VOLUME_MUSIK[track]
	if track == current_track:
		return # lagu yang sama tidak diulang dari awal
	current_track = track
	music_player.stop()
	music_player.stream = _load_audio("musik_latar" if track == "latar" else "bgm_" + track)
	if music_on and music_player.stream != null:
		music_player.play()

# Mengecilkan musik sebentar agar fanfare terdengar jelas
func _duck_music(duration: float) -> void:
	var normal_volume: float = VOLUME_MUSIK[current_track]
	music_player.volume_db = -30.0
	volume_tween = create_tween()
	volume_tween.tween_interval(duration)
	volume_tween.tween_property(music_player, "volume_db", normal_volume, 0.8)

func _play(sound_name: String) -> void:
	if not sound_on or sfx.get(sound_name) == null:
		return
	var p := sfx_players[next_player]
	next_player = (next_player + 1) % sfx_players.size()
	p.stream = sfx[sound_name]
	p.play()

# ---------- Tupai ----------

func _build_mascot() -> void:
	mascot = TextureRect.new()
	if ResourceLoader.exists(FILE_TUPAI):
		mascot.texture = load(FILE_TUPAI)
	mascot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mascot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mascot.position = POSISI_TUPAI
	mascot.size = Vector2(176, 170)
	mascot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mascot.gui_input.connect(_on_mascot_input)
	mascot.visible = false
	add_child(mascot)

func _on_mascot_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_jump_mascot(1, 0.0)

func _jump_mascot(times: int, delay: float) -> void:
	if jump_tween:
		jump_tween.kill()
	mascot.position = mascot_home
	jump_tween = mascot.create_tween()
	jump_tween.tween_interval(maxf(delay, 0.01))
	for i in times:
		jump_tween.tween_callback(_play.bind("lompat"))
		jump_tween.tween_property(mascot, "position:y", mascot_home.y - 80, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		jump_tween.tween_property(mascot, "position:y", mascot_home.y, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		jump_tween.tween_interval(0.12)

func _hide_mascot() -> void:
	if jump_tween:
		jump_tween.kill()
	mascot.visible = false
	mascot.position = mascot_home

# ---------- Simpan progres ----------

func _path_simpan() -> String:
	return "user://progres_%d.cfg" % profil_aktif

func _save_progress() -> void:
	if profil_aktif <= 0:
		return   # belum ada pemain yang dipilih
	var file := ConfigFile.new()
	file.set_value("pemain", "bintang", total_stars)
	file.set_value("pemain", "pos_terbaik", best)
	file.set_value("pemain", "suara", sound_on)
	file.set_value("pemain", "musik", music_on)
	file.set_value("laporan", "data", laporan)
	file.set_value("harian", "hari_terakhir", hari_terakhir)
	file.set_value("harian", "beruntun", beruntun)
	file.set_value("harian", "selesai", harian_selesai)
	file.set_value("harian", "hari", harian_hari)
	file.set_value("harian", "kelas", harian_kelas)
	file.set_value("harian", "pos", harian_pos)
	file.set_value("harian", "topik", harian_topik)
	file.set_value("toko", "dimiliki", TokoData.dimiliki)
	file.set_value("toko", "dipakai", TokoData.dipakai)
	file.save(_path_simpan())

func _load_progress() -> void:
	var file := ConfigFile.new()
	if file.load(_path_simpan()) != OK:
		return
	total_stars = file.get_value("pemain", "bintang", 0)
	best = file.get_value("pemain", "pos_terbaik", {})
	sound_on = file.get_value("pemain", "suara", sound_on)
	music_on = file.get_value("pemain", "musik", music_on)
	laporan = file.get_value("laporan", "data", {})
	hari_terakhir = file.get_value("harian", "hari_terakhir", -1)
	beruntun = file.get_value("harian", "beruntun", 0)
	harian_selesai = file.get_value("harian", "selesai", -1)
	harian_hari = file.get_value("harian", "hari", -1)
	harian_kelas = file.get_value("harian", "kelas", 0)
	harian_pos = file.get_value("harian", "pos", 0)
	harian_topik = file.get_value("harian", "topik", "")
	TokoData.atur(file.get_value("toko", "dimiliki", []), file.get_value("toko", "dipakai", []))

# ---------- Profil pemain ----------
# Tiap pemain punya file simpan sendiri (user://progres_<id>.cfg), jadi bintang, toko, dan laporan tidak bercampur.

func _simpan_profil() -> void:
	var f := ConfigFile.new()
	f.set_value("profil", "daftar", profil)
	f.set_value("profil", "aktif", profil_aktif)
	f.save(FILE_PROFIL)

func _muat_daftar_profil() -> void:
	var f := ConfigFile.new()
	if f.load(FILE_PROFIL) == OK:
		profil = f.get_value("profil", "daftar", [])
		profil_aktif = int(f.get_value("profil", "aktif", 0))
	elif FileAccess.file_exists(FILE_LAMA):
		# progres lama (sebelum ada profil) menjadi pemain pertama
		DirAccess.copy_absolute(FILE_LAMA, "user://progres_1.cfg")
		profil = [{"id": 1, "nama": "Pemain 1"}]
		profil_aktif = 1
		_simpan_profil()
	var ada := false
	for p in profil:
		if int(p["id"]) == profil_aktif:
			ada = true
	if not ada:
		profil_aktif = 0
	if profil_aktif > 0:
		_load_progress()

func _nama_aktif() -> String:
	for p in profil:
		if int(p["id"]) == profil_aktif:
			return str(p["nama"])
	return "-"

func _kosongkan_data_pemain() -> void:
	total_stars = 0
	best = {}
	laporan = {}
	hari_terakhir = -1
	beruntun = 0
	harian_selesai = -1
	harian_hari = -1
	harian_kelas = 0
	harian_pos = 0
	harian_topik = ""
	hadiah_dicek = false
	mode_harian = false
	TokoData.hapus_semua()

func _muat_profil(id: int) -> void:
	_save_progress()   # simpan pemain sebelumnya (tidak menyimpan bila belum ada pemain aktif)
	profil_aktif = id
	_kosongkan_data_pemain()
	_load_progress()
	_simpan_profil()
	_play_music(track_diminta)

# Ringkasan tiap pemain untuk layar Pemain
func _ringkasan_profil() -> Array:
	var hasil: Array = []
	for p in profil:
		var id := int(p["id"])
		var bintang := 0
		var piala := 0
		if id == profil_aktif:
			bintang = total_stars
			piala = best.size()
		else:
			var f := ConfigFile.new()
			if f.load("user://progres_%d.cfg" % id) == OK:
				bintang = int(f.get_value("pemain", "bintang", 0))
				var terbaik: Dictionary = f.get_value("pemain", "pos_terbaik", {})
				piala = terbaik.size()
		hasil.append({"id": id, "nama": str(p["nama"]), "bintang": bintang, "piala": piala})
	return hasil

# Setelah MULAI: satu pemain langsung masuk, lebih dari satu memilih dulu
func _masuk_permainan() -> void:
	if profil.size() == 1:
		var id := int(profil[0]["id"])
		if profil_aktif != id:
			_muat_profil(id)
		_show_home()
		_sapa_pemain()
	else:
		_show_profil(true)

func _sapa_pemain() -> void:
	await get_tree().create_timer(1.0).timeout
	if home.visible:
		_tampil_toast("Halo, %s!\nSelamat bermain" % _nama_aktif(), 1.8, "👋")

func _show_profil(dari_awal: bool = false) -> void:
	var kembali_ke: Callable = _show_start if (dari_awal or profil_aktif == 0) else _show_settings
	_buka_layar_menu(kembali_ke)
	adegan.pilih_profil.connect(_pilih_profil, CONNECT_DEFERRED)
	adegan.tambah_profil.connect(_tambah_profil, CONNECT_DEFERRED)
	adegan.hapus_profil.connect(_hapus_profil.bind(dari_awal), CONNECT_DEFERRED)
	adegan.setup_profil(total_stars, best.size(), _ringkasan_profil(), profil_aktif)

func _pilih_profil(id: int) -> void:
	if not _lewat_awan(_pilih_profil.bind(id)):
		return
	_muat_profil(id)
	_show_home()
	_sapa_pemain()

func _tambah_profil(nama: String) -> void:
	if profil.size() >= MAKS_PROFIL:
		return
	var id := 1
	for p in profil:
		id = maxi(id, int(p["id"]) + 1)
	profil.append({"id": id, "nama": nama})
	_pilih_profil(id)

func _hapus_profil(id: int, dari_awal: bool) -> void:
	for i in profil.size():
		if int(profil[i]["id"]) == id:
			profil.remove_at(i)
			break
	DirAccess.remove_absolute("user://progres_%d.cfg" % id)
	if profil_aktif == id:
		profil_aktif = 0
		_kosongkan_data_pemain()
	_simpan_profil()
	_show_profil(dari_awal)
