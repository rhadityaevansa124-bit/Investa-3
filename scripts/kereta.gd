extends "res://scripts/zona_kelas2.gd"
# Zona Kelas 2: Kereta Perkalian (Kota Kereta).
# Soal "pilih"    : lokomotif menarik gerbong penumpang; ketuk gerbong yang berisi jawaban.
# Soal "kelompok" : gerbong muatan kosong (zona taruh). Seret peti bintang dari tumpukan ke tiap gerbong,
#                   lalu hitung semua bintang (penjumlahan berulang = perkalian).
# Jawaban benar membuat cerobong mengepulkan uap dan kereta berangkat ke kiri.
# Jumlah gerbong mengikuti soal (1 sampai 10); lebar gerbong menyesuaikan otomatis.

const Y_REL := 480.0                   # permukaan rel pada latar
const X_LOKO := 212.0
const LEBAR_LOKO := 252.0              # lebar sprite lokomotif (tinggi mengikuti rasio gambar)
const X_RANGKAIAN := 462.0             # awal gerbong pertama (kopling lokomotif menyentuh gerbong)
const X_UJUNG := 1356.0                # batas kanan rangkaian
const GAP_GERBONG := -4.0              # sprite gerbong sudah memuat kopling, jadi kopling saling bersentuhan
const TINGGI_GERBONG := 172.0
const LEBAR_GERBONG_MAKS := 160.0
const PUSAT_TUMPUKAN_X := 590.0
const DASAR_TUMPUKAN_Y := 676.0

var grup: Control          # lokomotif, gerbong, dan peti yang sudah dimuat (bergerak bersama)
var lapis_peti: Control    # peti yang belum dimuat / sedang diseret
var loco: Gambar.Lokomotif
var gerbong: Array = []
var muatan: Array = []     # per gerbong: peti atau null
var peti_list: Array = []
var rumah: Dictionary = {} # peti -> pusat asal di tumpukan
var jml_peti := 0
var isi_peti := 0
var lebar_g := 190.0
var phase := 1             # 1 = memuat peti, 2 = memilih jumlah semuanya
var jawab_buttons: Array = []

func _is_group() -> bool:
	return str(task.get("jenis", "pilih")) == "kelompok"

# ---------- Penyusunan ----------

func _build_scene() -> void:
	_bangun_papan(str(task.get("visual", "")))
	grup = Control.new()
	grup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(board, grup, Rect2(0, 0, LEBAR, TINGGI))
	_bangun_kereta()
	_bangun_tupai()
	lapis_peti = Control.new()
	lapis_peti.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(board, lapis_peti, Rect2(0, 0, LEBAR, TINGGI))
	if _is_group():
		_bangun_peti()
	else:
		_tumpukan_hiasan()

func _bangun_kereta() -> void:
	loco = Gambar.Lokomotif.new()
	loco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tl: Texture2D = loco.tekstur("loko")
	if tl != null:
		var tinggi_l := LEBAR_LOKO * float(tl.get_height()) / float(tl.get_width())
		_put(grup, loco, Rect2(X_LOKO, Y_REL - tinggi_l + 4.0, LEBAR_LOKO, tinggi_l))
	else:
		_put(grup, loco, Rect2(X_LOKO, Y_REL - 232.0, 250.0, 232.0))
	var datar := _is_group()
	var n := 3
	var opsi: Array = []
	if datar:
		n = int(task["peti"])
	else:
		opsi = task["opts"].duplicate()
		opsi.shuffle()
		n = opsi.size()
	n = clampi(n, 1, 10)
	lebar_g = minf(LEBAR_GERBONG_MAKS, (X_UJUNG - X_RANGKAIAN - GAP_GERBONG * float(n - 1)) / float(n))
	for i in n:
		var g := Gambar.Gerbong.new()
		g.huruf = _font()
		g.jenis = "datar" if datar else "tertutup"
		g.nomor = (i + 1) if datar else 0
		g.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var x := X_RANGKAIAN + float(i) * (lebar_g + GAP_GERBONG)
		_put(grup, g, Rect2(x, Y_REL - TINGGI_GERBONG + 4.0, lebar_g, TINGGI_GERBONG))
		if not datar:
			g.tulisan = str(opsi[i])
			g.mouse_filter = Control.MOUSE_FILTER_STOP
			g.bisa_ketuk = true
			g.diketuk.connect(_on_gerbong)
		gerbong.append(g)
		muatan.append(null)

