extends Control
# Lapisan efek di atas gambar peta kota (layar start). Semua digambar dengan kode:
# partikel emas melayang, kilau berjalan di judul, kilau piala, cincin ketuk di papan Kelas,
# Koordinat mengikuti gambar peta 1376 x 768.

signal kilau

const PETA := Vector2(1376, 768)
const AREA_KELAS: Array[Rect2] = [Rect2(164, 479, 178, 58), Rect2(609, 558, 179, 57), Rect2(1062, 548, 178, 57)]
const JUDUL_X_AWAL := 290.0
const JUDUL_X_AKHIR := 1100.0
const JUDUL_Y := 98.0
const TITIK_PIALA: Array[Vector2] = [Vector2(1186, 52), Vector2(1262, 24), Vector2(1318, 96)]
const JUMLAH_PARTIKEL := 30

var waktu := 0.0
var tampil := 0.0          # 0 sampai 1: efek muncul pelan setelah awan menyibak
var partikel: Array = []
var kilau_t := -1.0        # waktu berjalan kilau judul; -1 = tidak aktif
var kilau_berikut := 2.2
var rng := RandomNumberGenerator.new()
var kotak := StyleBoxFlat.new()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	rng.seed = 7
	kotak.draw_center = false
	for i in JUMLAH_PARTIKEL:
		var p := _partikel_baru()
		p["age"] = rng.randf_range(0.0, float(p["dur"]))
		partikel.append(p)

func _partikel_baru() -> Dictionary:
	return {
		"x": rng.randf_range(0.0, PETA.x),
		"y": rng.randf_range(420.0, 790.0),
		"v": rng.randf_range(14.0, 34.0),
		"s": rng.randf_range(1.6, 3.8),
		"f": rng.randf() * TAU,
		"age": 0.0,
		"dur": rng.randf_range(8.0, 14.0),
	}

# Dipanggil setiap peta ditampilkan lagi agar urutan animasi mulai dari awal
func mulai_ulang() -> void:
	waktu = 0.0
	tampil = 0.0
	kilau_t = -1.0
	kilau_berikut = 2.2

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	waktu += delta
	tampil = clampf((waktu - 0.9) / 0.8, 0.0, 1.0)
	for i in partikel.size():
		var p: Dictionary = partikel[i]
		p["age"] = float(p["age"]) + delta
		if float(p["age"]) > float(p["dur"]):
			partikel[i] = _partikel_baru()
	kilau_berikut -= delta
	if kilau_t < 0.0 and kilau_berikut <= 0.0:
		kilau_t = 0.0
		kilau_berikut = 7.0
		kilau.emit()
	if kilau_t >= 0.0:
		kilau_t += delta
		if kilau_t > 2.0:
			kilau_t = -1.0
	queue_redraw()

func _bintang4(c: Vector2, r: float, warna: Color) -> void:
	if r <= 0.5:
		return
	var pts := PackedVector2Array()
	for k in 8:
		var rr := r if k % 2 == 0 else r * 0.22
		var sudut := -PI / 2.0 + TAU * float(k) / 8.0
		pts.append(c + Vector2(cos(sudut), sin(sudut)) * rr)
	draw_colored_polygon(pts, warna)

func _draw() -> void:
	if tampil <= 0.0:
		return
	draw_set_transform(Vector2.ZERO, 0.0, size / PETA)
	var a := tampil

	# partikel emas melayang naik
	for p in partikel:
		var u := float(p["age"]) / float(p["dur"])
		var al := sin(PI * u) * 0.8 * a
		var pos := Vector2(float(p["x"]) + sin(waktu * 0.9 + float(p["f"])) * 14.0, float(p["y"]) - float(p["v"]) * float(p["age"]))
		var r := float(p["s"])
		draw_circle(pos, r * 2.6, Color(1.0, 0.95, 0.6, al * 0.25))
		draw_circle(pos, r, Color(1.0, 0.98, 0.82, al))

	# kilau berjalan di judul
	if kilau_t >= 0.0:
		for i in 6:
			var lokal := kilau_t - float(i) * 0.22
			if lokal > 0.0 and lokal < 0.6:
				var s := sin(PI * lokal / 0.6)
				var x := JUDUL_X_AWAL + (JUDUL_X_AKHIR - JUDUL_X_AWAL) * float(i) / 5.0
				var c := Vector2(x, JUDUL_Y + sin(float(i) * 1.7) * 24.0)
				draw_circle(c, 22.0 * s, Color(1.0, 0.95, 0.6, 0.25 * s))
				_bintang4(c, 32.0 * s, Color(1.0, 1.0, 0.92, s))

	# kilau piala
	for i in TITIK_PIALA.size():
		var s := 0.5 + 0.5 * sin(waktu * 2.2 + float(i) * 2.1)
		_bintang4(TITIK_PIALA[i], 8.0 + 12.0 * s, Color(1.0, 1.0, 0.85, s * a))

	# cincin ketuk di papan Kelas 1, 2, 3
	kotak.set_border_width_all(4)
	for i in AREA_KELAS.size():
		var fase := fposmod(waktu / 2.4 + float(i) / 3.0, 1.0)
		var tumbuh := fase * 16.0
		kotak.border_color = Color(1.0, 0.95, 0.5, (1.0 - fase) * 0.6 * a)
		kotak.set_corner_radius_all(int(24.0 + tumbuh))
		draw_style_box(kotak, AREA_KELAS[i].grow(tumbuh))

