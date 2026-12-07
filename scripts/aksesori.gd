extends Control
# Aksesori tupai dari Toko, digambar dengan kode di atas gambar tupai (tanpa aset tambahan).
# Dipasang otomatis oleh main.gd pada setiap TextureRect yang memuat gambar tupai (pasang_semua).
# Posisi tiap aksesori memakai pecahan ukuran gambar (0..1), berbeda untuk tiap pose tupai (tabel POSE).
# Pelangi (latar) digambar oleh class Pelangi dan dipasang di belakang layar permainan.

const TokoData := preload("res://scripts/toko_data.gd")

# kunci pose -> {atas: pucuk kepala, mata: tengah dua mata, lebar: lebar muka, miring: kemiringan kepala (radian),
#               leher: tengah leher, kaki: dua kaki}
const POSE := {
	"tupai": {"atas": Vector2(0.58, 0.075), "mata": Vector2(0.67, 0.335), "lebar": 0.40, "miring": -0.20,
		"leher": Vector2(0.62, 0.52), "kaki": [Vector2(0.52, 0.955), Vector2(0.76, 0.955)]},
	"tupai_diam": {"atas": Vector2(0.58, 0.075), "mata": Vector2(0.67, 0.305), "lebar": 0.42, "miring": -0.03,
		"leher": Vector2(0.62, 0.50), "kaki": [Vector2(0.50, 0.945), Vector2(0.77, 0.945)]},
	"tupai_senang": {"atas": Vector2(0.60, 0.075), "mata": Vector2(0.66, 0.305), "lebar": 0.46, "miring": -0.03,
		"leher": Vector2(0.62, 0.50), "kaki": [Vector2(0.50, 0.945), Vector2(0.78, 0.945)]},
	"hasil": {"atas": Vector2(0.58, 0.06), "mata": Vector2(0.68, 0.31), "lebar": 0.40, "miring": -0.05,
		"leher": Vector2(0.64, 0.50), "kaki": [Vector2(0.55, 0.95), Vector2(0.82, 0.95)]},
}

var host: TextureRect
var versi_lalu := -1
var tekstur_lalu: Texture2D

# ---------- Pemasangan ----------

static func _kunci(tex: Texture2D) -> String:
	if tex == null:
		return ""
	var p := tex.resource_path
	if p.ends_with("/assets/tupai.png"):
		return "tupai"
	if p.ends_with("/ui/tupai_diam.png"):
		return "tupai_diam"
	if p.ends_with("/ui/tupai_senang.png"):
		return "tupai_senang"
	if p.ends_with("/ui/hasil/tupai.png"):
		return "hasil"
	return ""

# Pasang aksesori pada semua gambar tupai di bawah simpul akar (aman dipanggil berulang)
static func pasang_semua(akar: Node) -> void:
	if akar is TextureRect and _kunci(akar.texture) != "" and akar.get_node_or_null("Aksesori") == null:
		var a = (load("res://scripts/aksesori.gd") as GDScript).new()
		a.name = "Aksesori"
		a.host = akar
		a.mouse_filter = Control.MOUSE_FILTER_IGNORE
		akar.add_child(a)
		a.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for c in akar.get_children():
		if c.name != "Aksesori":
			pasang_semua(c)

# Pelangi di langit layar permainan (di atas latar, di bawah benda permainan)
static func pasang_pelangi(layar: Control) -> void:
	var ada := layar.get_node_or_null("Pelangi")
	var perlu := TokoData.pakai_ya("pelangi")
	if ada != null and not perlu:
		ada.queue_free()
	elif ada == null and perlu and layar.get_child_count() > 0:
		var p := Pelangi.new()
		p.name = "Pelangi"
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layar.add_child(p)
		p.position = Vector2.ZERO
		p.size = Vector2(1376, 768)
		layar.move_child(p, 1 if layar.get_child_count() > 2 else 0)

class Pelangi extends Control:
	func _draw() -> void:
		var warna := [Color("#ef4b4b"), Color("#f7922d"), Color("#f9d83a"), Color("#5cc15a"), Color("#3aa0e8"), Color("#7a5cd6")]
		var pusat := Vector2(size.x * 0.5, size.y * 0.98)
		for i in warna.size():
			var c: Color = warna[i]
			c.a = 0.62
			draw_arc(pusat, 640.0 - float(i) * 24.0, PI * 1.08, PI * 1.92, 90, c, 24.0, true)

