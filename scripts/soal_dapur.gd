extends RefCounted
# Materi Zona Kelas 3. Kunci "p" = nomor pos.
const DATA := {
	# Pos 1: bagi rata. Sisa = total % wadah
	1: [
		{"jenis":"bagi","total":12,"wadah":3},
		{"jenis":"bagi","total":20,"wadah":4},
		{"jenis":"bagi","total":14,"wadah":4},
		{"jenis":"bagi","total":17,"wadah":5},
		{"jenis":"bagi","total":23,"wadah":6}
	],
	# Pos 2: gabung potongan. Ukuran potongan dalam seperdelapan (2 = 1/4, 1 = 1/8)
	# "jumlah" = banyak potongan yang wajib dipakai (0 = bebas)
	2: [
		{"jenis":"pecahan","atas":1,"bawah":2,"potongan":[2],"jumlah":0},
		{"jenis":"pecahan","atas":1,"bawah":4,"potongan":[1],"jumlah":0},
		{"jenis":"pecahan","atas":3,"bawah":4,"potongan":[2],"jumlah":0},
		{"jenis":"pecahan","atas":1,"bawah":2,"potongan":[2,1],"jumlah":3},
		{"jenis":"pecahan","atas":3,"bawah":4,"potongan":[2,1],"jumlah":4}
	],
	# Pos 3: susun langkah. "langkah" ditulis dalam urutan yang benar: [keterangan, hitungan, hasil]
	3: [
		{"jenis":"cerita","soal":"Ibu membuat 3 loyang, tiap loyang berisi 8 kue. Lalu 4 kue dimakan. Berapa kue yang tersisa?",
		"langkah":[["Hitung semua kue","3 × 8","24"],["Kurangi yang dimakan","24 − 4","20"]],
		"pengecoh":["Tambah yang dimakan","24 + 4"],"opsi":["15","20","28"],"jawab":"20",
		"hint":"Cari dulu jumlah semua kue, baru kurangi yang dimakan."},
		{"jenis":"cerita","soal":"Satu kue dipotong menjadi 8 bagian sama besar. Ayah memakan 1/4 kue. Berapa potong yang tersisa?",
		"langkah":[["Cari 1/4 dari 8 potong","8 ÷ 4","2"],["Kurangi yang dimakan","8 − 2","6"]],
		"pengecoh":["Kurangi 4 potong","8 − 4"],"opsi":["2","4","6"],"jawab":"6",
		"hint":"1/4 berarti 8 potong dibagi menjadi 4 kelompok sama banyak."},
		{"jenis":"cerita","soal":"Pak Budi punya 30 donat, lalu membuat 12 donat lagi. Semua dibagi rata ke 6 kotak. Berapa donat di tiap kotak?",
		"langkah":[["Gabungkan semua donat","30 + 12","42"],["Bagi ke 6 kotak","42 ÷ 6","7"]],
		"pengecoh":["Kurangi donatnya","30 − 12"],"opsi":["6","7","8"],"jawab":"7",
		"hint":"Gabungkan semua donat sebelum membaginya."},
		{"jenis":"cerita","soal":"26 permen dibagi rata kepada 4 anak. Sisanya dimasukkan ke toples, lalu ditambah 5 permen. Berapa permen di toples?",
		"langkah":[["Bagi dan cari sisanya","26 ÷ 4","6 sisa 2"],["Tambahkan ke sisanya","2 + 5","7"]],
		"pengecoh":["Tambahkan ke bagian anak","6 + 5"],"opsi":["7","8","11"],"jawab":"7",
		"hint":"Yang masuk toples hanya sisa pembagian."},
		{"jenis":"cerita","soal":"Ada 5 nampan berisi 6 roti. Terjual 10 roti. Sisanya dibagi rata ke 4 keranjang. Berapa roti tiap keranjang?",
		"langkah":[["Hitung semua roti","5 × 6","30"],["Kurangi yang terjual","30 − 10","20"],["Bagi ke keranjang","20 ÷ 4","5"]],
		"pengecoh":["Jumlahkan nampan dan roti","5 + 6"],"opsi":["4","5","6"],"jawab":"5",
		"hint":"Urutannya: hitung semua, kurangi, lalu bagi."}
	]
}

