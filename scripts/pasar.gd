extends "res://scripts/zona_kelas2.gd"
# Zona Kelas 2: Pasar Mini & Nilai Tempat (di peron stasiun).
# Soal "bayar": barang dagangan berlabel harga. Seret kantong puluhan (10) dan koin satuan (1) ke nampan
#               sampai jumlahnya sama dengan harga, lalu tekan BAYAR. Persediaan tidak habis (salinan).
# Soal "urut" : balok ratusan (biru), puluhan (hijau), satuan (oranye) membentuk tiap bilangan.
#               Seret kartu bilangan ke rak sampai terurut dari terkecil (atau terbesar), lalu tekan PERIKSA.
# Ketuk benda juga bisa: ketuk persediaan untuk menaruh ke nampan, ketuk benda di nampan untuk mengembalikan.

const AREA_LAPAK := Rect2(250, 196, 560, 304)
const AREA_NAMPAN := Rect2(262, 514, 550, 140)
const AREA_DOMPET := Rect2(836, 524, 236, 130)
const AREA_JUMLAH := Rect2(1086, 524, 266, 80)
const AREA_AKSI := Rect2(1086, 614, 160, 62)
const AREA_AKSI_2 := Rect2(1256, 614, 96, 62)
const KAPASITAS_KANTONG := 10
const KAPASITAS_KOIN := 12

var lapis: Control
var lapak: Control
var barang: Control
var tag: Control
var nampan: Control
var dompet: Control
var isi_nampan: Array = []
var label_jumlah: Label
var label_rincian: Label
# mode urut
var rak: Control
var kartu: Array = []
var slot_rect: Array = []   # Rect2 global tiap slot
var isi_slot: Array = []
var rumah: Dictionary = {}  # kartu -> pusat asal
var lokasi: Dictionary = {} # kartu -> indeks slot atau -1

func _mode() -> String:
	return str(task.get("jenis", "bayar"))

func _build_scene() -> void:
	_bangun_papan(str(task.get("visual", "")))
	_bangun_tupai()
	if _mode() == "urut":
		_bangun_urut()
	else:
		_bangun_bayar()
	lapis = Control.new()
	lapis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(board, lapis, Rect2(0, 0, LEBAR, TINGGI))
	if _mode() == "urut":
		_bangun_kartu()

# ============ BAYAR ============

func _buat_token(jenis_t: String):
	var t
	if jenis_t == "kantong":
		t = Gambar.Kantong.new()
		t.size = Vector2(64, 76)
	else:
		t = Gambar.Koin.new()
		t.size = Vector2(54, 54)
	t.huruf = _font()
	return t

