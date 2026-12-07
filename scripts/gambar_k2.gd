extends RefCounted
# Gambar vektor (digambar dengan kode) untuk zona Kelas 2: lokomotif, gerbong, peti bintang,
# papan soal lebar, koin, kantong puluhan, balok angka, lapak pasar, barang dagangan, dan label harga.
# Semua kelas turunan Dasar. Dasar juga menyediakan seret-lepas (drag and drop) yang sama untuk semua benda:
#   bisa_seret : benda dapat diseret (sinyal diangkat, lalu dilepas bila diseret, atau diketuk bila hanya disentuh)
#   bisa_ketuk : benda hanya bisa diketuk (sinyal diketuk)
#   sumber     : benda adalah "persediaan"; menyentuhnya hanya memancarkan diangkat (zona membuat salinan)
# Posisi benda selalu dihitung dari PUSATNYA (pusat() dan taruh_pusat()), sehingga ukuran boleh berubah.

class Dasar extends Control:
	signal diangkat(item: Control)
	signal dilepas(item: Control)
	signal diketuk(item: Control)

	var huruf: Font
	var bisa_seret := false
	var bisa_ketuk := false
	var sumber := false
	var menyeret := false
	var skala_dasar := 1.0
	var _grab := Vector2.ZERO
	var _awal := Vector2.ZERO
	var _jauh := false
	var _tw_skala: Tween

	func _ready() -> void:
		pivot_offset = size / 2.0
		set_process(false)
		mouse_entered.connect(_masuk)
		mouse_exited.connect(_keluar)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			pivot_offset = size / 2.0

	# ---------- Seret dan lepas ----------

	func pusat() -> Vector2:
		return position + size / 2.0

	func taruh_pusat(p: Vector2) -> void:
		position = p - size / 2.0

	func skala_ke(nilai: float, lama: float = 0.12) -> void:
		if not is_inside_tree():
			scale = Vector2(nilai, nilai)
			return
		if _tw_skala != null and _tw_skala.is_valid():
			_tw_skala.kill()
		_tw_skala = create_tween()
		_tw_skala.tween_property(self, "scale", Vector2(nilai, nilai), lama).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	func _masuk() -> void:
		if (bisa_seret or bisa_ketuk or sumber) and not menyeret:
			skala_ke(skala_dasar * 1.06)

	func _keluar() -> void:
		if not menyeret:
			skala_ke(skala_dasar)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if sumber:
				diangkat.emit(self)
				accept_event()
			elif bisa_seret:
				mulai_seret(pusat())
				accept_event()
			elif bisa_ketuk:
				diketuk.emit(self)
				accept_event()

	# dari_pusat: titik pusat benda saat mulai diseret (untuk salinan baru, isi dengan pusat persediaan)
	func mulai_seret(dari_pusat: Vector2) -> void:
		var induk := get_parent() as Control
		if induk == null:
			return
		menyeret = true
		_jauh = false
		_awal = induk.get_local_mouse_position()
		_grab = _awal - dari_pusat
		skala_ke(maxf(skala_dasar, 1.0) * 1.08, 0.1)
		diangkat.emit(self)
		set_process(true)

	func _process(_delta: float) -> void:
		if not menyeret:
			set_process(false)
			return
		var induk := get_parent() as Control
		if induk == null:
			return
		var m := induk.get_local_mouse_position()
		if not _jauh and m.distance_to(_awal) > 10.0:
			_jauh = true
		if _jauh:
			taruh_pusat(m - _grab)

	func _input(event: InputEvent) -> void:
		if menyeret and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			selesai_seret()

	func selesai_seret() -> void:
		if not menyeret:
			return
		menyeret = false
		set_process(false)
		skala_ke(skala_dasar, 0.12)
		if _jauh:
			dilepas.emit(self)
		else:
			diketuk.emit(self)

	# ---------- Sprite (aset dari sheet desain: assets/ui/k2s/*.png) ----------
	# Bila file sprite belum ada, tiap kelas kembali ke gambar vektor lama.

	var _tx := {}

	func tekstur(nama: String) -> Texture2D:
		if _tx.has(nama):
			return _tx[nama]
		var path := "res://assets/ui/k2s/" + nama + ".png"
		var t: Texture2D = null
		if ResourceLoader.exists(path):
			t = load(path) as Texture2D
		_tx[nama] = t
		return t

	# Gambar tekstur muat di dalam area dengan rasio asli, rata bawah dan tengah. Mengembalikan kotak yang dipakai.
	func g_sprite(t: Texture2D, area: Rect2, warna: Color = Color.WHITE) -> Rect2:
		var k := minf(area.size.x / float(t.get_width()), area.size.y / float(t.get_height()))
		var ukuran := Vector2(float(t.get_width()), float(t.get_height())) * k
		var pos := Vector2(area.position.x + (area.size.x - ukuran.x) / 2.0, area.end.y - ukuran.y)
		draw_texture_rect(t, Rect2(pos, ukuran), false, warna)
		return Rect2(pos, ukuran)

	# ---------- Pembantu menggambar ----------

	func g_kotak(rect: Rect2, isi: Color, tepi: Color, tebal: int = 3, radius: int = 8) -> void:
		var s := StyleBoxFlat.new()
		s.bg_color = isi
		s.set_corner_radius_all(radius)
		if tebal > 0:
			s.set_border_width_all(tebal)
			s.border_color = tepi
		draw_style_box(s, rect)

	# cakram berisi dengan tepi halus (draw_circle tidak anti-alias)
	func g_lingkar(c: Vector2, r: float, warna: Color) -> void:
		draw_arc(c, r * 0.5, 0.0, TAU, 28, warna, r, true)

	func g_cincin(c: Vector2, r: float, warna: Color, tebal: float) -> void:
		draw_arc(c, r, 0.0, TAU, 36, warna, tebal, true)

	func g_poli(titik: PackedVector2Array, isi: Color, tepi: Color, tebal: float = 2.5) -> void:
		draw_colored_polygon(titik, isi)
		if tebal > 0.0:
			var garis := titik.duplicate()
			garis.append(titik[0])
			draw_polyline(garis, tepi, tebal, true)

	func g_elips(c: Vector2, rx: float, ry: float, isi: Color, tepi: Color = Color.TRANSPARENT, tebal: float = 0.0) -> void:
		var p := PackedVector2Array()
		for k in 32:
			var a := TAU * float(k) / 32.0
			p.append(c + Vector2(cos(a) * rx, sin(a) * ry))
		draw_colored_polygon(p, isi)
		if tebal > 0.0:
			p.append(p[0])
			draw_polyline(p, tepi, tebal, true)

	func g_titik_bintang(c: Vector2, jari: float) -> PackedVector2Array:
		var p := PackedVector2Array()
		for i in 10:
			var r := jari if i % 2 == 0 else jari * 0.46
			p.append(c + Vector2.from_angle(-PI / 2.0 + float(i) * PI / 5.0) * r)
		return p

	func g_bintang(c: Vector2, jari: float, isi: Color = Color("#ffd23a"), tepi: Color = Color("#c47f00")) -> void:
		g_poli(g_titik_bintang(c, jari), isi, tepi, maxf(1.5, jari * 0.13))
		g_lingkar(c + Vector2(-jari * 0.22, -jari * 0.16), jari * 0.12, Color(1, 1, 1, 0.75))

	# teks berpusat di titik c (angka Lilita One: tinggi sekitar 0.70 em)
	func g_teks(t: String, c: Vector2, ukuran: int, isi: Color, tepi: Color = Color.TRANSPARENT, tebal: int = 0) -> void:
		var f: Font = huruf if huruf != null else ThemeDB.fallback_font
		var lebar := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran).x
		var dasar := Vector2(c.x - lebar / 2.0, c.y + float(ukuran) * 0.35)
		if tebal > 0:
			draw_string_outline(f, dasar, t, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran, tebal, tepi)
		draw_string(f, dasar, t, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran, isi)

	# roda berjari-jari dengan hub merah; sudut menentukan putarannya
	func g_roda(c: Vector2, r: float, sudut: float) -> void:
		g_lingkar(c, r, Color("#2b2631"))
		g_lingkar(c, r * 0.74, Color("#8f8a96"))
		g_lingkar(c, r * 0.64, Color("#3b3542"))
		for k in 6:
			var a := sudut + TAU * float(k) / 6.0
			draw_line(c, c + Vector2(cos(a), sin(a)) * r * 0.68, Color("#cfcad6"), maxf(1.5, r * 0.10), true)
		g_lingkar(c, r * 0.32, Color("#d9483b"))
		g_lingkar(c + Vector2(-r * 0.09, -r * 0.09), r * 0.10, Color(1, 1, 1, 0.65))

	func g_gari_putus(a: Vector2, b: Vector2, warna: Color, tebal: float) -> void:
		draw_dashed_line(a, b, warna, tebal, 9.0, true, true)

	func g_kotak_putus(r: Rect2, warna: Color, tebal: float) -> void:
		var p1 := r.position
		var p2 := Vector2(r.end.x, r.position.y)
		var p3 := r.end
		var p4 := Vector2(r.position.x, r.end.y)
		g_gari_putus(p1, p2, warna, tebal)
		g_gari_putus(p2, p3, warna, tebal)
		g_gari_putus(p3, p4, warna, tebal)
		g_gari_putus(p4, p1, warna, tebal)