# Pos 1 dibuat acak setiap main, urut dari mudah ke sulit (5 soal).
# Soal 1 tanpa sisa, soal 2-5 ada sisa. Jumlah kue paling banyak 26 agar muat di nampan.
static func acak_bagi() -> Array:
	var rentang_wadah := [[2, 3], [3, 4], [4, 4], [4, 5], [5, 6]]
	var hasil: Array = []
	var dipakai := {}
	for i in rentang_wadah.size():
		var soal := {}
		for coba in 30:
			var wadah: int = randi_range(rentang_wadah[i][0], rentang_wadah[i][1])
			var tiap_maks := mini(6 + i, 26 / wadah)
			var tiap := randi_range(2, tiap_maks)
			var sisa := 0 if i == 0 else randi_range(1, wadah - 1)
			var total := wadah * tiap + sisa
			var kunci := "%d-%d" % [total, wadah]
			if total <= 26 and not dipakai.has(kunci):
				dipakai[kunci] = true
				soal = {"jenis": "bagi", "total": total, "wadah": wadah}
				break
		if soal.is_empty():   # cadangan bila acak gagal terus
			soal = {"jenis": "bagi", "total": 12 + i, "wadah": 3 + i % 3}
		hasil.append(soal)
	return hasil

# Pos 2 dibuat acak: 5 soal dari kumpulan kombinasi, urut dari mudah ke sulit.
# Ukuran potongan dalam seperdelapan (2 = 1/4, 1 = 1/8). Semua kombinasi sudah diperiksa bisa dipecahkan.
const KOMBINASI_PECAHAN := [
	[ # mudah
		{"atas": 1, "bawah": 2, "potongan": [2], "jumlah": 0},
		{"atas": 1, "bawah": 4, "potongan": [1], "jumlah": 0},
		{"atas": 3, "bawah": 4, "potongan": [2], "jumlah": 0},
	],
	[ # sedang
		{"atas": 1, "bawah": 4, "potongan": [2, 1], "jumlah": 2},
		{"atas": 1, "bawah": 2, "potongan": [2, 1], "jumlah": 2},
		{"atas": 3, "bawah": 4, "potongan": [2, 1], "jumlah": 3},
	],
	[ # sulit
		{"atas": 1, "bawah": 2, "potongan": [2, 1], "jumlah": 3},
		{"atas": 3, "bawah": 4, "potongan": [2, 1], "jumlah": 4},
	],
]

static func acak_pecahan() -> Array:
	var hasil: Array = []
	var urutan := [0, 0, 1, 1, 2]
	var dipakai: Array = []
	for tingkat in urutan:
		var pilihan: Array = []
		for kandidat in KOMBINASI_PECAHAN[tingkat]:
			if not dipakai.has(kandidat):
				pilihan.append(kandidat)
		if pilihan.is_empty():
			pilihan = KOMBINASI_PECAHAN[tingkat]
		var k: Dictionary = pilihan[randi() % pilihan.size()]
		dipakai.append(k)
		var soal: Dictionary = k.duplicate(true)
		soal["jenis"] = "pecahan"
		hasil.append(soal)
	return hasil

# Pos 3 dibuat acak: angka cerita berubah setiap main. Lima cerita, dua langkah dulu lalu tiga langkah.
static func acak_cerita() -> Array:
	return [_cerita_loyang(), _cerita_kue_potong(), _cerita_donat(), _cerita_permen(), _cerita_roti()]

static func _tiga_opsi(benar: int, pengecoh: int) -> Array:
	var daftar: Array = [benar]
	for kandidat in [pengecoh, benar - 1, benar + 1, benar + 2, benar - 2]:
		if kandidat > 0 and not daftar.has(kandidat) and daftar.size() < 3:
			daftar.append(kandidat)
	daftar.sort()
	var teks: Array = []
	for v in daftar:
		teks.append(str(v))
	return teks

static func _cerita_loyang() -> Dictionary:
	var a := randi_range(2, 5)
	var b := randi_range(4, 9)
	var jml := a * b
	var c := randi_range(2, mini(9, jml - 2))
	var sisa := jml - c
	return {"jenis": "cerita", "topik": "Soal cerita",
		"soal": "Ibu membuat %d loyang, tiap loyang berisi %d kue. Lalu %d kue dimakan. Berapa kue yang tersisa?" % [a, b, c],
		"langkah": [["Hitung semua kue", "%d × %d" % [a, b], str(jml)], ["Kurangi yang dimakan", "%d − %d" % [jml, c], str(sisa)]],
		"pengecoh": ["Tambah yang dimakan", "%d + %d" % [jml, c]], "opsi": _tiga_opsi(sisa, jml + c), "jawab": str(sisa),
		"hint": "Cari dulu jumlah semua kue, baru kurangi yang dimakan."}