func _cerobong() -> Vector2:
	return grup.position + loco.position + loco.cerobong_lokal()

# ---------- Soal pilih: ketuk gerbong ----------

func _on_gerbong(g) -> void:
	if locked or busy:
		return
	if str(g.tulisan) != str(task["a"]):
		g.modulate = Color(1, 1, 1, 0.55)
		g.bisa_ketuk = false
		_shake(g)
		_wrong("Gerbong itu belum tepat. Coba gerbong lain.\n" + str(task["hint"]))
		return
	g.badan = Color("#7ed957")
	_right("Jawabannya %s. Kereta siap berangkat!" % str(g.tulisan))
	_berangkat()

# Tiga peti hiasan seperti pada desain (tidak bisa disentuh)
func _tumpukan_hiasan() -> void:
	var ukuran := Vector2(150.0, 108.0)
	var posisi: Array[Vector2] = [
		Vector2(PUSAT_TUMPUKAN_X - 79.0, DASAR_TUMPUKAN_Y - ukuran.y / 2.0),
		Vector2(PUSAT_TUMPUKAN_X + 79.0, DASAR_TUMPUKAN_Y - ukuran.y / 2.0),
		Vector2(PUSAT_TUMPUKAN_X, DASAR_TUMPUKAN_Y - ukuran.y / 2.0 - ukuran.y * 0.78),
	]
	for c in posisi:
		var p := Gambar.Peti.new()
		p.huruf = _font()
		p.isi = 2
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_put(lapis_peti, p, Rect2(Vector2.ZERO, ukuran))
		p.taruh_pusat(c)

# ---------- Soal kelompok: peti bintang ----------

func _ukuran_peti(n: int) -> Vector2:
	if n <= 4:
		return Vector2(150.0, 108.0)
	if n <= 6:
		return Vector2(130.0, 94.0)
	return Vector2(104.0, 76.0)

func _baris_tumpukan(n: int) -> Array:
	match n:
		1:
			return [1]
		2:
			return [2]
		3:
			return [2, 1]
		4:
			return [2, 2]
		5:
			return [3, 2]
		6:
			return [3, 3]
	var bawah := int(ceil(float(n) / 2.0))
	return [bawah, n - bawah]

func _bangun_peti() -> void:
	jml_peti = clampi(int(task["peti"]), 1, 10)
	isi_peti = int(task["isi"])
	var ukuran := _ukuran_peti(jml_peti)
	var baris := _baris_tumpukan(jml_peti)
	for r in baris.size():
		var jumlah_baris: int = baris[r]
		var y := DASAR_TUMPUKAN_Y - ukuran.y * 0.5 - float(r) * ukuran.y * 0.78
		var lebar_baris := float(jumlah_baris) * (ukuran.x + 8.0) - 8.0
		var x0 := PUSAT_TUMPUKAN_X - lebar_baris / 2.0 + ukuran.x / 2.0
		for k in jumlah_baris:
			var p := Gambar.Peti.new()
			p.huruf = _font()
			p.isi = isi_peti
			p.bisa_seret = true
			_put(lapis_peti, p, Rect2(Vector2.ZERO, ukuran))
			p.taruh_pusat(Vector2(x0 + float(k) * (ukuran.x + 8.0), y))
			rumah[p] = p.pusat()
			p.diangkat.connect(_on_peti_diangkat)
			p.dilepas.connect(_on_peti_dilepas)
			p.diketuk.connect(_on_peti_diketuk)
			peti_list.append(p)

func _gerbong_terdekat(c: Vector2) -> int:
	var terbaik := -1
	var jarak := 100000.0
	for i in gerbong.size():
		var g = gerbong[i]
		var area := Rect2(g.position + grup.position + Vector2(-6.0, -30.0), g.size + Vector2(12.0, 40.0))
		if area.has_point(c):
			var d := absf(c.x - (area.position.x + area.size.x / 2.0))
			if d < jarak:
				jarak = d
				terbaik = i
	return terbaik

func _process(_delta: float) -> void:
	if peti_list.is_empty() or locked:
		return
	var aktif := -1
	for p in peti_list:
		if p.menyeret:
			aktif = _gerbong_terdekat(p.pusat())
	for i in gerbong.size():
		gerbong[i].sorot = (i == aktif and muatan[i] == null)

