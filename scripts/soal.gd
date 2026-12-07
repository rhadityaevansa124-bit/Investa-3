extends RefCounted
# Bank soal Kelas 1 dan 2 (Kelas 3 ada di soal_dapur.gd).
# Format: DATA[kelas][pos] = daftar soal. Ubah atau tambah soal di sini.
# Kelas 1 : semua soal pilihan (batu pijakan). Kunci: q, visual, opts, a, hint.
# Kelas 2 : 4 jenis soal (kunci "jenis"):
#   pilih (bawaan)  : gerbong berisi pilihan jawaban. Kunci: q, visual, opts, a, hint.
#   kelompok        : seret peti bintang ke gerbong. peti = jumlah gerbong/peti (1-10), isi = bintang per peti (maks 6), opts, a.
#   bayar           : pasar mini. barang (buku/tas/boneka/apel/jeruk), harga (1-99). Susun dengan kantong 10 dan koin 1.
#   urut            : balok ratusan/puluhan/satuan. angka = 2-4 bilangan, arah = "naik" atau "turun".
# Pembagian dipelajari di Kelas 3 (soal_dapur.gd).

const DATA := {
	1: {
		1: [
			{"q":"Ada berapa apel di keranjang?","visual":"🍎  🍎  🍎","opts":["2","3","4"],"a":"3","hint":"Hitung apel satu per satu."},
			{"q":"Ada 2 jeruk. Ditambah 1 jeruk menjadi ...","visual":"🍊 🍊  +  🍊","opts":["2","3","4"],"a":"3","hint":"Mulai dari 2, lalu hitung satu lagi."},
			{"q":"Pilih angka yang menunjukkan lima.","visual":"⭐ ⭐ ⭐ ⭐ ⭐","opts":["3","4","5"],"a":"5","hint":"Coba hitung semua bintang."},
			{"q":"Ada 4 balon. Satu balon terbang. Tersisa ...","visual":"🎈 🎈 🎈 🎈  −  🎈","opts":["2","3","4"],"a":"3","hint":"Kurangi satu dari empat."},
			{"q":"Mana kelompok yang berisi 2 pisang?","visual":"🍌 🍌","opts":["1","2","3"],"a":"2","hint":"Hitung gambar pisangnya."}
		],
		2: [
			{"q":"Di rak ada 6 apel dan 2 apel lagi datang. Berapa semuanya?","visual":"🍎 🍎 🍎 🍎 🍎 🍎  +  🍎 🍎","opts":["7","8","9"],"a":"8","hint":"Lanjutkan hitungan setelah angka 6."},
			{"q":"Ada 9 roti. Terjual 3. Berapa sisanya?","visual":"🍞 × 9  −  3","opts":["5","6","7"],"a":"6","hint":"Hitung mundur tiga langkah dari 9."},
			{"q":"Angka setelah 14 adalah ...","visual":"12  •  13  •  14  •  ?","opts":["13","15","16"],"a":"15","hint":"Setelah 14, lanjut satu angka."},
			{"q":"Mana yang lebih banyak?","visual":"🍓🍓🍓🍓  atau  🍓🍓🍓","opts":["3 stroberi","4 stroberi","Sama"],"a":"4 stroberi","hint":"Bandingkan jumlah kedua kelompok."},
			{"q":"5 permen ditambah 4 permen menjadi ...","visual":"🍬🍬🍬🍬🍬 + 🍬🍬🍬🍬","opts":["8","9","10"],"a":"9","hint":"Gabungkan kedua kelompok permen."}
		],
		3: [
			{"q":"Ada 12 jeruk. Diambil 5. Berapa yang tersisa?","visual":"🍊 12 − 5","opts":["6","7","8"],"a":"7","hint":"Kurangi 5 dari 12 secara bertahap."},
			{"q":"Berapakah 8 + 7?","visual":"8 + 7 = ?","opts":["14","15","16"],"a":"15","hint":"Buat 10 terlebih dahulu: 8 + 2 + 5."},
			{"q":"Urutkan: 9, 5, 7. Angka terkecil adalah ...","visual":"9     5     7","opts":["9","5","7"],"a":"5","hint":"Cari angka yang nilainya paling kecil."},
			{"q":"Ada 10 kue. Ditambah 6 kue. Jumlahnya ...","visual":"🍪 10 + 6","opts":["15","16","17"],"a":"16","hint":"Lanjutkan enam hitungan setelah 10."},
			{"q":"20 dikurangi 8 sama dengan ...","visual":"20 − 8 = ?","opts":["11","12","13"],"a":"12","hint":"Kurangi 8 dari 20."}
		]
	},
	2: {
		1: [
			{"jenis":"bayar","q":"Buku harganya 34. Susun uangnya dengan kantong 10 dan koin 1.","visual":"BUKU 34","barang":"buku","harga":34,"hint":"34 terdiri dari 3 puluhan dan 4 satuan: 3 kantong dan 4 koin."},
			{"q":"24 + 13 = ...","visual":"24 + 13 = ?","opts":["36","37","38"],"a":"37","hint":"Jumlahkan puluhan dan satuan."},
			{"jenis":"kelompok","q":"Ada 3 gerbong. Tiap gerbong diisi 1 peti berisi 2 bintang. Berapa bintang semuanya?","visual":"3 × 2 = ?","peti":3,"isi":2,"opts":["5","6","7"],"a":"6","hint":"Tambahkan 2 sebanyak tiga kali: 2 + 2 + 2."},
			{"jenis":"urut","q":"Urutkan bilangan dari yang terkecil ke terbesar.","visual":"TERKECIL ke TERBESAR","angka":[28,52,35],"arah":"naik","hint":"Bandingkan angka puluhannya dahulu."},
			{"q":"Pada bilangan 52, angka 5 bernilai ...","visual":"5 2","opts":["5","50","500"],"a":"50","hint":"Angka 5 ada di tempat puluhan, jadi bernilai 5 puluhan."}
		],
		2: [
			{"jenis":"bayar","q":"Tas harganya 47. Susun uangnya dengan kantong 10 dan koin 1.","visual":"TAS 47","barang":"tas","harga":47,"hint":"47 terdiri dari 4 puluhan dan 7 satuan: 4 kantong dan 7 koin."},
			{"q":"35 + 24 = ...","visual":"35 + 24 = ?","opts":["58","59","60"],"a":"59","hint":"30 + 20, lalu 5 + 4."},
			{"jenis":"kelompok","q":"Ada 3 gerbong. Tiap gerbong diisi 1 peti berisi 4 bintang. Berapa bintang semuanya?","visual":"3 × 4 = ?","peti":3,"isi":4,"opts":["10","12","14"],"a":"12","hint":"Tambahkan 4 sebanyak tiga kali: 4 + 4 + 4."},
			{"jenis":"urut","q":"Urutkan bilangan dari yang terkecil ke terbesar.","visual":"TERKECIL ke TERBESAR","angka":[143,98,120],"arah":"naik","hint":"Bilangan dengan ratusan lebih sedikit lebih kecil. Bandingkan ratusan, lalu puluhan."},
			{"q":"Bilangan 47 terdiri dari ...","visual":"47","opts":["4 puluhan 7 satuan","7 puluhan 4 satuan","47 puluhan"],"a":"4 puluhan 7 satuan","hint":"Angka 4 ada di tempat puluhan dan angka 7 di tempat satuan."}
		],
		3: [
			{"jenis":"bayar","q":"Mainan harganya 65. Susun uangnya dengan kantong 10 dan koin 1.","visual":"MAINAN 65","barang":"boneka","harga":65,"hint":"65 terdiri dari 6 puluhan dan 5 satuan: 6 kantong dan 5 koin."},
			{"jenis":"kelompok","q":"Ada 4 gerbong. Tiap gerbong diisi 1 peti berisi 3 bintang. Berapa bintang semuanya?","visual":"4 × 3 = ?","peti":4,"isi":3,"opts":["10","12","14"],"a":"12","hint":"Tambahkan 3 sebanyak empat kali: 3 + 3 + 3 + 3."},
			{"jenis":"urut","q":"Urutkan bilangan dari yang terbesar ke terkecil.","visual":"TERBESAR ke TERKECIL","angka":[315,251,289],"arah":"turun","hint":"Semua ratusannya 2 atau 3. Bilangan dengan 3 ratusan paling besar."},
			{"jenis":"kelompok","q":"Ada 5 gerbong. Tiap gerbong diisi 1 peti berisi 2 bintang. Berapa bintang semuanya?","visual":"5 × 2 = ?","peti":5,"isi":2,"opts":["8","10","12"],"a":"10","hint":"Tambahkan 2 sebanyak lima kali: 2 + 2 + 2 + 2 + 2."},
			{"q":"Harga susu Rp4.000 dan roti Rp3.000. Totalnya ...","visual":"SUSU 4.000 + ROTI 3.000","opts":["Rp6.000","Rp7.000","Rp8.000"],"a":"Rp7.000","hint":"Jumlahkan kedua harga."}
		]
	}
}