# ---------- Peti kayu berisi bintang ----------

class Peti extends Dasar:
	var isi := 2

	# Peti sprite: isi 2 dan 3 memakai gambar desain apa adanya; jumlah lain memakai peti kosong + bintang gambar.
	func _gambar_sprite() -> bool:
		if isi == 2 or isi == 3:
			var tb := tekstur("peti%d" % isi)
			if tb != null:
				g_sprite(tb, Rect2(Vector2.ZERO, size))
				return true
		var tk := tekstur("peti_kosong")
		var ts := tekstur("bintang")
		if tk == null:
			return false
		var r := g_sprite(tk, Rect2(Vector2.ZERO, size))
		var k := r.size.x / float(tk.get_width())
		var panel := Rect2(r.position + Vector2(24.0, 46.0) * k, Vector2(82.0, 52.0) * k)
		var kolom := isi if isi <= 3 else int(ceil(float(isi) / 2.0))
		kolom = maxi(kolom, 1)
		var baris := int(ceil(float(isi) / float(kolom)))
		var sel_w := panel.size.x / float(kolom)
		var sel_h := panel.size.y / float(baris)
		var sisi := minf(sel_w * 1.12, sel_h * 1.02)
		for n in isi:
			var rr := int(floor(float(n) / float(kolom)))
			var cc := n % kolom
			var di_baris := mini(kolom, isi - rr * kolom)
			var geser := float(kolom - di_baris) * sel_w / 2.0
			var pusat_b := Vector2(panel.position.x + geser + (float(cc) + 0.5) * sel_w, panel.position.y + (float(rr) + 0.5) * sel_h)
			if ts != null:
				draw_texture_rect(ts, Rect2(pusat_b - Vector2(sisi, sisi) / 2.0, Vector2(sisi, sisi)), false)
			else:
				g_bintang(pusat_b, sisi * 0.5)
		return true

	func _draw() -> void:
		if _gambar_sprite():
			return
		var w := size.x
		var h := size.y
		var t := h * 0.18
		var gelap := Color("#6b3f17")
		# bayangan di tanah
		g_kotak(Rect2(6.0, h - 5.0, w - 12.0, 10.0), Color(0, 0, 0, 0.20), Color.TRANSPARENT, 0, 5)
		# tutup (bidang atas)
		g_poli(PackedVector2Array([Vector2(w * 0.07, 2.0), Vector2(w * 0.93, 2.0), Vector2(w, t), Vector2(0.0, t)]), Color("#e8b472"), gelap, 3.0)
		# muka depan
		g_kotak(Rect2(0.0, t, w, h - t), Color("#c98a45"), gelap, 3, 5)
		# tiang sudut
		var tiang := w * 0.085
		g_kotak(Rect2(3.0, t + 3.0, tiang, h - t - 6.0), Color("#a8692b"), Color.TRANSPARENT, 0, 3)
		g_kotak(Rect2(w - 3.0 - tiang, t + 3.0, tiang, h - t - 6.0), Color("#a8692b"), Color.TRANSPARENT, 0, 3)
		# panel dalam yang gelap tempat bintang bersinar
		var panel := Rect2(w * 0.15, t + (h - t) * 0.15, w * 0.70, (h - t) * 0.70)
		g_kotak(panel, Color("#7a4821"), Color("#4a270d"), 3, 5)
		draw_rect(Rect2(panel.position.x + 3.0, panel.position.y + 3.0, panel.size.x - 6.0, 5.0), Color(0, 0, 0, 0.25))
		# paku sudut
		for pk in [Vector2(w * 0.045, t + 9.0), Vector2(w * 0.955, t + 9.0), Vector2(w * 0.045, h - 9.0), Vector2(w * 0.955, h - 9.0)]:
			g_lingkar(pk, 3.6, Color("#5a2f12"))
			g_lingkar(pk + Vector2(-0.8, -0.8), 1.6, Color("#f0cf94"))
		# bintang: satu baris bila sedikit, dua baris bila banyak
		var kolom := isi if isi <= 3 else int(ceil(float(isi) / 2.0))
		kolom = maxi(kolom, 1)
		var baris := int(ceil(float(isi) / float(kolom)))
		var sel_w := panel.size.x / float(kolom)
		var sel_h := panel.size.y / float(baris)
		var jari := minf(sel_w, sel_h) * 0.47
		for k in isi:
			var r := int(floor(float(k) / float(kolom)))
			var c := k % kolom
			var di_baris := mini(kolom, isi - r * kolom)
			var geser := float(kolom - di_baris) * sel_w / 2.0
			var pusat_b := Vector2(panel.position.x + geser + (float(c) + 0.5) * sel_w, panel.position.y + (float(r) + 0.5) * sel_h)
			g_lingkar(pusat_b, jari * 1.25, Color(1, 0.85, 0.2, 0.22))
			g_bintang(pusat_b, jari)