static func _cerita_kue_potong() -> Dictionary:
	var n := 2 if randi() % 2 == 0 else 4
	var nama := "1/2" if n == 2 else "1/4"
	var x := 8 / n
	var sisa := 8 - x
	var orang := "Ayah" if n == 4 else "Kakak"
	return {"jenis": "cerita", "topik": "Soal cerita",
		"soal": "Satu kue dipotong menjadi 8 bagian sama besar. %s memakan %s kue. Berapa potong yang tersisa?" % [orang, nama],
		"langkah": [["Cari %s dari 8 potong" % nama, "8 ÷ %d" % n, str(x)], ["Kurangi yang dimakan", "8 − %d" % x, str(sisa)]],
		"pengecoh": ["Kurangi %d potong" % n, "8 − %d" % n], "opsi": _tiga_opsi(sisa, 8 - n), "jawab": str(sisa),
		"hint": "%s berarti 8 potong dibagi menjadi %d kelompok sama banyak." % [nama, n]}

static func _cerita_donat() -> Dictionary:
	var k := randi_range(3, 6)
	var per := randi_range(4, 9)
	var total := k * per
	var a := randi_range(total / 2, total - 4)
	var b := total - a
	return {"jenis": "cerita", "topik": "Soal cerita",
		"soal": "Pak Budi punya %d donat, lalu membuat %d donat lagi. Semua dibagi rata ke %d kotak. Berapa donat di tiap kotak?" % [a, b, k],
		"langkah": [["Gabungkan semua donat", "%d + %d" % [a, b], str(total)], ["Bagi ke %d kotak" % k, "%d ÷ %d" % [total, k], str(per)]],
		"pengecoh": ["Kurangi donatnya", "%d − %d" % [a, b]], "opsi": _tiga_opsi(per, a - b), "jawab": str(per),
		"hint": "Gabungkan semua donat sebelum membaginya."}

static func _cerita_permen() -> Dictionary:
	var anak := randi_range(3, 5)
	var tiap := randi_range(3, 6)
	var s := randi_range(1, anak - 1)
	var n := anak * tiap + s
	var t := randi_range(3, 6)
	var jawab := s + t
	return {"jenis": "cerita", "topik": "Soal cerita",
		"soal": "%d permen dibagi rata kepada %d anak. Sisanya dimasukkan ke toples, lalu ditambah %d permen. Berapa permen di toples?" % [n, anak, t],
		"langkah": [["Bagi dan cari sisanya", "%d ÷ %d" % [n, anak], "%d sisa %d" % [tiap, s]], ["Tambahkan ke sisanya", "%d + %d" % [s, t], str(jawab)]],
		"pengecoh": ["Tambahkan ke bagian anak", "%d + %d" % [tiap, t]], "opsi": _tiga_opsi(jawab, tiap + t), "jawab": str(jawab),
		"hint": "Yang masuk toples hanya sisa pembagian."}

static func _cerita_roti() -> Dictionary:
	var k := randi_range(3, 5)
	for coba in 60:
		var a := randi_range(3, 6)
		var b := randi_range(4, 8)
		var total := a * b
		var c := randi_range(3, maxi(3, total - 2 * k))
		var rem := total - c
		if rem % k == 0 and rem >= 2 * k:
			var per := rem / k
			return {"jenis": "cerita", "topik": "Soal cerita",
				"soal": "Ada %d nampan berisi %d roti. Terjual %d roti. Sisanya dibagi rata ke %d keranjang. Berapa roti tiap keranjang?" % [a, b, c, k],
				"langkah": [["Hitung semua roti", "%d × %d" % [a, b], str(total)], ["Kurangi yang terjual", "%d − %d" % [total, c], str(rem)], ["Bagi ke keranjang", "%d ÷ %d" % [rem, k], str(per)]],
				"pengecoh": ["Jumlahkan nampan dan roti", "%d + %d" % [a, b]], "opsi": _tiga_opsi(per, a + b), "jawab": str(per),
				"hint": "Urutannya: hitung semua, kurangi, lalu bagi."}
	return DATA[3][4].duplicate(true)   # cadangan bila acak gagal
