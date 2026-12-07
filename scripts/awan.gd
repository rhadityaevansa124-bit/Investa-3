extends Control
# Lapisan awan untuk pindah halaman: awan datang menutup layar, lalu menyibak membuka layar.
# Pemakaian: await awan.tutup() ... ganti halaman ... await awan.buka()

var p := 0.0:
	set(v):
		p = v
		queue_redraw()
var gumpal: Array = []
var ukuran_bangun := Vector2.ZERO

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

func _bangun() -> void:
	gumpal.clear()
	ukuran_bangun = size
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261202
	var kolom := maxi(3, int(ceil(size.x / 135.0)))
	var baris := maxi(3, int(ceil(size.y / 105.0)))
	var pusat := size / 2.0
	var terjauh := maxf(pusat.length(), 1.0)
	for r in baris + 1:
		for k in kolom + 1:
			var pos := Vector2(
				size.x * float(k) / float(kolom) + rng.randf_range(-22.0, 22.0),
				size.y * float(r) / float(baris) + rng.randf_range(-18.0, 18.0))
			var dari_pusat := pos - pusat
			var arah := dari_pusat.normalized()
			if dari_pusat.length() < 60.0:
				arah = Vector2.from_angle(rng.randf() * TAU)
			gumpal.append({
				"pos": pos,
				"r": rng.randf_range(150.0, 190.0),
				"d": clampf(1.0 - dari_pusat.length() / terjauh, 0.0, 1.0),
				"arah": arah,
			})

func _draw() -> void:
	if p <= 0.0 or size.x < 10.0:
		return
	if size != ukuran_bangun:
		_bangun()
	var alpha := clampf((p - 0.9) / 0.1, 0.0, 1.0)
	if alpha > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.88, 0.95, 1.0, alpha))
	# lapis 0 = bayangan kebiruan, lapis 1 = awan putih
	for lapis in 2:
		for g in gumpal:
			var q := clampf((p - float(g["d"]) * 0.4) / 0.6, 0.0, 1.0)
			var e := q * q * (3.0 - 2.0 * q)
			if e <= 0.0:
				continue
			var gp: Vector2 = g["pos"]
			var ga: Vector2 = g["arah"]
			var c := gp + ga * (1.0 - e) * 1100.0
			var r := float(g["r"]) * (0.55 + 0.45 * e)
			if lapis == 0:
				_gumpal(c + Vector2(0, 14), r, Color(0.60, 0.78, 0.93))
			else:
				_gumpal(c, r, Color.WHITE)

func _gumpal(c: Vector2, r: float, warna: Color) -> void:
	draw_circle(c, r, warna)
	draw_circle(c + Vector2(-r * 0.72, r * 0.22), r * 0.62, warna)
	draw_circle(c + Vector2(r * 0.72, r * 0.28), r * 0.58, warna)
	draw_circle(c + Vector2(r * 0.12, -r * 0.55), r * 0.55, warna)

func tutup_instan() -> void:
	p = 1.0
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP

func tutup(lama: float = 0.75) -> void:
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	var t := create_tween()
	t.tween_property(self, "p", 1.0, lama)
	await t.finished

func buka(lama: float = 0.85) -> void:
	var t := create_tween()
	t.tween_property(self, "p", 0.0, lama)
	await t.finished
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