# ---------- Gerbong ----------

class Gerbong extends Dasar:
	var jenis := "tertutup"        # "tertutup" = gerbong penumpang (pilih jawaban), "datar" = gerbong muatan (tempat peti)
	var tulisan := "":
		set(v):
			tulisan = v
			queue_redraw()
	var nomor := 0
	var terisi := false:
		set(v):
			terisi = v
			queue_redraw()
	var sorot := false:
		set(v):
			sorot = v
			queue_redraw()
	var badan := Color("#f7c33b"):
		set(v):
			badan = v
			queue_redraw()
	var putar := 0.0:
		set(v):
			putar = v
			queue_redraw()

	func _titik_potong(t: String) -> int:
		var tengah := int(float(t.length()) / 2.0)
		var terbaik := -1
		for i in t.length():
			if t[i] == " " and (terbaik == -1 or absi(i - tengah) < absi(terbaik - tengah)):
				terbaik = i
		return terbaik

	# Gerbong sprite. Sprite penumpang 168 x 177; sprite muatan 152 x 162 (versi tanpa slot 152 x 100).
	func _gambar_sprite() -> bool:
		if jenis == "datar":
			var tk := tekstur("gerbong_kosong")
			var td := tekstur("gerbong_datar")
			if tk == null or td == null:
				return false
			var s := minf(size.x / float(tk.get_width()), size.y / float(tk.get_height()))
			var lebar := float(tk.get_width()) * s
			var x0 := (size.x - lebar) / 2.0
			if terisi:
				var th := float(td.get_height()) * s
				draw_texture_rect(td, Rect2(x0, size.y - th, lebar, th), false)
			else:
				var tt := float(tk.get_height()) * s
				var y0 := size.y - tt
				draw_texture_rect(tk, Rect2(x0, y0, lebar, tt), false)
				if sorot:
					g_kotak(Rect2(x0 + 6.0 * s, y0 + 4.0 * s, 140.0 * s, 56.0 * s), Color(1.0, 0.9, 0.3, 0.50), Color(1.0, 0.82, 0.1, 0.9), 3, 10)
			return true
		var tg := tekstur("gerbong")
		if tg == null:
			return false
		var s2 := minf(size.x / float(tg.get_width()), size.y / float(tg.get_height()))
		var lebar2 := float(tg.get_width()) * s2
		var tinggi2 := float(tg.get_height()) * s2
		var x1 := (size.x - lebar2) / 2.0
		var y1 := size.y - tinggi2
		var warna := Color.WHITE
		if badan != Color("#f7c33b"):
			warna = Color(0.74, 1.0, 0.70)
		draw_texture_rect(tg, Rect2(x1, y1, lebar2, tinggi2), false, warna)
		if tulisan != "":
			var c := Vector2(x1 + 82.0 * s2, y1 + 68.0 * s2)
			var skala_t := clampf(s2 / 0.95, 0.5, 1.0)
			var warna_t := Color("#5a2f12")
			var tepi_t := Color("#e8f7fc")
			if tulisan.length() <= 9:
				var u := 38 if tulisan.length() <= 3 else (30 if tulisan.length() <= 6 else 24)
				g_teks(tulisan, c, int(float(u) * skala_t), warna_t, tepi_t, 5)
			else:
				var p := _titik_potong(tulisan)
				var u2 := int(18.0 * skala_t)
				if p == -1:
					g_teks(tulisan, c, u2, warna_t, tepi_t, 4)
				else:
					g_teks(tulisan.substr(0, p).strip_edges(), c + Vector2(0.0, -11.0 * skala_t), u2, warna_t, tepi_t, 4)
					g_teks(tulisan.substr(p).strip_edges(), c + Vector2(0.0, 11.0 * skala_t), u2, warna_t, tepi_t, 4)
		return true

	# Tinggi permukaan tempat peti diletakkan (koordinat lokal)
	func y_dek() -> float:
		if jenis == "datar":
			var tk := tekstur("gerbong_kosong")
			if tk != null:
				var s := minf(size.x / float(tk.get_width()), size.y / float(tk.get_height()))
				return size.y - 98.0 * s
		return 118.0

	func _draw() -> void:
		if _gambar_sprite():
			return
		var w := size.x
		# kopling antar gerbong
		g_kotak(Rect2(-9.0, 128.0, 13.0, 8.0), Color("#4a4452"), Color("#2a2530"), 1, 2)
		g_kotak(Rect2(w - 4.0, 128.0, 13.0, 8.0), Color("#4a4452"), Color("#2a2530"), 1, 2)
		if jenis == "datar":
			_gambar_datar(w)
		else:
			_gambar_tertutup(w)
		g_roda(Vector2(w * 0.27, 150.0), 16.0, putar)
		g_roda(Vector2(w * 0.73, 150.0), 16.0, putar)

	func _gambar_tertutup(w: float) -> void:
		# bagian bawah biru dengan garis kuning
		g_kotak(Rect2(0.0, 104.0, w, 40.0), Color("#2f67b8"), Color("#1d3f7a"), 3, 6)
		draw_rect(Rect2(3.0, 104.0, w - 6.0, 6.0), Color("#f7c33b"))
		draw_rect(Rect2(10.0, 118.0, 4.0, 4.0), Color("#c97a2c"))
		draw_rect(Rect2(w - 22.0, 126.0, 5.0, 4.0), Color("#c97a2c"))
		# badan
		g_kotak(Rect2(0.0, 24.0, w, 82.0), badan, Color("#a8661c"), 3, 6)
		# jendela dengan bingkai emas
		var jendela := Rect2(w * 0.09, 38.0, w * 0.82, 54.0)
		g_kotak(jendela.grow(4.0), Color("#e9a21c"), Color("#a8661c"), 2, 8)
		g_kotak(jendela, Color("#a9e1f2"), Color("#6a8fa3"), 2, 5)
		draw_line(jendela.position + Vector2(jendela.size.x * 0.5, 3.0), jendela.position + Vector2(jendela.size.x * 0.5, jendela.size.y - 3.0), Color("#e9a21c"), 3.0, true)
		draw_line(jendela.position + Vector2(10.0, jendela.size.y - 6.0), jendela.position + Vector2(26.0, 8.0), Color(1, 1, 1, 0.55), 4.0, true)
		# atap merah
		g_kotak(Rect2(-7.0, 0.0, w + 14.0, 28.0), Color("#e0453a"), Color("#8e2a22"), 3, 11)
		g_kotak(Rect2(6.0, 5.0, w - 12.0, 6.0), Color(1, 1, 1, 0.28), Color.TRANSPARENT, 0, 3)
		# tulisan jawaban di jendela
		if tulisan != "":
			var warna_t := Color("#5a2f12")
			var tepi_t := Color("#e8f7fc")
			var c := jendela.get_center()
			if tulisan.length() <= 9:
				var u := 40 if tulisan.length() <= 3 else (32 if tulisan.length() <= 6 else 26)
				g_teks(tulisan, c, u, warna_t, tepi_t, 5)
			else:
				var p := _titik_potong(tulisan)
				if p == -1:
					g_teks(tulisan, c, 20, warna_t, tepi_t, 4)
				else:
					g_teks(tulisan.substr(0, p).strip_edges(), c + Vector2(0.0, -12.0), 20, warna_t, tepi_t, 4)
					g_teks(tulisan.substr(p).strip_edges(), c + Vector2(0.0, 12.0), 20, warna_t, tepi_t, 4)
		# sasis
		g_kotak(Rect2(6.0, 142.0, w - 12.0, 8.0), Color("#3a3340"), Color("#241f29"), 1, 3)

	func _gambar_datar(w: float) -> void:
		var slot := Rect2(w * 0.05, 4.0, w * 0.90, 104.0)
		if not terisi:
			if sorot:
				g_kotak(slot, Color(1, 0.9, 0.3, 0.30), Color.TRANSPARENT, 0, 12)
			g_kotak_putus(slot, Color(0.25, 0.15, 0.05, 0.55), 5.0)
			g_kotak_putus(slot, Color("#ffd23a") if sorot else Color(1, 1, 1, 0.92), 3.0)
			g_bintang(slot.get_center(), 24.0, Color(1, 1, 1, 0.38), Color(1, 1, 1, 0.55))
		# alas gerbong
		g_kotak(Rect2(0.0, 112.0, w, 24.0), Color("#f7c33b"), Color("#a8661c"), 3, 6)
		g_kotak(Rect2(-4.0, 108.0, w + 8.0, 12.0), Color("#e0453a"), Color("#8e2a22"), 3, 5)
		g_kotak(Rect2(8.0, 136.0, w - 16.0, 14.0), Color("#2f67b8"), Color("#1d3f7a"), 3, 4)
		# nomor gerbong
		if nomor > 0:
			g_lingkar(Vector2(w / 2.0, 126.0), 10.0, Color("#8e2a22"))
			g_lingkar(Vector2(w / 2.0, 126.0), 8.0, Color("#fff6dc"))
			g_teks(str(nomor), Vector2(w / 2.0, 126.0), 13, Color("#5a2f12"))