# ---------- Soal acak ----------
# Tiap kali pos dimulai, main.gd memanggil acak(): soal dibuat ulang dengan angka berbeda (Kelas 2),
# atau urutannya diacak (Kelas 1 dan 3). Susunan jenis soal Kelas 2 per pos tetap sama dengan DATA,
# sehingga tingkat kesulitan dan urutan belajar terjaga. DATA tetap dipakai sebagai cadangan.

const URUTAN_JENIS_K2 := {
	1: ["bayar", "tambah", "kelompok", "urut", "digit"],
	2: ["bayar", "tambah", "kelompok", "urut", "terdiri"],
	3: ["bayar", "kelompok", "urut", "kelompok", "uang"],
}
const BARANG_K2 := [
	{"barang": "buku", "kata": "Buku", "judul": "BUKU", "q": "Buku harganya"},
	{"barang": "tas", "kata": "Tas", "judul": "TAS", "q": "Tas harganya"},
	{"barang": "boneka", "kata": "Mainan", "judul": "MAINAN", "q": "Mainan harganya"},
	{"barang": "apel", "kata": "Apel", "judul": "APEL", "q": "Apel harganya"},
	{"barang": "jeruk", "kata": "Jeruk", "judul": "JERUK", "q": "Jeruk harganya"},
]
const ITEM_UANG := ["susu", "roti", "pensil", "buku tulis", "permen", "kue"]