func _on_peti_diangkat(p) -> void:
	bunyi.emit("seret")
	var idx := muatan.find(p)
	p.set_meta("asal", idx)
	if idx != -1:
		muatan[idx] = null
		gerbong[idx].terisi = false
	if p.get_parent() != lapis_peti:
		p.reparent(lapis_peti)
	lapis_peti.move_child(p, -1)
	p.skala_dasar = 1.0
	_perbarui_pesan_muatan()

func _on_peti_dilepas(p) -> void:
	if locked or phase != 1:
		_pulang(p)
		return
	var idx := _gerbong_terdekat(p.pusat())
	if idx == -1:
		_pulang(p)
		return
	if muatan[idx] != null:
		_say("Gerbong itu sudah terisi. Pilih gerbong yang masih kosong.")
		_pulang(p)
		return
	_muat(p, idx)

# Ketuk peti: peti di tumpukan masuk ke gerbong kosong pertama; peti di gerbong kembali ke tumpukan
func _on_peti_diketuk(p) -> void:
	if locked or phase != 1:
		_pulang(p)
		return
	if int(p.get_meta("asal", -1)) != -1:
		_pulang(p)
		return
	for i in gerbong.size():
		if muatan[i] == null:
			_muat(p, i)
			return
	_pulang(p)