# ---------- Gambar ----------

func _process(_d: float) -> void:
	if host == null:
		return
	if versi_lalu != TokoData.versi or tekstur_lalu != host.texture:
		versi_lalu = TokoData.versi
		tekstur_lalu = host.texture
		queue_redraw()

func _draw() -> void:
	if host == null or host.texture == null or TokoData.dipakai.is_empty():
		return
	var kunci := _kunci(host.texture)
	if kunci == "":
		return
	var pose: Dictionary = POSE[kunci]
	var ts := host.texture.get_size()
	var skala := minf(size.x / ts.x, size.y / ts.y)
	var area_g := ts * skala
	var asal := (size - area_g) / 2.0
	var tinggi := area_g.y
	var u := area_g.x * float(pose["lebar"])   # satuan ukuran = lebar muka
	if TokoData.pakai_ya("syal"):
		_syal(asal + _px(pose["leher"], area_g), u, float(pose["miring"]))
	if TokoData.pakai_ya("sepatu"):
		for k in pose["kaki"]:
			_sepatu(asal + _px(k, area_g), u * 0.52)
	if TokoData.pakai_ya("kacamata"):
		_kacamata(asal + _px(pose["mata"], area_g), u, float(pose["miring"]))
	if TokoData.pakai_ya("topi"):
		_topi(asal + _px(pose["atas"], area_g), u, float(pose["miring"]))

func _px(f: Vector2, area: Vector2) -> Vector2:
	return Vector2(f.x * area.x, f.y * area.y)