const TOPIK_K2 := {
	"bayar": "Nilai uang (puluhan dan satuan)", "tambah": "Penjumlahan", "kelompok": "Perkalian (penjumlahan berulang)",
	"urut": "Mengurutkan bilangan", "digit": "Nilai tempat", "terdiri": "Nilai tempat", "uang": "Uang dan harga",
}

static func acak(kelas: int, pos: int, bank: Array) -> Array:
	if kelas == 1 and pos >= 1 and pos <= 3:
		return _acak_k1(pos)
	if kelas == 2 and URUTAN_JENIS_K2.has(pos):
		var hasil: Array = []
		var barang_dipakai: Array = []
		for jenis in URUTAN_JENIS_K2[pos]:
			var t: Dictionary = _buat_k2(str(jenis), pos, barang_dipakai)
			t["topik"] = TOPIK_K2.get(str(jenis), "Umum")
			hasil.append(t)
		return hasil
	var salinan: Array = bank.duplicate(true)
	salinan.shuffle()
	return salinan

# ---------- Kelas 1: soal dibuat acak, termasuk soal ketuk (tidak bisa ditebak) ----------
# Pos 1: bilangan sampai 5. Pos 2: sampai 10 dan 19. Pos 3: sampai 20.
# Jenis "ketuk": anak mengetuk benda sebanyak yang diminta lalu menekan PERIKSA (scripts/hitung.gd).

const BENDA_K1 := [
	{"ikon": "🍎", "nama": "apel"}, {"ikon": "🍊", "nama": "jeruk"}, {"ikon": "🍌", "nama": "pisang"},
	{"ikon": "🎈", "nama": "balon"}, {"ikon": "⭐", "nama": "bintang"}, {"ikon": "🍓", "nama": "stroberi"},
	{"ikon": "🍬", "nama": "permen"}, {"ikon": "🍪", "nama": "kue"},
]
const RESEP_K1 := {
	1: ["ketuk_hitung", "tambah", "ketuk_kurang", "kurang", "hitung"],
	2: ["ketuk_hitung", "tambah", "setelah", "ketuk_kurang", "banding"],
	3: ["tambah", "ketuk_kurang", "kurang", "terkecil", "tambah"],
}

static func _acak_k1(pos: int) -> Array:
	var hasil: Array = []
	var benda_dipakai: Array = []
	for jenis in RESEP_K1[pos]:
		hasil.append(_buat_k1(str(jenis), pos, benda_dipakai))
	return hasil

static func _benda(benda_dipakai: Array) -> Dictionary:
	var sisa: Array = []
	for b in BENDA_K1:
		if not benda_dipakai.has(b["nama"]):
			sisa.append(b)
	if sisa.is_empty():
		sisa = BENDA_K1.duplicate()
	var b: Dictionary = sisa[randi() % sisa.size()]
	benda_dipakai.append(b["nama"])
	return b