func _muat(p, idx: int) -> void:
	var g = gerbong[idx]
	muatan[idx] = p
	g.terisi = true
	g.sorot = false
	p.set_meta("asal", -1)
	p.reparent(grup)
	grup.move_child(p, -1)
	var s := minf(1.0, (lebar_g * 0.92) / p.size.x)
	p.skala_dasar = s
	p.skala_ke(s, 0.2)
	var tujuan: Vector2 = g.position + Vector2(lebar_g / 2.0, g.y_dek() + 6.0 - p.size.y * s / 2.0)
	var tw := create_tween()
	tw.tween_property(p, "position", tujuan - p.size / 2.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(_mulai_fase_jawab)
	bunyi.emit("letakkan")
	_perbarui_pesan_muatan()

func _pulang(p) -> void:
	if p.get_parent() != lapis_peti:
		p.reparent(lapis_peti)
	p.set_meta("asal", -1)
	p.skala_dasar = 1.0
	p.skala_ke(1.0, 0.15)
	var tw := create_tween()
	tw.tween_property(p, "position", rumah[p] - p.size / 2.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var daftar: Array = []
	for q in peti_list:
		if q.get_parent() == lapis_peti:
			daftar.append(q)
	daftar.sort_custom(func(a, b): return rumah[a].y > rumah[b].y)
	for q in daftar:
		lapis_peti.move_child(q, -1)
	_perbarui_pesan_muatan()

func _terisi_jumlah() -> int:
	var k := 0
	for m in muatan:
		if m != null:
			k += 1
	return k

func _semua_terisi() -> bool:
	return _terisi_jumlah() == muatan.size()

func _jumlah_teks() -> String:
	var bagian: Array[String] = []
	for i in jml_peti:
		bagian.append(str(isi_peti))
	return " + ".join(bagian)

func _perbarui_pesan_muatan() -> void:
	if phase != 1:
		return
	var k := _terisi_jumlah()
	if k == 0:
		_say("Seret peti bintang ke gerbong yang masih kosong.")
		return
	var bagian: Array[String] = []
	for i in k:
		bagian.append(str(isi_peti))
	_say("%d gerbong terisi: %s" % [k, " + ".join(bagian)])

func _mulai_fase_jawab() -> void:
	if phase != 1 or locked or not _semua_terisi():
		return
	phase = 2
	for p in peti_list:
		p.bisa_seret = false
	for g in gerbong:
		g.sorot = false
	_say("Semua gerbong penuh dan sama banyak. Berapa bintang semuanya?")
	_uap(_cerobong(), 3, 42.0)
	bunyi.emit("muncul")
	var opsi: Array = task["opts"].duplicate()
	opsi.shuffle()
	var lebar := 150.0
	var gap := 20.0
	var total := lebar * float(opsi.size()) + gap * float(opsi.size() - 1)
	var x0 := PUSAT_TUMPUKAN_X - total / 2.0
	# rumus penjumlahan berulang: satu baris, dikecilkan otomatis sampai muat (peti banyak = rumus panjang)
	var teks_rumus := "%s = ?" % _jumlah_teks()
	var lebar_rumus := 760.0
	var ukuran_rumus := 38
	while ukuran_rumus > 20 and _font().get_string_size(teks_rumus, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran_rumus).x > lebar_rumus - 16.0:
		ukuran_rumus -= 2
	var judul := _label_lantai(teks_rumus, Rect2(PUSAT_TUMPUKAN_X - lebar_rumus / 2.0, 522.0, lebar_rumus, 52.0))
	judul.autowrap_mode = TextServer.AUTOWRAP_OFF
	judul.add_theme_font_size_override("font_size", ukuran_rumus)
	for i in opsi.size():
		var nilai := str(opsi[i])
		var b := _tombol_kayu(nilai, Rect2(x0 + float(i) * (lebar + gap), 588.0, lebar, 66.0), board)
		b.pressed.connect(_on_jawaban.bind(b, nilai))
		b.scale = Vector2.ZERO
		b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.35).set_delay(0.1 * float(i)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		jawab_buttons.append(b)

func _on_jawaban(b: Button, nilai: String) -> void:
	if locked or busy:
		return
	if nilai != str(task["a"]):
		b.disabled = true
		b.modulate = Color(1, 1, 1, 0.6)
		_goyang(b)
		_wrong("Hitung lagi semua bintang di peti.\n" + str(task["hint"]))
		return
	_right("%s = %s, jadi %d × %d = %s" % [_jumlah_teks(), nilai, jml_peti, isi_peti, nilai])
	_berangkat()

# ---------- Animasi ----------

func _animasi_adegan() -> void:
	# kereta tiba dari kanan sambil roda berputar, lalu cerobong mengepul
	bunyi.emit.call_deferred("kereta_tiba")   # ditunda: sinyal bunyi baru tersambung setelah setup() selesai
	grup.position.x = 1500.0
	loco.putar = TAU * 4.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(grup, "position:x", 0.0, 1.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(loco, "putar", 0.0, 1.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for g in gerbong:
		g.putar = TAU * 4.0
		tw.tween_property(g, "putar", 0.0, 1.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var tiba := create_tween()
	tiba.tween_interval(1.2)
	tiba.tween_callback(func(): _uap(_cerobong(), 2, 36.0))
	# peti muncul bergantian
	for i in peti_list.size():
		var p = peti_list[i]
		p.scale = Vector2.ZERO
		p.create_tween().tween_property(p, "scale", Vector2.ONE, 0.35).set_delay(0.5 + 0.08 * float(i)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _is_group():
		_say("Seret peti bintang ke gerbong yang masih kosong.")
	else:
		_say("Ketuk gerbong yang berisi jawaban yang benar.")
	# uap tipis terus keluar dari cerobong
	var uap_diam := create_tween().set_loops()
	uap_diam.tween_interval(2.0)
	uap_diam.tween_callback(_uap_diam)

func _uap_diam() -> void:
	if not busy:
		_uap(_cerobong(), 1, 30.0)

func _berangkat() -> void:
	busy = true
	bunyi.emit("kereta_pergi")
	for g in gerbong:
		g.sorot = false
	_tupai_senang()
	_uap(_cerobong(), 5, 50.0)
	var akhir := -TAU * 7.0
	var roda := create_tween().set_parallel(true)
	roda.tween_property(loco, "putar", akhir, 2.3)
	for g in gerbong:
		roda.tween_property(g, "putar", akhir, 2.3)
	var gerak := create_tween()
	gerak.tween_interval(0.35)
	gerak.tween_property(grup, "position:x", 14.0, 0.18).set_trans(Tween.TRANS_SINE)
	gerak.tween_property(grup, "position:x", -1500.0, 1.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	var asap := create_tween().set_loops(8)
	asap.tween_interval(0.28)
	asap.tween_callback(func(): _uap(_cerobong(), 2, 40.0))

# ---------- Petunjuk dan bantuan ----------

func _hint_text() -> String:
	if _is_group() and phase == 1:
		return "Setiap peti berisi %d bintang. Seret satu peti ke tiap gerbong, lalu hitung semuanya." % isi_peti
	return str(task["hint"])

func _help_text() -> String:
	if _is_group():
		return "1. Seret peti bintang ke gerbong kosong (atau ketuk peti).\n2. Isi semua gerbong. Setiap peti sama banyak.\n3. Hitung semua bintang, lalu pilih jawabannya.\n4. Seret peti keluar dari gerbong jika ingin memindahkannya."
	return "1. Baca soal di papan. Tekan BACAKAN jika ingin mendengarnya.\n2. Ketuk gerbong yang berisi jawaban yang benar.\n3. Jika benar, kereta berangkat dan cerobong mengepulkan uap.\n4. Jika belum tepat, baca petunjuk lalu pilih gerbong lain."