# ---------- Lokomotif ----------

class Lokomotif extends Dasar:
	var putar := 0.0:
		set(v):
			putar = v
			queue_redraw()

	# Titik keluar uap (puncak cerobong), koordinat lokal. Pada sprite cerobong berada di x = 121 dari 364.
	func cerobong_lokal() -> Vector2:
		var tl := tekstur("loko")
		if tl != null:
			var k := minf(size.x / float(tl.get_width()), size.y / float(tl.get_height()))
			var ukuran := Vector2(float(tl.get_width()), float(tl.get_height())) * k
			return Vector2((size.x - ukuran.x) / 2.0 + 121.0 * k, size.y - ukuran.y - 2.0)
		return Vector2(75.0, 8.0)

	func _draw() -> void:
		var tl := tekstur("loko")
		if tl != null:
			g_sprite(tl, Rect2(Vector2.ZERO, size))
			return
		var biru := Color("#2d63b8")
		var biru_tua := Color("#173f86")
		var emas := Color("#f4b82b")
		var emas_tua := Color("#a8661c")
		var merah := Color("#e0453a")
		var merah_tua := Color("#8e2a22")
		# cerobong asap
		g_kotak(Rect2(58.0, 34.0, 34.0, 66.0), biru, biru_tua, 3, 4)
		g_kotak(Rect2(42.0, 12.0, 66.0, 20.0), Color("#3f78d6"), biru_tua, 3, 8)
		g_kotak(Rect2(52.0, 16.0, 40.0, 4.0), Color(1, 1, 1, 0.35), Color.TRANSPARENT, 0, 2)
		# kubah emas
		g_kotak(Rect2(112.0, 64.0, 12.0, 12.0), emas, emas_tua, 2, 3)
		g_elips(Vector2(118.0, 90.0), 17.0, 20.0, emas, emas_tua, 3.0)
		# ketel
		g_kotak(Rect2(26.0, 96.0, 156.0, 82.0), biru, biru_tua, 4, 30)
		g_kotak(Rect2(50.0, 106.0, 120.0, 8.0), Color(1, 1, 1, 0.20), Color.TRANSPARENT, 0, 4)
		for bx in [96.0, 146.0]:
			g_kotak(Rect2(bx, 97.0, 11.0, 80.0), emas, emas_tua, 2, 2)
		# kabin dengan atap merah dan jendela
		g_kotak(Rect2(150.0, 74.0, 98.0, 104.0), biru, biru_tua, 4, 8)
		g_kotak(Rect2(140.0, 48.0, 118.0, 30.0), merah, merah_tua, 4, 12)
		g_kotak(Rect2(152.0, 54.0, 94.0, 7.0), Color(1, 1, 1, 0.30), Color.TRANSPARENT, 0, 3)
		g_kotak(Rect2(168.0, 90.0, 62.0, 56.0), Color("#e9a21c"), emas_tua, 3, 8)
		g_kotak(Rect2(174.0, 96.0, 50.0, 44.0), Color("#a9e1f2"), Color("#6a8fa3"), 2, 5)
		draw_line(Vector2(182.0, 134.0), Vector2(194.0, 102.0), Color(1, 1, 1, 0.6), 4.0, true)
		# pijakan merah di bawah badan
		g_kotak(Rect2(14.0, 176.0, 236.0, 14.0), merah, merah_tua, 3, 5)
		# penyapu rel di depan
		g_poli(PackedVector2Array([Vector2(0.0, 218.0), Vector2(30.0, 184.0), Vector2(62.0, 184.0), Vector2(62.0, 218.0)]), Color("#3a62b0"), biru_tua, 3.0)
		for sx in [12.0, 26.0, 40.0]:
			draw_line(Vector2(sx, 214.0), Vector2(sx + 18.0, 190.0), emas, 4.0, true)
		# wajah depan emas
		g_elips(Vector2(32.0, 138.0), 24.0, 44.0, emas, emas_tua, 4.0)
		g_elips(Vector2(32.0, 138.0), 15.0, 30.0, Color("#ffd75e"))
		g_elips(Vector2(28.0, 124.0), 6.0, 10.0, Color(1, 1, 1, 0.55))
		# roda dan batang penghubung
		var h1 := Vector2(70.0, 208.0)
		var h2 := Vector2(126.0, 208.0)
		var h3 := Vector2(196.0, 196.0)
		g_roda(h1, 23.0, putar)
		g_roda(h2, 23.0, putar)
		g_roda(h3, 36.0, putar)
		var pen := Vector2(cos(putar), sin(putar)) * 9.0
		draw_line(h1 + pen, h2 + pen, Color("#4a4452"), 9.0, true)
		draw_line(h2 + pen, h3 + pen, Color("#4a4452"), 9.0, true)
		draw_line(h1 + pen, h2 + pen, Color("#d3d7de"), 5.0, true)
		draw_line(h2 + pen, h3 + pen, Color("#d3d7de"), 5.0, true)
		for hub in [h1, h2, h3]:
			g_lingkar(hub + pen, 5.0, Color("#d9483b"))