static func _deret(ikon: String, n: int) -> String:
	var bagian := PackedStringArray()
	for i in n:
		bagian.append(ikon)
	return " ".join(bagian)

static func _buat_k1(jenis: String, pos: int, benda_dipakai: Array) -> Dictionary:
	var b: Dictionary = _benda(benda_dipakai)
	var ikon := str(b["ikon"])
	var nama := str(b["nama"])
	match jenis:
		"ketuk_hitung":
			var n := _acak_antara(1, 5) if pos == 1 else _acak_antara(5, 9)
			var total := mini(n + _acak_antara(2, 3), 12)
			return {"jenis": "ketuk", "topik": "Menghitung", "total": total, "target": n, "ikon": ikon,
				"q": "Ketuk tepat %d %s. Hitung sambil mengetuk." % [n, nama], "visual": "%s × %d" % [ikon, n],
				"hint": "Ketuk satu per satu sambil menghitung: 1, 2, 3 ... sampai %d." % n,
				"penjelasan": "Betul! Kamu mengetuk %d %s." % [n, nama]}
		"ketuk_kurang":
			var t := 0
			var k := 0
			match pos:
				1:
					t = _acak_antara(3, 5)
					k = _acak_antara(1, t - 1)
				2:
					t = _acak_antara(6, 9)
					k = _acak_antara(2, 4)
				_:
					t = _acak_antara(10, 12)
					k = _acak_antara(3, 6)
			return {"jenis": "ketuk", "topik": "Pengurangan", "total": t, "target": k, "ikon": ikon,
				"q": "Ada %d %s. Diambil %d. Ketuk %s yang diambil, lalu hitung sisanya." % [t, nama, k, nama],
				"visual": "%d − %d = ?" % [t, k],
				"hint": "Ketuk %d %s yang diambil. Yang tidak diketuk adalah sisanya." % [k, nama],
				"penjelasan": "Betul! %d − %d = %d. Sisa %d %s." % [t, k, t - k, t - k, nama]}
		"tambah":
			var a := 0
			var c := 0
			match pos:
				1:
					a = _acak_antara(1, 3)
					c = _acak_antara(1, 5 - a)
				2:
					a = _acak_antara(3, 6)
					c = _acak_antara(2, 10 - a)
				_:
					a = _acak_antara(6, 9)
					c = _acak_antara(maxi(11 - a, 2), mini(20 - a, 9))
			var jml := a + c
			var vis := "%s  +  %s" % [_deret(ikon, a), _deret(ikon, c)] if jml <= 7 else "%d + %d = ?" % [a, c]
			var petunjuk := "Mulai dari %d, lalu hitung %d lagi." % [a, c]
			if pos == 3 and a + c > 10:
				petunjuk = "Buat 10 dulu: %d + %d, lalu tambah %d." % [a, 10 - a, c - (10 - a)]
			return {"topik": "Penjumlahan", "q": "%d %s ditambah %d %s. Berapa semuanya?" % [a, nama, c, nama],
				"visual": vis, "opts": _pilihan(jml, 1), "a": str(jml), "hint": petunjuk}
		"kurang":
			var t2 := 0
			var k2 := 0
			match pos:
				1:
					t2 = _acak_antara(3, 5)
					k2 = _acak_antara(1, t2 - 1)
				_:
					t2 = _acak_antara(12, 20)
					k2 = _acak_antara(3, 9)
			var sisa := t2 - k2
			var vis2 := "%s  −  %s" % [_deret(ikon, t2), _deret(ikon, k2)] if t2 <= 5 else "%d − %d = ?" % [t2, k2]
			return {"topik": "Pengurangan", "q": "Ada %d %s. Diambil %d. Berapa sisanya?" % [t2, nama, k2],
				"visual": vis2, "opts": _pilihan(sisa, 1), "a": str(sisa),
				"hint": "Kurangi %d dari %d. Hitung mundur %d langkah." % [k2, t2, k2]}
		"hitung":
			var n2 := _acak_antara(2, 5)
			return {"topik": "Menghitung", "q": "Ada berapa %s di gambar?" % nama, "visual": _deret(ikon, n2),
				"opts": _pilihan(n2, 1), "a": str(n2), "hint": "Hitung %s satu per satu." % nama}
		"setelah":
			var n3 := _acak_antara(11, 18)
			return {"topik": "Urutan bilangan", "q": "Angka setelah %d adalah ..." % n3,
				"visual": "%d  •  %d  •  %d  •  ?" % [n3 - 2, n3 - 1, n3], "opts": _pilihan(n3 + 1, 1), "a": str(n3 + 1),
				"hint": "Setelah %d, lanjut satu angka." % n3}
		"banding":
			var x := _acak_antara(3, 8)
			var y := x - _acak_antara(1, 2)
			var kiri := randi() % 2 == 0
			var g1 := x if kiri else y
			var g2 := y if kiri else x
			return {"topik": "Membandingkan", "q": "Mana yang lebih banyak?", "visual": "%s  atau  %s" % [_deret(ikon, g1), _deret(ikon, g2)],
				"opts": ["%d %s" % [g1, nama], "%d %s" % [g2, nama], "Sama"], "a": "%d %s" % [x, nama],
				"hint": "Bandingkan jumlah kedua kelompok."}
		"terkecil":
			var angka: Array = []
			while angka.size() < 3:
				var v := _acak_antara(3, 19)
				if not angka.has(v):
					angka.append(v)
			var kecil := int(angka.min())
			var teks_angka := PackedStringArray()
			var opsi: Array = []
			for v in angka:
				teks_angka.append(str(v))
				opsi.append(str(v))
			return {"topik": "Membandingkan", "q": "Angka terkecil adalah ...", "visual": "     ".join(teks_angka),
				"opts": opsi, "a": str(kecil), "hint": "Cari angka yang nilainya paling kecil."}
	return {}

