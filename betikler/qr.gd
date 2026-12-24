# =====================================================================
# qr.gd  -  QR KOD ÇİZEN YARDIMCI (internet ya da ek program gerekmez)
# Yazan: Öğrenci __
# YZ beyanı: Bu dosya yapay zekâ desteğiyle hazırlandı.
#
# Tek boy QR üretir: "sürüm 3, M düzeyi" = 29 x 29 kare, en çok 42 harf.
# Kısa bir ağ adresi için yeterlidir. Adımlar:
#   1) Yazı 0 ve 1'lere çevrilir.  2) Hata düzeltme sayıları eklenir (kodun
#   bir kısmı kirlense de okunur).  3) Kareler zikzak yerleştirilir.
# =====================================================================
class_name Qr
extends RefCounted

const BOY := 29
const VERI := 44          # veri baytı
const DUZELTME := 26      # hata düzeltme baytı


# Yazıdan resim üretir (her kare 1 piksel, çevresinde 4 piksel boşluk).
static func resim(metin: String) -> ImageTexture:
	var kareler := kareleri_kur(tum_baytlar(metin.to_utf8_buffer()))
	var img := Image.create(BOY + 8, BOY + 8, false, Image.FORMAT_RGB8)
	img.fill(Color.WHITE)
	for y in BOY:
		for x in BOY:
			if kareler[y][x] == 1:
				img.set_pixel(x + 4, y + 4, Color.BLACK)
	return ImageTexture.create_from_image(img)


# --- 1 ve 2: baytlar ---------------------------------------------------
static func tum_baytlar(yazi: PackedByteArray) -> Array:
	assert(yazi.size() <= 42, "Adres QR için çok uzun")
	var bitler := "0100" + ikili(yazi.size(), 8)      # 0100 = "bayt" kipi
	for b in yazi:
		bitler += ikili(b, 8)
	bitler += "0000"
	while bitler.length() % 8 != 0:
		bitler += "0"
	var baytlar: Array = []
	for i in range(0, bitler.length(), 8):
		baytlar.append(bitler.substr(i, 8).bin_to_int())
	var dolgu := [236, 17]                            # boş kalan yer bu iki sayıyla dolar
	var n := 0
	while baytlar.size() < VERI:
		baytlar.append(dolgu[n % 2])
		n += 1
	return baytlar + duzeltme_baytlari(baytlar)


static func ikili(sayi: int, uzunluk: int) -> String:
	var s := ""
	for i in range(uzunluk - 1, -1, -1):
		s += str((sayi >> i) & 1)
	return s


# QR'ın özel çarpma işlemi (256 elemanlı sayı kümesinde)
static func carp(a: int, b: int) -> int:
	var sonuc := 0
	while b > 0:
		if b & 1:
			sonuc ^= a
		a <<= 1
		if a > 255:
			a ^= 285
		b >>= 1
	return sonuc


# Reed-Solomon hata düzeltme: polinom bölmesinin kalanı
static func duzeltme_baytlari(baytlar: Array) -> Array:
	var bolen: Array = [1]
	var kok := 1
	for i in DUZELTME:
		var yeni: Array = bolen + [0]
		for j in bolen.size():
			yeni[j + 1] ^= carp(bolen[j], kok)
		bolen = yeni
		kok = carp(kok, 2)
	var kalan: Array = baytlar.duplicate()
	for i in DUZELTME:
		kalan.append(0)
	for i in baytlar.size():
		var k: int = kalan[i]
		for j in bolen.size():
			kalan[i + j] ^= carp(bolen[j], k)
	return kalan.slice(baytlar.size())


# --- 3: kareler (1 = siyah, 0 = beyaz, -1 = henüz boş) -------------------
static func kareleri_kur(baytlar: Array) -> Array:
	var k: Array = []
	for y in BOY:
		var satir: Array = []
		satir.resize(BOY)
		satir.fill(-1)
		k.append(satir)
	# Üç köşedeki büyük "göz"ler ve sağ alttaki küçük göz
	for kose in [Vector2i(0, 0), Vector2i(BOY - 7, 0), Vector2i(0, BOY - 7)]:
		for y in range(-1, 8):
			for x in range(-1, 8):
				var p: Vector2i = kose + Vector2i(x, y)
				if p.x >= 0 and p.y >= 0 and p.x < BOY and p.y < BOY:
					var uzak := maxi(absi(x - 3), absi(y - 3))
					k[p.y][p.x] = 1 if uzak <= 1 or uzak == 3 else 0
	for y in range(-2, 3):
		for x in range(-2, 3):
			k[22 + y][22 + x] = 0 if maxi(absi(x), absi(y)) == 1 else 1
	# Kesik çizgiler
	for i in range(8, BOY - 8):
		k[6][i] = 1 - i % 2
		k[i][6] = 1 - i % 2
	# Biçim bilgisi: "M düzeyi, 0 numaralı desen" için standarttaki sabit
	var bicim := "101010000010010"
	for i in 15:
		var b := bicim[i].to_int()
		if i < 6:
			k[8][i] = b
		elif i == 6:
			k[8][7] = b
		elif i == 7:
			k[8][8] = b
		elif i == 8:
			k[7][8] = b
		else:
			k[14 - i][8] = b
		if i < 7:
			k[BOY - 1 - i][8] = b
		else:
			k[8][BOY - 15 + i] = b
	k[BOY - 8][8] = 1
	# Veri: sağ alttan başlayıp ikişer sütun hâlinde yukarı-aşağı zikzak
	var bitler := ""
	for b in baytlar:
		bitler += ikili(b, 8)
	var n := 0
	var x := BOY - 1
	var yukari := true
	while x > 0:
		if x == 6:
			x -= 1     # kesik çizginin sütunu atlanır
		for i in BOY:
			var y := BOY - 1 - i if yukari else i
			for sutun in [x, x - 1]:
				if k[y][sutun] == -1:
					var bit := bitler[n].to_int() if n < bitler.length() else 0
					n += 1
					if (y + sutun) % 2 == 0:
						bit = 1 - bit     # desen: büyük tek renk alan oluşmasın
					k[y][sutun] = bit
		x -= 2
		yukari = not yukari
	return k