# ---------- Papan soal lebar (kayu, bagian tengah krem, tiang, rumput) ----------

class PapanLebar extends Dasar:
	func _draw() -> void:
		var w := size.x
		var cx := w / 2.0
		var coklat_tua := Color("#5a2f12")
		var tx := tekstur("papan_soal")
		# tiang
		var tiang := Rect2(cx - 17.0, 190.0, 34.0, size.y - 190.0 - 14.0)
		g_kotak(tiang, Color("#cf8a48"), coklat_tua, 4, 3)
		draw_rect(Rect2(tiang.position.x + 8.0, tiang.position.y, 5.0, tiang.size.y), Color(1, 1, 1, 0.18))
		var kertas := Rect2(Vector2(24.0, 42.0), Vector2(w - 48.0, 154.0))
		if tx != null:
			# papan dari sheet desain (bagian krem kosong; angka digambar oleh IsiPapan). Pusat krem sejajar y = 119.
			var lebar_p := w - 12.0
			var tinggi_p := lebar_p * float(tx.get_height()) / float(tx.get_width())
			draw_texture_rect(tx, Rect2(6.0, 22.0, lebar_p, tinggi_p), false)
		else:
			# tutup kecil di atas papan
			g_kotak(Rect2(cx - 32.0, 3.0, 64.0, 32.0), Color("#cf8a48"), coklat_tua, 4, 6)
			g_kotak(Rect2(cx - 24.0, 8.0, 48.0, 6.0), Color(1, 1, 1, 0.25), Color.TRANSPARENT, 0, 3)
			# bingkai kayu
			var muka := Rect2(6.0, 24.0, w - 12.0, 190.0)
			g_kotak(muka, Color("#e09a48"), coklat_tua, 5, 20)
			g_kotak(Rect2(muka.position.x + 8.0, muka.position.y + 6.0, muka.size.x - 16.0, 22.0), Color(1, 1, 1, 0.18), Color.TRANSPARENT, 0, 10)
			# bagian tengah krem
			kertas = Rect2(muka.position + Vector2(18.0, 18.0), muka.size - Vector2(36.0, 36.0))
			g_kotak(kertas, Color("#fbe9c6"), Color("#b9772f"), 3, 12)
			draw_line(kertas.position + Vector2(10.0, 5.0), kertas.position + Vector2(kertas.size.x - 10.0, 5.0), Color(0.5, 0.3, 0.1, 0.18), 3.0, true)
			# paku di empat sudut
			for pk in [Vector2(14.0, 14.0), Vector2(kertas.size.x - 14.0, 14.0), Vector2(14.0, kertas.size.y - 14.0), Vector2(kertas.size.x - 14.0, kertas.size.y - 14.0)]:
				var p: Vector2 = kertas.position + pk
				g_lingkar(p + Vector2(0.0, 1.5), 6.5, Color(0.2, 0.1, 0.0, 0.35))
				g_lingkar(p, 6.0, Color("#8a8a96"))
				g_lingkar(p + Vector2(-1.5, -1.5), 2.2, Color("#d9d9e6"))
		# percikan kuning di pojok kanan atas
		for sudut in [-72.0, -45.0, -18.0]:
			var arah := Vector2.from_angle(deg_to_rad(sudut))
			var mulai := Vector2(w - 26.0, 40.0) + arah * 12.0
			var akhir := Vector2(w - 26.0, 40.0) + arah * 34.0
			draw_line(mulai, akhir, Color("#b8860b"), 11.0, true)
			draw_line(mulai, akhir, Color("#ffd23a"), 7.0, true)
		# gundukan rumput di dasar tiang
		var dasar := Vector2(cx, size.y - 14.0)
		g_elips(dasar, 72.0, 15.0, Color("#46aa38"), Color("#1f6a22"), 3.0)
		for i in 11:
			var f := float(i) / 10.0
			var bx := lerpf(-58.0, 58.0, f)
			var tinggi := 20.0 + float((i * 7) % 9)
			var sudut_b := (f - 0.5) * 0.9
			var pangkal := dasar + Vector2(bx, -2.0)
			var ujung := pangkal + Vector2(sin(sudut_b) * tinggi, -cos(sudut_b) * tinggi)
			draw_line(pangkal, ujung, Color("#2f9a2d") if i % 2 == 0 else Color("#62cc43"), 6.0, true)