func _topi(p: Vector2, u: float, miring: float) -> void:
	draw_set_transform(p + Vector2(0, u * 0.15), miring, Vector2.ONE)
	var lebar_pinggir := u * 0.72
	var lebar_badan := u * 0.46
	var tinggi_badan := u * 0.44
	# pinggiran topi
	draw_rect(Rect2(-lebar_pinggir / 2.0, -u * 0.07, lebar_pinggir, u * 0.12), Color("#3a2a55"))
	draw_rect(Rect2(-lebar_pinggir / 2.0, -u * 0.07, lebar_pinggir, u * 0.04), Color(1, 1, 1, 0.18))
	# badan topi
	draw_rect(Rect2(-lebar_badan / 2.0, -u * 0.07 - tinggi_badan, lebar_badan, tinggi_badan), Color("#4a3470"))
	draw_rect(Rect2(-lebar_badan / 2.0, -u * 0.07 - tinggi_badan, lebar_badan * 0.2, tinggi_badan), Color(1, 1, 1, 0.12))
	# pita merah
	draw_rect(Rect2(-lebar_badan / 2.0, -u * 0.07 - u * 0.15, lebar_badan, u * 0.12), Color("#e0533f"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _kacamata(p: Vector2, u: float, miring: float) -> void:
	draw_set_transform(p, miring, Vector2.ONE)
	var jarak := u * 0.50
	var r := u * 0.20
	var tepi := Color("#1f5f99")
	for sisi in [-1.0, 1.0]:
		var c := Vector2(sisi * jarak / 2.0, 0.0)
		draw_circle(c, r, Color(0.65, 0.85, 1.0, 0.38))
		draw_arc(c, r, 0.0, TAU, 40, tepi, maxf(3.0, u * 0.045), true)
		draw_arc(c + Vector2(-r * 0.25, -r * 0.25), r * 0.55, PI * 1.05, PI * 1.55, 12, Color(1, 1, 1, 0.8), maxf(2.0, u * 0.03), true)
	draw_line(Vector2(-jarak / 2.0 + r, 0), Vector2(jarak / 2.0 - r, 0), tepi, maxf(3.0, u * 0.045), true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _syal(p: Vector2, u: float, miring: float) -> void:
	draw_set_transform(p, miring * 0.5, Vector2.ONE)
	var lebar := u * 1.05
	var tebal := u * 0.20
	var merah := Color("#d9382f")
	draw_rect(Rect2(-lebar / 2.0, -tebal / 2.0, lebar, tebal), merah)
	draw_circle(Vector2(-lebar / 2.0, 0), tebal / 2.0, merah)
	draw_circle(Vector2(lebar / 2.0, 0), tebal / 2.0, merah)
	for k in 5:
		draw_rect(Rect2(-lebar / 2.0 + u * 0.12 + float(k) * u * 0.20, -tebal / 2.0, u * 0.07, tebal), Color(1, 0.93, 0.8))
	# ujung syal yang menjuntai
	draw_rect(Rect2(lebar * 0.12, tebal * 0.2, u * 0.2, u * 0.42), merah)
	draw_rect(Rect2(lebar * 0.12, u * 0.22, u * 0.2, u * 0.07), Color(1, 0.93, 0.8))
	draw_rect(Rect2(lebar * 0.12, tebal * 0.2 + u * 0.42 - u * 0.05, u * 0.2, u * 0.05), merah.darkened(0.25))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _sepatu(p: Vector2, u: float) -> void:
	draw_set_transform(p, 0.0, Vector2.ONE)
	var l := u * 1.05
	var t := u * 0.85
	var merah := Color("#e63b3b")
	draw_circle(Vector2(l * 0.28, -t * 0.40), t * 0.40, merah)                    # ujung sepatu bulat
	draw_rect(Rect2(-l * 0.5, -t * 0.82, l * 0.62, t * 0.82), merah)              # badan dan tumit
	draw_rect(Rect2(-l * 0.5, -t * 0.82, l * 0.62, t * 0.12), Color("#b02424"))   # bibir sepatu
	draw_rect(Rect2(-l * 0.54, -t * 0.20, l * 1.14, t * 0.20), Color("#fdfdfd"))   # sol putih
	draw_rect(Rect2(-l * 0.30, -t * 0.62, l * 0.40, t * 0.07), Color(1, 1, 1, 0.95))   # tali
	draw_rect(Rect2(-l * 0.30, -t * 0.46, l * 0.40, t * 0.07), Color(1, 1, 1, 0.95))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# Ikon barang untuk kartu Toko (digambar kode, tidak bergantung pada font emoji)
class IkonBarang extends "res://scripts/aksesori.gd":
	var id := ""

	func _draw() -> void:
		var c := size / 2.0
		var u := minf(size.x, size.y)
		match id:
			"topi":
				_topi(c + Vector2(0, u * 0.30), u * 1.35, 0.0)
			"kacamata":
				_kacamata(c, u * 1.15, 0.0)
			"syal":
				_syal(c + Vector2(-u * 0.05, -u * 0.12), u * 0.85, 0.0)
			"sepatu":
				_sepatu(c + Vector2(0, u * 0.40), u * 1.5)
			"pelangi":
				var warna := [Color("#ef4b4b"), Color("#f7922d"), Color("#f9d83a"), Color("#5cc15a"), Color("#3aa0e8"), Color("#7a5cd6")]
				for i in warna.size():
					draw_arc(c + Vector2(0, u * 0.30), u * 0.50 - float(i) * u * 0.065, PI, TAU, 40, warna[i], u * 0.07, true)
				draw_circle(c + Vector2(-u * 0.46, u * 0.28), u * 0.10, Color.WHITE)
				draw_circle(c + Vector2(u * 0.46, u * 0.28), u * 0.10, Color.WHITE)
			"musik":
				var wr := Color("#5a2f12")
				draw_circle(c + Vector2(-u * 0.16, u * 0.22), u * 0.13, wr)
				draw_circle(c + Vector2(u * 0.22, u * 0.14), u * 0.13, wr)
				draw_line(c + Vector2(-u * 0.05, u * 0.20), c + Vector2(-u * 0.05, -u * 0.30), wr, u * 0.055)
				draw_line(c + Vector2(u * 0.33, u * 0.12), c + Vector2(u * 0.33, -u * 0.38), wr, u * 0.055)
				draw_line(c + Vector2(-u * 0.05, -u * 0.30), c + Vector2(u * 0.33, -u * 0.38), wr, u * 0.12)