static func _acak_antara(a: int, b: int) -> int:
	return randi_range(a, b)

# tiga pilihan jawaban berbeda: benar, benar - d, benar + d (diurutkan naik)
static func _pilihan(benar: int, d: int) -> Array:
	var daftar := [benar, benar - d, benar + d]
	if benar - d < 0:
		daftar = [benar, benar + d, benar + 2 * d]
	daftar.sort()
	var teks: Array = []
	for v in daftar:
		teks.append(str(v))
	return teks

static func _buat_k2(jenis: String, pos: int, barang_dipakai: Array) -> Dictionary:
	match jenis:
		"bayar":
			var pilihan: Array = []
			for b in BARANG_K2:
				if not barang_dipakai.has(b["barang"]):
					pilihan.append(b)
			var b: Dictionary = pilihan[randi() % pilihan.size()]
			barang_dipakai.append(b["barang"])
			var batas: Array = [[11, 59], [21, 79], [31, 99]][pos - 1]
			var harga := _acak_antara(batas[0], batas[1])
			if harga % 10 == 0:
				harga += 1
			var p := harga / 10
			var s := harga % 10
			return {"jenis": "bayar", "q": "%s %d. Susun uangnya dengan kantong 10 dan koin 1." % [b["q"], harga],
				"visual": "%s %d" % [b["judul"], harga], "barang": b["barang"], "harga": harga,
				"hint": "%d terdiri dari %d puluhan dan %d satuan: %d kantong dan %d koin." % [harga, p, s, p, s]}
		"tambah":
			# tanpa menyimpan (satuan jumlah < 10), seperti contoh awal
			var puluh_a := _acak_antara(1, 5) if pos == 1 else _acak_antara(2, 6)
			var puluh_b := _acak_antara(1, 4)
			var sat_a := _acak_antara(1, 8)
			var sat_b := _acak_antara(1, 9 - sat_a)
			var a := puluh_a * 10 + sat_a
			var b2 := puluh_b * 10 + sat_b
			var total := a + b2
			return {"q": "%d + %d = ..." % [a, b2], "visual": "%d + %d = ?" % [a, b2],
				"opts": _pilihan(total, 1), "a": str(total),
				"hint": "%d + %d, lalu %d + %d." % [puluh_a * 10, puluh_b * 10, sat_a, sat_b]}
		"kelompok":
			var batas_peti: Array = [[2, 3], [3, 4], [3, 6]][pos - 1]
			var peti := _acak_antara(batas_peti[0], batas_peti[1])
			var isi := _acak_antara(2, 5)
			var total2 := peti * isi
			var tambah: Array[String] = []
			for i in peti:
				tambah.append(str(isi))
			return {"jenis": "kelompok",
				"q": "Ada %d gerbong. Tiap gerbong diisi 1 peti berisi %d bintang. Berapa bintang semuanya?" % [peti, isi],
				"visual": "%d × %d = ?" % [peti, isi], "peti": peti, "isi": isi,
				"opts": _pilihan(total2, isi if isi <= 3 else 2), "a": str(total2),
				"hint": "Tambahkan %d sebanyak %d kali: %s = %d." % [isi, peti, " + ".join(tambah), total2]}
		"urut":
			var turun := (pos == 3) or (randi() % 3 == 0)
			var angka: Array = []
			if pos == 1:
				while angka.size() < 3:
					var v := _acak_antara(11, 89)
					var ok := true
					for x in angka:
						if int(x) / 10 == v / 10 or absi(int(x) - v) < 4:
							ok = false
					if ok:
						angka.append(v)
			else:
				while angka.size() < 3:
					var v2 := _acak_antara(110, 390) if pos == 2 else _acak_antara(210, 390)
					var ok2 := true
					for x in angka:
						if absi(int(x) - v2) < 12:
							ok2 = false
					if ok2:
						angka.append(v2)
			return {"jenis": "urut",
				"q": "Urutkan bilangan dari yang %s." % ("terbesar ke terkecil" if turun else "terkecil ke terbesar"),
				"visual": "TERBESAR ke TERKECIL" if turun else "TERKECIL ke TERBESAR",
				"angka": angka, "arah": "turun" if turun else "naik",
				"hint": "Bandingkan angka ratusannya dahulu, lalu puluhannya." if pos > 1 else "Bandingkan angka puluhannya dahulu."}
		"digit":
			var puluh := _acak_antara(2, 9)
			var sat := _acak_antara(1, 9)
			if sat == puluh:
				sat = (sat % 9) + 1
			return {"q": "Pada bilangan %d%d, angka %d bernilai ..." % [puluh, sat, puluh], "visual": "%d %d" % [puluh, sat],
				"opts": [str(puluh), str(puluh * 10), str(puluh * 100)], "a": str(puluh * 10),
				"hint": "Angka %d ada di tempat puluhan, jadi bernilai %d puluhan." % [puluh, puluh]}
		"terdiri":
			var p2 := _acak_antara(2, 9)
			var s2 := _acak_antara(1, 9)
			if s2 == p2:
				s2 = (s2 % 9) + 1
			var n := p2 * 10 + s2
			var benar := "%d puluhan %d satuan" % [p2, s2]
			return {"q": "Bilangan %d terdiri dari ..." % n, "visual": str(n),
				"opts": [benar, "%d puluhan %d satuan" % [s2, p2], "%d puluhan" % n], "a": benar,
				"hint": "Angka %d ada di tempat puluhan dan angka %d di tempat satuan." % [p2, s2]}
		"uang":
			var i1 := randi() % ITEM_UANG.size()
			var i2 := (i1 + 1 + randi() % (ITEM_UANG.size() - 1)) % ITEM_UANG.size()
			var h1 := _acak_antara(2, 6)
			var h2 := _acak_antara(2, 6)
			var jml := h1 + h2
			return {"q": "Harga %s Rp%d.000 dan %s Rp%d.000. Totalnya ..." % [ITEM_UANG[i1], h1, ITEM_UANG[i2], h2],
				"visual": "%s %d.000 + %s %d.000" % [str(ITEM_UANG[i1]).to_upper(), h1, str(ITEM_UANG[i2]).to_upper(), h2],
				"opts": ["Rp%d.000" % (jml - 1), "Rp%d.000" % jml, "Rp%d.000" % (jml + 1)], "a": "Rp%d.000" % jml,
				"hint": "Jumlahkan kedua harga."}
	return {}

# Nama topik untuk laporan belajar. Soal acak sudah membawa kunci "topik"; sisanya dibaca dari jenis soal.
static func topik_dari(soal: Dictionary, kelas: int) -> String:
	if soal.has("topik"):
		return str(soal["topik"])
	match str(soal.get("jenis", "")):
		"bagi":
			return "Pembagian"
		"pecahan":
			return "Pecahan"
		"cerita":
			return "Soal cerita"
		"bayar":
			return "Nilai uang (puluhan dan satuan)"
		"urut":
			return "Mengurutkan bilangan"
		"kelompok":
			return "Perkalian (penjumlahan berulang)"
	return "Kelas %d (umum)" % kelas