# ---------- Koin satuan (1) ----------

class Koin extends Dasar:
	var nilai := 1

	func _draw() -> void:
		var tk := tekstur("koin")
		if tk != null and nilai == 1:
			g_elips(Vector2(size.x / 2.0, size.y - 2.0), size.x * 0.34, 4.0, Color(0, 0, 0, 0.20))
			g_sprite(tk, Rect2(Vector2.ZERO, size - Vector2(0.0, 3.0)))
			return
		var c := size / 2.0
		var r := minf(size.x, size.y) / 2.0 - 2.0
		g_lingkar(c + Vector2(0.0, 2.0), r, Color(0, 0, 0, 0.22))
		g_lingkar(c, r, Color("#a8660a"))
		g_lingkar(c, r - 3.0, Color("#ffc928"))
		g_cincin(c, r - 8.0, Color("#e29a0d"), 2.0)
		g_lingkar(c, r - 9.0, Color("#ffdc54"))
		draw_arc(c, r - 5.0, deg_to_rad(200.0), deg_to_rad(260.0), 10, Color(1, 1, 1, 0.8), 3.0, true)
		g_teks(str(nilai), c + Vector2(0.0, 1.0), int(r * 1.05), Color("#8a4f06"), Color("#fff1a8"), 4)


# ---------- Kantong puluhan (10) ----------

class Kantong extends Dasar:
	var nilai := 10

	func _draw() -> void:
		var tk := tekstur("kantong")
		if tk != null and nilai == 10:
			g_elips(Vector2(size.x / 2.0, size.y - 3.0), size.x * 0.36, 4.0, Color(0, 0, 0, 0.20))
			g_sprite(tk, Rect2(Vector2.ZERO, size - Vector2(0.0, 4.0)))
			return
		var w := size.x
		var h := size.y
		var hijau := Color("#5fb85a")
		var hijau_tua := Color("#2a7433")
		# bayangan
		g_elips(Vector2(w / 2.0, h - 4.0), w * 0.42, 6.0, Color(0, 0, 0, 0.20))
		# leher dan ujung kantong
		g_poli(PackedVector2Array([Vector2(w * 0.34, h * 0.30), Vector2(w * 0.66, h * 0.30), Vector2(w * 0.80, h * 0.10), Vector2(w * 0.60, h * 0.20), Vector2(w * 0.50, h * 0.04), Vector2(w * 0.40, h * 0.20), Vector2(w * 0.20, h * 0.10)]), hijau, hijau_tua, 3.0)
		# badan kantong
		g_elips(Vector2(w / 2.0, h * 0.64), w * 0.47, h * 0.34, hijau, hijau_tua, 3.5)
		g_elips(Vector2(w * 0.34, h * 0.52), w * 0.10, h * 0.10, Color(1, 1, 1, 0.30))
		# tali pengikat
		g_kotak(Rect2(w * 0.28, h * 0.27, w * 0.44, h * 0.09), Color("#e0453a"), Color("#8e2a22"), 2, 4)
		# angka
		g_teks(str(nilai), Vector2(w / 2.0, h * 0.64), int(h * 0.36), Color.WHITE, Color("#1f5a27"), 6)


# ---------- Kartu bilangan dengan balok ratusan, puluhan, satuan ----------

class BalokAngka extends Dasar:
	var angka := 0

	func _draw() -> void:
		var w := size.x
		var h := size.y
		g_kotak(Rect2(0.0, 5.0, w, h - 5.0), Color(0, 0, 0, 0.16), Color.TRANSPARENT, 0, 16)
		g_kotak(Rect2(0.0, 0.0, w, h - 6.0), Color("#fff6dc"), Color("#9a6339"), 4, 16)
		var r := int(floor(float(angka) / 100.0))
		var p := int(floor(float(angka % 100) / 10.0))
		var s := angka % 10
		var biru := Color("#3f86d9")
		var hijau := Color("#46b04a")
		var oranye := Color("#f2992e")
		# ratusan: kotak besar, dua kolom
		for k in r:
			var bx := 12.0 + float(k % 2) * 29.0
			var by := 12.0 + floorf(float(k) / 2.0) * 29.0
			g_kotak(Rect2(bx, by, 26.0, 26.0), biru, biru.darkened(0.4), 2, 3)
			draw_line(Vector2(bx + 8.0, by + 2.0), Vector2(bx + 8.0, by + 24.0), Color(1, 1, 1, 0.25), 1.5)
			draw_line(Vector2(bx + 18.0, by + 2.0), Vector2(bx + 18.0, by + 24.0), Color(1, 1, 1, 0.25), 1.5)
		# puluhan: batang panjang bertumpuk
		for k in p:
			g_kotak(Rect2(76.0, 12.0 + float(k) * 8.0, 44.0, 6.0), hijau, hijau.darkened(0.4), 1, 2)
		# satuan: kubus kecil tiga kolom
		for k in s:
			var cx := 130.0 + float(k % 3) * 13.0
			var cy := 14.0 + floorf(float(k) / 3.0) * 13.0
			g_kotak(Rect2(cx, cy, 10.0, 10.0), oranye, oranye.darkened(0.4), 1, 2)
		# pemisah dan angka
		draw_line(Vector2(14.0, 94.0), Vector2(w - 14.0, 94.0), Color(0.6, 0.4, 0.2, 0.35), 2.0, true)
		g_teks(str(angka), Vector2(w / 2.0, 120.0), 44, Color("#6b3a1a"), Color("#fff6dc"), 6)