func _bangun_bayar() -> void:
	lapak = Gambar.Lapak.new()
	lapak.huruf = _font()
	lapak.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(board, lapak, AREA_LAPAK)
	lapak.pivot_offset = Vector2(AREA_LAPAK.size.x / 2.0, AREA_LAPAK.size.y)
	# barang dagangan di atas meja
	barang = Gambar.Barang.new()
	barang.jenis = str(task.get("barang", "buku"))
	barang.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(board, barang, Rect2(475, 308, 110, 110))
	barang.scale = Vector2(1.5, 1.5)
	# label harga
	tag = Gambar.LabelHarga.new()
	tag.huruf = _font()
	tag.nilai = str(int(task["harga"]))
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(board, tag, Rect2(626, 376, 104, 62))
	# nampan uang
	nampan = Gambar.Nampan.new()
	nampan.huruf = _font()
	nampan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(board, nampan, AREA_NAMPAN)
	# dompet berisi persediaan
	dompet = Gambar.Alas.new()
	dompet.huruf = _font()
	dompet.judul = "DOMPET"
	dompet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(board, dompet, AREA_DOMPET)
	_buat_sumber("kantong", Vector2(AREA_DOMPET.position.x + 66.0, AREA_DOMPET.position.y + 82.0))
	_buat_sumber("koin", Vector2(AREA_DOMPET.position.x + 168.0, AREA_DOMPET.position.y + 84.0))
	# jumlah uang
	var panel := Gambar.Alas.new()
	panel.huruf = _font()
	panel.judul = "JUMLAH UANG"
	panel.warna_isi = Color("#3d7fb0")
	panel.warna_tepi = Color("#1d4a6c")
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(board, panel, AREA_JUMLAH)
	# angka dan rincian berada di pita bawah judul (y 30 sampai 76 dari atas kotak), tidak menyentuh tepi
	label_jumlah = _text("0", 40, Color.WHITE, Color("#1d4a6c"))
	label_jumlah.add_theme_font_override("font", _font())
	label_jumlah.autowrap_mode = TextServer.AUTOWRAP_OFF
	_put(board, label_jumlah, Rect2(AREA_JUMLAH.position + Vector2(6, 30), Vector2(104, 44)))
	label_rincian = _text("0 puluhan\n0 satuan", 16, Color.WHITE, Color("#1d4a6c"))
	label_rincian.add_theme_font_override("font", _font())
	label_rincian.autowrap_mode = TextServer.AUTOWRAP_OFF
	_put(board, label_rincian, Rect2(AREA_JUMLAH.position + Vector2(112, 30), Vector2(148, 44)))
	_button("BAYAR", Color("#269c63"), AREA_AKSI, _bayar, self, 28)
	_button("ULANG", Color("#8a8f96"), AREA_AKSI_2, _ulang, self, 20)

func _buat_sumber(jenis_t: String, pusat_t: Vector2) -> void:
	var m = _buat_token(jenis_t)
	m.sumber = true
	board.add_child(m)
	m.taruh_pusat(pusat_t)
	m.diangkat.connect(_on_sumber.bind(jenis_t))

func _on_sumber(master, jenis_t: String) -> void:
	if locked:
		return
	var t = _buat_token(jenis_t)
	lapis.add_child(t)
	t.taruh_pusat(master.pusat())
	t.bisa_seret = true
	t.set_meta("asal_nampan", false)
	t.diangkat.connect(_on_token_diangkat)
	t.dilepas.connect(_on_token_dilepas)
	t.diketuk.connect(_on_token_diketuk)
	t.mulai_seret(master.pusat())

func _hentikan_tw(t) -> void:
	if t.has_meta("tw"):
		var lama: Tween = t.get_meta("tw")
		if lama != null and lama.is_valid():
			lama.kill()

func _on_token_diangkat(t) -> void:
	bunyi.emit("seret")
	_hentikan_tw(t)
	t.skala_dasar = 1.0
	if isi_nampan.has(t):
		isi_nampan.erase(t)
		t.set_meta("asal_nampan", true)
		_susun_nampan()
		_perbarui_jumlah()
	else:
		t.set_meta("asal_nampan", false)

func _on_token_dilepas(t) -> void:
	if locked:
		_buang(t)
		return
	if AREA_NAMPAN.grow(14.0).has_point(t.pusat()):
		_taruh_nampan(t)
	else:
		_buang(t)

func _on_token_diketuk(t) -> void:
	if locked:
		_buang(t)
		return
	if bool(t.get_meta("asal_nampan", false)):
		_buang(t)
	else:
		_taruh_nampan(t)

func _jumlah_jenis(kantong: bool) -> int:
	var k := 0
	for t in isi_nampan:
		if (t is Gambar.Kantong) == kantong:
			k += 1
	return k

func _taruh_nampan(t) -> void:
	var kantong: bool = t is Gambar.Kantong
	var batas := KAPASITAS_KANTONG if kantong else KAPASITAS_KOIN
	if _jumlah_jenis(kantong) >= batas:
		_say("Nampan sudah penuh. Kurangi dulu sebelum menambah.")
		_buang(t)
		return
	isi_nampan.append(t)
	t.set_meta("asal_nampan", true)
	t.skala_dasar = 0.75
	t.skala_ke(0.75, 0.18)
	bunyi.emit("letakkan")
	_susun_nampan()
	_perbarui_jumlah()

