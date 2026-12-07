extends "res://scripts/adegan.gd"
# Soal ketuk Kelas 1: anak mengetuk benda sebanyak yang diminta, lalu menekan PERIKSA.
# Tidak ada pilihan jawaban, jadi tidak bisa ditebak. Dipakai untuk soal "jenis": "ketuk".
# Kunci soal: total (jumlah benda), target (yang harus diketuk), ikon, q, visual, hint, penjelasan.
# Tupai tetap maju atau mundur di batu pijakan, sama seperti soal pilihan (lewat Batu.posisi).

const Batu := preload("res://scripts/batu.gd")
const LATAR := "res://assets/latar_blur.png"
const FONT_ANGKA := "res://assets/font/LilitaOne-Regular.ttf"

var tombol_benda: Array[Button] = []
var lencana: Array[Label] = []
var dipilih: Array = []        # indeks benda yang diketuk, urut sesuai ketukan
var label_hitung: Label
var tombol_periksa: Button

func _draw_background(canvas: Control) -> void:
	if not _draw_custom(canvas, LATAR):
		canvas.draw_rect(Rect2(0, 0, LEBAR, TINGGI), Color("#bfe6a8"))

func _build_scene() -> void:
	if ResourceLoader.exists(FONT_ANGKA):
		var tema := Theme.new()
		tema.default_font = load(FONT_ANGKA) as Font
		theme = tema
	var total := int(task["total"])
	var kolom := total if total <= 6 else int(ceil(total / 2.0))
	var baris := 1 if total <= 6 else 2
	var sel_lebar := minf(170.0, 1080.0 / float(kolom))
	var sel_tinggi := 150.0
	var lebar_grid := sel_lebar * float(kolom)
	var awal_x := (LEBAR - lebar_grid) / 2.0
	var tinggi_grid := sel_tinggi * float(baris)
	var awal_y := 222.0 + (330.0 - tinggi_grid) / 2.0
	for i in total:
		var r := i / kolom
		var c := i % kolom
		var area := Rect2(awal_x + float(c) * sel_lebar + 8.0, awal_y + float(r) * sel_tinggi + 6.0, sel_lebar - 16.0, sel_tinggi - 12.0)
		var b := Button.new()
		b.text = str(task["ikon"])
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 74)
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_gaya_benda(b, false)
		b.pressed.connect(_ketuk.bind(i))
		_put(board, b, area)
		tombol_benda.append(b)
		var l := _text("", 30, Color.WHITE, Color("#7a4a12"))
		l.visible = false
		_put(b, l, Rect2(area.size.x - 54.0, 4.0, 50.0, 44.0))
		lencana.append(l)
	label_hitung = _text("", 26)
	_put(self, label_hitung, Rect2(30, 566, 450, 88))
	_perbarui_hitung()
	tombol_periksa = _button("PERIKSA", Color("#269c63"), Rect2(1214, 574, 146, 72), _periksa, self, 26)

func _gaya_benda(b: Button, aktif: bool) -> void:
	var warna := Color("#ffe08a") if aktif else Color(1, 1, 1, 0.55)
	var tepi := Color("#e0a000") if aktif else Color("#c9a56a")
	b.add_theme_stylebox_override("normal", _style(warna, tepi, 26))
	b.add_theme_stylebox_override("hover", _style(warna.lightened(0.12), tepi, 26))
	b.add_theme_stylebox_override("pressed", _style(warna.darkened(0.08), tepi, 26))

func _perbarui_hitung() -> void:
	var nomor := mini(Batu.posisi, Batu.BATU.size())
	label_hitung.text = "Diketuk: %d\nPerjalanan tupai: batu %d dari %d" % [dipilih.size(), nomor, Batu.BATU.size()]

func _ketuk(i: int) -> void:
	if locked:
		return
	bunyi.emit("letakkan")
	if dipilih.has(i):
		dipilih.erase(i)
	else:
		dipilih.append(i)
	for k in tombol_benda.size():
		var urutan := dipilih.find(k)
		_gaya_benda(tombol_benda[k], urutan >= 0)
		lencana[k].visible = urutan >= 0
		lencana[k].text = str(urutan + 1)
	_perbarui_hitung()

func _periksa() -> void:
	if locked:
		return
	var target := int(task["target"])
	if dipilih.size() == target:
		var maju := mini(Batu.posisi + 1, Batu.BATU.size())
		var kata := " Tupai maju ke batu berikutnya!"
		if Batu.soal_ke >= Batu.soal_total - 1:
			maju = Batu.BATU.size()
			kata = " Hebat! Tupai melompat sampai batu terakhir!"
		Batu.posisi = maju
		for b in tombol_benda:
			b.disabled = true
		tombol_periksa.disabled = true
		_perbarui_hitung()
		_right(str(task.get("penjelasan", "Betul! Kamu mengetuk %d." % target)) + kata)
		return
	Batu.posisi = maxi(Batu.posisi - 1, 0)
	_perbarui_hitung()
	var kata_salah := "kurang" if dipilih.size() < target else "kelebihan"
	_wrong("Belum tepat. Kamu mengetuk %d, harusnya %d (%s). Tupai mundur satu batu. Coba lagi!\n%s" % [dipilih.size(), target, kata_salah, _hint_text()])
	_shake(tombol_periksa)

func _help_text() -> String:
	return "1. Baca soal di bagian atas. Tekan BACAKAN jika ingin mendengarnya.\n2. Ketuk benda satu per satu. Angka kecil menunjukkan hitunganmu.\n3. Ketuk lagi untuk membatalkan.\n4. Tekan PERIKSA jika sudah yakin.\n5. Benar: tupai maju ke batu berikutnya. Salah: tupai mundur satu batu."