# ---------- Alas kayu serbaguna (nampan, dompet, papan angka) ----------

class Alas extends Dasar:
	var warna_isi := Color("#8a5a34"):
		set(v):
			warna_isi = v
			queue_redraw()
	var warna_tepi := Color("#4a2712")
	var radius := 18
	var judul := "":
		set(v):
			judul = v
			queue_redraw()

	func _draw() -> void:
		g_kotak(Rect2(0.0, 4.0, size.x, size.y - 2.0), Color(0, 0, 0, 0.18), Color.TRANSPARENT, 0, radius)
		g_kotak(Rect2(0.0, 0.0, size.x, size.y - 2.0), warna_isi, warna_tepi, 4, radius)
		g_kotak(Rect2(8.0, 7.0, size.x - 16.0, 8.0), Color(1, 1, 1, 0.16), Color.TRANSPARENT, 0, 4)
		if judul != "":
			g_teks(judul, Vector2(size.x / 2.0, 17.0), 17, Color.WHITE, warna_tepi, 5)


# Nampan uang: bingkai kayu dengan alas kain hijau
class Nampan extends Dasar:
	var sorot := false:
		set(v):
			sorot = v
			queue_redraw()

	func _draw() -> void:
		g_kotak(Rect2(0.0, 5.0, size.x, size.y - 3.0), Color(0, 0, 0, 0.18), Color.TRANSPARENT, 0, 20)
		g_kotak(Rect2(0.0, 0.0, size.x, size.y - 2.0), Color("#b97636"), Color("#5a2f12"), 5, 20)
		# alas hijau disisakan pita kayu di bawahnya khusus untuk tulisan, supaya tulisan tidak menimpa uang atau garis tepi
		var dalam := Rect2(12.0, 10.0, size.x - 24.0, size.y - 38.0)
		g_kotak(dalam, Color("#3f9a5a") if not sorot else Color("#58b873"), Color("#25693b"), 3, 12)
		draw_rect(Rect2(dalam.position.x + 6.0, dalam.position.y + 4.0, dalam.size.x - 12.0, 5.0), Color(0, 0, 0, 0.16))
		g_teks("NAMPAN UANG", Vector2(size.x / 2.0, size.y - 16.0), 15, Color(1, 0.95, 0.82), Color("#5a2f12"), 4)


# ---------- Rak bilangan: tempat meletakkan kartu berurutan ----------

class Rak extends Dasar:
	var slot: Array = []      # daftar Rect2 (koordinat lokal)
	var sorot_ke := -1:
		set(v):
			sorot_ke = v
			queue_redraw()

	func _draw() -> void:
		g_kotak(Rect2(0.0, 6.0, size.x, size.y - 4.0), Color(0, 0, 0, 0.18), Color.TRANSPARENT, 0, 20)
		g_kotak(Rect2(0.0, 0.0, size.x, size.y - 2.0), Color("#d99a54"), Color("#5a2f12"), 5, 20)
		g_kotak(Rect2(10.0, 10.0, size.x - 20.0, size.y - 22.0), Color("#b97636"), Color("#7a4a1c"), 3, 14)
		for i in slot.size():
			var r: Rect2 = slot[i]
			if i == sorot_ke:
				g_kotak(r, Color(1, 0.9, 0.3, 0.30), Color.TRANSPARENT, 0, 12)
			else:
				g_kotak(r, Color(1, 1, 1, 0.12), Color.TRANSPARENT, 0, 12)
			g_kotak_putus(r, Color("#ffe7b0") if i != sorot_ke else Color("#ffd23a"), 3.0)
			var lencana := r.position + Vector2(18.0, 18.0)
			g_lingkar(lencana, 15.0, Color("#5a2f12"))
			g_lingkar(lencana, 12.5, Color("#fff6dc"))
			g_teks(str(i + 1), lencana, 18, Color("#5a2f12"))


# ---------- Lapak pasar (atap bergaris, meja kayu) ----------

class Lapak extends Dasar:
	func _draw() -> void:
		var w := size.x
		var kayu_tua := Color("#6b3f17")
		# dinding belakang
		g_kotak(Rect2(26.0, 52.0, w - 52.0, 196.0), Color("#f6dfaa"), Color("#9a6339"), 3, 6)
		for i in range(1, 8):
			var gx := 26.0 + float(i) * (w - 52.0) / 8.0
			draw_line(Vector2(gx, 58.0), Vector2(gx, 244.0), Color(0.6, 0.4, 0.2, 0.22), 2.0)
		# tiang
		g_kotak(Rect2(2.0, 20.0, 24.0, 250.0), Color("#c98a45"), kayu_tua, 3, 4)
		g_kotak(Rect2(w - 26.0, 20.0, 24.0, 250.0), Color("#c98a45"), kayu_tua, 3, 4)
		# meja
		g_kotak(Rect2(0.0, 240.0, w, 26.0), Color("#d99a54"), kayu_tua, 4, 6)
		g_kotak(Rect2(10.0, 266.0, w - 20.0, 34.0), Color("#b97636"), kayu_tua, 4, 4)
		g_kotak(Rect2(20.0, 273.0, w - 40.0, 6.0), Color(1, 1, 1, 0.16), Color.TRANSPARENT, 0, 3)
		# atap bergaris dengan tepi bergelombang
		var jumlah := 8
		var lebar_g := w / float(jumlah)
		draw_rect(Rect2(-3.0, 4.0, w + 6.0, 46.0), Color("#8e2a22"))
		for i in jumlah:
			g_lingkar(Vector2(float(i) * lebar_g + lebar_g / 2.0, 48.0), lebar_g / 2.0 + 3.0, Color("#8e2a22"))
		for i in jumlah:
			var warna := Color("#e0453a") if i % 2 == 0 else Color("#fff3d6")
			draw_rect(Rect2(float(i) * lebar_g, 7.0, lebar_g, 41.0), warna)
			g_lingkar(Vector2(float(i) * lebar_g + lebar_g / 2.0, 48.0), lebar_g / 2.0, warna)
		draw_rect(Rect2(0.0, 10.0, w, 5.0), Color(1, 1, 1, 0.25))


# ---------- Barang dagangan ----------