func _buang(t) -> void:
	isi_nampan.erase(t)
	t.bisa_seret = false
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw: Tween = t.create_tween().set_parallel(true)
	tw.tween_property(t, "modulate:a", 0.0, 0.18)
	tw.tween_property(t, "position:y", t.position.y + 20.0, 0.18)
	tw.chain().tween_callback(t.queue_free)
	_susun_nampan()
	_perbarui_jumlah()

func _susun_nampan() -> void:
	var a := 0
	var b := 0
	for t in isi_nampan:
		var tujuan: Vector2
		if t is Gambar.Kantong:
			tujuan = Vector2(AREA_NAMPAN.position.x + 42.0 + float(a) * 50.0, AREA_NAMPAN.position.y + 42.0)
			a += 1
		else:
			tujuan = Vector2(AREA_NAMPAN.position.x + 38.0 + float(b) * 44.0, AREA_NAMPAN.position.y + 91.0)
			b += 1
		_hentikan_tw(t)
		var tw := create_tween()
		tw.tween_property(t, "position", tujuan - t.size / 2.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.set_meta("tw", tw)

func _total() -> int:
	return _jumlah_jenis(true) * 10 + _jumlah_jenis(false)

func _perbarui_jumlah() -> void:
	var total := _total()
	label_jumlah.text = str(total)
	label_rincian.text = "%d puluhan\n%d satuan" % [_jumlah_jenis(true), _jumlah_jenis(false)]

func _ulang() -> void:
	if locked:
		return
	for t in isi_nampan.duplicate():
		_buang(t)
	message_box.visible = false

func _bayar() -> void:
	if locked:
		return
	var harga := int(task["harga"])
	var total := _total()
	var koin := _jumlah_jenis(false)
	if total == harga and koin >= 10:
		_wrong("Kamu punya %d koin. Tukar 10 koin dengan 1 kantong puluhan, ya!" % koin)
		return
	if total == harga:
		for t in isi_nampan:
			t.bisa_seret = false
			t.skala_ke(0.95, 0.2)
		_tupai_senang()
		_jump(barang)
		_percik(Vector2(AREA_NAMPAN.get_center().x, AREA_NAMPAN.position.y + 40.0), 10, 150.0, 30.0)
		_right("Pas! %d = %d puluhan + %d satuan. Terima kasih sudah membeli!" % [harga, int(floor(harga / 10.0)), harga % 10])
		return
	if total < harga:
		_wrong("Uangmu masih kurang %d.\n%s" % [harga - total, str(task["hint"])])
	else:
		_wrong("Uangmu kelebihan %d. Kurangi dulu.\n%s" % [total - harga, str(task["hint"])])

# ============ URUT ============

func _bangun_urut() -> void:
	var angka: Array = task["angka"]
	var n := clampi(angka.size(), 2, 4)
	var pitch := 196.0
	var lebar_rak := float(n) * pitch + 24.0
	var rak_x := 650.0 - lebar_rak / 2.0
	rak = Gambar.Rak.new()
	rak.huruf = _font()
	rak.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(board, rak, Rect2(rak_x, 322.0, lebar_rak, 192.0))
	rak.pivot_offset = Vector2(lebar_rak / 2.0, 192.0)
	var daftar: Array = []
	for i in n:
		var r := Rect2(12.0 + float(i) * pitch, 14.0, 184.0, 164.0)
		daftar.append(r)
		slot_rect.append(Rect2(Vector2(rak_x, 322.0) + r.position, r.size))
		isi_slot.append(null)
	rak.slot = daftar
	var naik := str(task.get("arah", "naik")) != "turun"
	var kiri := _text("TERKECIL" if naik else "TERBESAR", 20, Color.WHITE, Color("#4a2712"))
	var kanan := _text("TERBESAR" if naik else "TERKECIL", 20, Color.WHITE, Color("#4a2712"))
	kiri.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	kanan.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	kiri.add_theme_font_override("font", _font())
	kanan.add_theme_font_override("font", _font())
	_put(board, kiri, Rect2(rak_x + 6.0, 294.0, 200.0, 26.0))
	_put(board, kanan, Rect2(rak_x + lebar_rak - 206.0, 294.0, 200.0, 26.0))
	_button("PERIKSA", Color("#269c63"), Rect2(1086, 614, 200, 62), _periksa, self, 28)

func _bangun_kartu() -> void:
	var angka: Array = task["angka"]
	var n := slot_rect.size()
	var urutan: Array = []
	for i in n:
		urutan.append(i)
	var benar := _urutan_benar()
	for coba in 12:
		urutan.shuffle()
		var nilai: Array = []
		for i in urutan:
			nilai.append(int(angka[i]))
		if nilai != benar:
			break
	for k in n:
		var kt := Gambar.BalokAngka.new()
		kt.huruf = _font()
		kt.angka = int(angka[urutan[k]])
		kt.bisa_seret = true
		_put(lapis, kt, Rect2(0, 0, 176, 150))
		var s: Rect2 = slot_rect[k]
		kt.taruh_pusat(Vector2(s.get_center().x, 598.0))
		rumah[kt] = kt.pusat()
		lokasi[kt] = -1
		kt.diangkat.connect(_on_kartu_diangkat)
		kt.dilepas.connect(_on_kartu_dilepas)
		kt.diketuk.connect(_on_kartu_diketuk)
		kartu.append(kt)

func _urutan_benar() -> Array:
	var benar: Array = []
	for a in task["angka"]:
		benar.append(int(a))
	benar.sort()
	if str(task.get("arah", "naik")) == "turun":
		benar.reverse()
	return benar

func _process(_delta: float) -> void:
	if kartu.is_empty() or locked:
		return
	var aktif := -1
	for kt in kartu:
		if kt.menyeret:
			aktif = _slot_di(kt.pusat())
	if rak.sorot_ke != aktif:
		rak.sorot_ke = aktif

func _slot_di(c: Vector2) -> int:
	for i in slot_rect.size():
		var r: Rect2 = slot_rect[i]
		if r.grow(24.0).has_point(c):
			return i
	return -1

func _on_kartu_diangkat(kt) -> void:
	bunyi.emit("seret")
	_hentikan_tw(kt)
	var i: int = lokasi[kt]
	if i != -1:
		isi_slot[i] = null
		lokasi[kt] = -1
		kt.set_meta("asal", i)
	else:
		kt.set_meta("asal", -1)
	kt.skala_dasar = 1.0
	lapis.move_child(kt, -1)

func _on_kartu_dilepas(kt) -> void:
	rak.sorot_ke = -1
	if locked:
		_kartu_ke_rumah(kt)
		return
	var j := _slot_di(kt.pusat())
	if j == -1:
		_kartu_ke_rumah(kt)
		return
	_taruh_slot(kt, j, int(kt.get_meta("asal", -1)))

func _on_kartu_diketuk(kt) -> void:
	if locked:
		_kartu_ke_rumah(kt)
		return
	if int(kt.get_meta("asal", -1)) != -1:
		_kartu_ke_rumah(kt)
		return
	for i in isi_slot.size():
		if isi_slot[i] == null:
			_taruh_slot(kt, i, -1)
			return
	_kartu_ke_rumah(kt)

func _gerak(kt, tujuan: Vector2) -> void:
	_hentikan_tw(kt)
	var tw := create_tween()
	tw.tween_property(kt, "position", tujuan - kt.size / 2.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	kt.set_meta("tw", tw)

func _kartu_ke_rumah(kt) -> void:
	lokasi[kt] = -1
	kt.set_meta("asal", -1)
	kt.skala_dasar = 1.0
	kt.skala_ke(1.0, 0.15)
	_gerak(kt, rumah[kt])

# j = slot tujuan, dari = slot asal kartu (-1 bila dari tumpukan). Kartu yang tergeser pindah ke tempat asal.
func _taruh_slot(kt, j: int, dari: int) -> void:
	var lama = isi_slot[j]
	if lama != null:
		if dari != -1:
			isi_slot[dari] = lama
			lokasi[lama] = dari
			_gerak(lama, _pusat_slot(dari))
		else:
			lokasi[lama] = -1
			lama.skala_dasar = 1.0
			lama.skala_ke(1.0, 0.15)
			_gerak(lama, rumah[lama])
	isi_slot[j] = kt
	lokasi[kt] = j
	kt.set_meta("asal", -1)
	kt.skala_dasar = 0.95
	kt.skala_ke(0.95, 0.15)
	_gerak(kt, _pusat_slot(j))
	bunyi.emit("letakkan")
	message_box.visible = false

func _pusat_slot(j: int) -> Vector2:
	var r: Rect2 = slot_rect[j]
	return r.get_center()

func _periksa() -> void:
	if locked:
		return
	var nilai: Array = []
	for s in isi_slot:
		if s == null:
			_say("Letakkan semua kartu di rak dulu.")
			return
		nilai.append(s.angka)
	if nilai != _urutan_benar():
		_wrong("Urutannya belum tepat. Geser kartu untuk menukar tempatnya.\n" + str(task["hint"]))
		return
	var tanda := " < " if str(task.get("arah", "naik")) != "turun" else " > "
	var bagian: Array[String] = []
	for v in nilai:
		bagian.append(str(v))
	for kt in kartu:
		kt.bisa_seret = false
	_tupai_senang()
	_percik(Vector2(rak.position.x + rak.size.x / 2.0, rak.position.y + 40.0), 10, 170.0, 30.0)
	_right("Urutan benar: %s" % tanda.join(bagian))

# ============ Animasi masuk, petunjuk, bantuan ============

func _animasi_adegan() -> void:
	var penanda := lapak if lapak != null else rak
	penanda.scale = Vector2(1.0, 0.0)
	penanda.create_tween().tween_property(penanda, "scale", Vector2.ONE, 0.5).set_delay(0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if lapak != null:
		for n in [barang, tag]:
			n.modulate.a = 0.0
			n.create_tween().tween_property(n, "modulate:a", 1.0, 0.3).set_delay(0.6)
		for n in [nampan, dompet]:
			var y0: float = n.position.y
			n.position.y = y0 + 90.0
			n.modulate.a = 0.0
			var tw: Tween = n.create_tween().set_parallel(true)
			tw.tween_property(n, "position:y", y0, 0.45).set_delay(0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(n, "modulate:a", 1.0, 0.3).set_delay(0.5)
		_say("Seret kantong 10 dan koin 1 ke nampan sampai jumlahnya sama dengan harga.")
	else:
		for i in kartu.size():
			var kt = kartu[i]
			kt.scale = Vector2.ZERO
			kt.create_tween().tween_property(kt, "scale", Vector2.ONE, 0.35).set_delay(0.6 + 0.1 * float(i)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_say("Seret kartu bilangan ke rak. Balok biru = ratusan, hijau = puluhan, oranye = satuan.")

func _hint_text() -> String:
	return str(task["hint"])

func _help_text() -> String:
	if _mode() == "urut":
		return "1. Lihat balok pada tiap kartu: biru ratusan, hijau puluhan, oranye satuan.\n2. Seret kartu ke rak sesuai urutan yang diminta.\n3. Seret kartu ke kotak lain untuk menukar tempatnya.\n4. Tekan PERIKSA jika semua kartu sudah di rak."
	return "1. Lihat harga barang pada label.\n2. Seret kantong 10 dan koin 1 ke nampan (atau ketuk).\n3. Jumlah uangmu tampil di kotak JUMLAH UANG.\n4. Ketuk benda di nampan untuk mengembalikannya. Tekan BAYAR jika sudah pas."
