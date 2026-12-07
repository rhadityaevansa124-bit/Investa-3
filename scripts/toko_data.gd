extends RefCounted
# Data Toko: barang yang sudah dibeli dan yang sedang dipakai. Disimpan oleh main.gd bersama progres.
# Bintang dipakai sebagai uang. Efek barang digambar oleh scripts/aksesori.gd (tanpa aset gambar tambahan),
# kecuali "musik" yang memakai assets/suara/bgm_peta2.wav dan bgm_soal2.wav.

const DAFTAR_ID: Array[String] = ["topi", "kacamata", "syal", "sepatu", "pelangi", "musik"]

static var dimiliki: Array = []
static var dipakai: Array = []
static var versi := 0   # naik setiap ada perubahan, agar gambar aksesori memperbarui diri

static func punya(id: String) -> bool:
	return dimiliki.has(id)

static func pakai_ya(id: String) -> bool:
	return dipakai.has(id)

static func beli(id: String) -> void:
	if not dimiliki.has(id):
		dimiliki.append(id)
	if not dipakai.has(id):
		dipakai.append(id)   # barang baru langsung dipakai
	versi += 1

static func ganti_pakai(id: String) -> void:
	if not dimiliki.has(id):
		return
	if dipakai.has(id):
		dipakai.erase(id)
	else:
		dipakai.append(id)
	versi += 1

static func atur(daftar_dimiliki: Array, daftar_dipakai: Array) -> void:
	dimiliki = []
	dipakai = []
	for id in daftar_dimiliki:
		if DAFTAR_ID.has(str(id)) and not dimiliki.has(str(id)):
			dimiliki.append(str(id))
	for id in daftar_dipakai:
		if dimiliki.has(str(id)) and not dipakai.has(str(id)):
			dipakai.append(str(id))
	versi += 1

static func hapus_semua() -> void:
	dimiliki = []
	dipakai = []
	versi += 1