class Barang extends Dasar:
	var jenis := "buku"

	# Sprite barang: buku, tas, mainan (mobil), apel, pisang. Jeruk tetap vektor.
	func _tekstur_barang() -> Texture2D:
		match jenis:
			"buku":
				return tekstur("buku")
			"tas":
				return tekstur("tas")
			"boneka":
				return tekstur("mobil")
			"apel":
				return tekstur("apel")
			"pisang":
				return tekstur("pisang")
		return null

	func _draw() -> void:
		g_elips(Vector2(55.0, 104.0), 38.0, 6.0, Color(0, 0, 0, 0.20))
		var tb := _tekstur_barang()
		if tb != null:
			g_sprite(tb, Rect2(Vector2(4.0, 0.0), size - Vector2(8.0, 6.0)))
			return
		match jenis:
			"buku":
				_buku()
			"tas":
				_tas()
			"boneka":
				_boneka()
			"jeruk":
				_buah(Color("#f59a23"), Color("#b5620d"))
			_:
				_buah(Color("#e0453a"), Color("#8e2a22"))

	func _buku() -> void:
		g_kotak(Rect2(94.0, 18.0, 10.0, 80.0), Color("#fff6dc"), Color("#9a6339"), 2, 3)
		g_kotak(Rect2(12.0, 12.0, 86.0, 88.0), Color("#3b82d6"), Color("#1d4a8c"), 3, 6)
		g_kotak(Rect2(12.0, 12.0, 14.0, 88.0), Color("#2a5fae"), Color("#1d4a8c"), 3, 4)
		g_bintang(Vector2(60.0, 46.0), 16.0)
		g_kotak(Rect2(36.0, 72.0, 50.0, 6.0), Color(1, 1, 1, 0.8), Color.TRANSPARENT, 0, 3)
		g_kotak(Rect2(42.0, 83.0, 38.0, 5.0), Color(1, 1, 1, 0.55), Color.TRANSPARENT, 0, 3)

	func _tas() -> void:
		draw_arc(Vector2(55.0, 30.0), 15.0, PI, TAU, 18, Color("#1f6a22"), 7.0, true)
		g_kotak(Rect2(18.0, 28.0, 74.0, 74.0), Color("#4fae4a"), Color("#1f6a22"), 3, 22)
		g_kotak(Rect2(30.0, 62.0, 50.0, 32.0), Color("#3c9a3a"), Color("#1f6a22"), 3, 10)
		draw_line(Vector2(30.0, 72.0), Vector2(80.0, 72.0), Color("#1f6a22"), 2.0, true)
		g_lingkar(Vector2(55.0, 82.0), 4.5, Color("#ffd23a"))
		g_kotak(Rect2(26.0, 36.0, 12.0, 6.0), Color(1, 1, 1, 0.35), Color.TRANSPARENT, 0, 3)
		g_kotak(Rect2(8.0, 50.0, 12.0, 34.0), Color("#3c9a3a"), Color("#1f6a22"), 2, 6)
		g_kotak(Rect2(90.0, 50.0, 12.0, 34.0), Color("#3c9a3a"), Color("#1f6a22"), 2, 6)

	func _boneka() -> void:
		var cokelat := Color("#b9793d")
		var tepi := Color("#6b3f17")
		for ex in [34.0, 76.0]:
			g_lingkar(Vector2(ex, 18.0), 12.0, tepi)
			g_lingkar(Vector2(ex, 18.0), 10.0, cokelat)
			g_lingkar(Vector2(ex, 19.0), 5.0, Color("#e3b07a"))
		g_elips(Vector2(55.0, 80.0), 25.0, 24.0, cokelat, tepi, 3.0)
		g_elips(Vector2(55.0, 84.0), 14.0, 16.0, Color("#f0cf9f"))
		for lx in [38.0, 72.0]:
			g_lingkar(Vector2(lx, 101.0), 11.0, tepi)
			g_lingkar(Vector2(lx, 101.0), 9.0, cokelat)
		for ax in [28.0, 82.0]:
			g_lingkar(Vector2(ax, 70.0), 10.0, tepi)
			g_lingkar(Vector2(ax, 70.0), 8.0, cokelat)
		g_lingkar(Vector2(55.0, 38.0), 25.0, tepi)
		g_lingkar(Vector2(55.0, 38.0), 22.5, cokelat)
		g_elips(Vector2(55.0, 46.0), 12.0, 9.0, Color("#f0cf9f"), tepi, 2.0)
		g_lingkar(Vector2(55.0, 43.0), 3.5, Color("#3a2010"))
		g_lingkar(Vector2(45.0, 32.0), 3.2, Color("#3a2010"))
		g_lingkar(Vector2(65.0, 32.0), 3.2, Color("#3a2010"))
		g_poli(PackedVector2Array([Vector2(55.0, 62.0), Vector2(42.0, 55.0), Vector2(42.0, 69.0)]), Color("#e0453a"), Color("#8e2a22"), 2.0)
		g_poli(PackedVector2Array([Vector2(55.0, 62.0), Vector2(68.0, 55.0), Vector2(68.0, 69.0)]), Color("#e0453a"), Color("#8e2a22"), 2.0)

	func _buah(isi: Color, tepi: Color) -> void:
		g_lingkar(Vector2(55.0, 64.0), 38.0, tepi)
		g_lingkar(Vector2(55.0, 64.0), 35.0, isi)
		g_lingkar(Vector2(42.0, 50.0), 7.0, Color(1, 1, 1, 0.45))
		g_kotak(Rect2(52.0, 18.0, 6.0, 18.0), Color("#6b3f17"), Color.TRANSPARENT, 0, 3)
		g_elips(Vector2(70.0, 26.0), 15.0, 7.0, Color("#4fae4a"), Color("#1f6a22"), 2.0)


# ---------- Label harga ----------

class LabelHarga extends Dasar:
	var nilai := "0"

	func _draw() -> void:
		var w := size.x
		var h := size.y
		draw_line(Vector2(14.0, 14.0), Vector2(w * 0.5, 0.0), Color("#9a6339"), 3.0, true)
		g_kotak(Rect2(0.0, 6.0, w, h - 8.0), Color("#fff6dc"), Color("#9a6339"), 3, 12)
		g_lingkar(Vector2(15.0, 24.0), 6.0, Color("#9a6339"))
		g_lingkar(Vector2(15.0, 24.0), 3.5, Color("#fbe9c6"))
		g_teks(nilai, Vector2(w * 0.60, h * 0.55), 32, Color("#c0392b"), Color("#fff6dc"), 5)
