# =====================================================================
# sunucu.gd  -  TELEFONLARIN BAĞLANDIĞI KÜÇÜK SUNUCU
# Yazan: Öğrenci __
# YZ beyanı: Bu dosya yapay zekâ desteğiyle hazırlandı.
#
# Öğretmenin bilgisayarı aynı Wi-Fi'daki telefonlara test sayfasını verir ve
# cevapları alır. HİÇBİR ŞEY İNTERNETE GİTMEZ; cevaplar bu bilgisayarda kalır.
#
#   Telefon                          Bu bilgisayar
#   QR'ı okutur        ----------->  katilim.html sayfasını gönderir
#   "X07 benim" der    ----------->  kodu o telefona ayırır (gizli anahtar)
#   cevap işaretler    ----------->  yarım test olarak saklar
#   "Testi bitir" der  ----------->  Olcme.sonuc_kaydet() (puan telefona gitmez)
# =====================================================================
extends Node

const KAPILAR := [8080, 8081, 8082, 8090]
const EN_BUYUK_ISTEK := 20000      # bayt; bundan uzun istek kabul edilmez
const DURUM_DOSYASI := "user://olcme/katilim.json"

var dinleyici := TCPServer.new()
var baglantilar: Array = []        # [{hat, tampon (gelen), cikis (gidecek), zaman}, ...]
var resimler: Dictionary = {}      # soru no -> PNG (bir kez hazırlanır)
var kapi: int = 0
var parola: String = ""            # adresin sonundaki 4 rakam; dışarıdan biri rastgele giremesin
var basladi: bool = false
var katilanlar: Dictionary = {}    # kod -> {anahtar, durum, cevaplar, bitis}
var sayfa: PackedByteArray


func _ready() -> void:
	sayfa = FileAccess.get_file_as_bytes("res://veri/katilim.html")
	for k in KAPILAR:
		if dinleyici.listen(k) == OK:
			kapi = k
			break
	durumu_oku()


func _exit_tree() -> void:
	dinleyici.stop()


# Bu bilgisayarın yerel ağ adresleri; Wi-Fi olanlar önce, sanal ağlar sonda
static func adresler() -> Array:
	var liste: Array = []
	for ag in IP.get_local_interfaces():
		var ad: String = (ag["friendly"] + ag["name"]).to_lower()
		var sira := 1
		if "wi-fi" in ad or "wifi" in ad or "wlan" in ad or "kablosuz" in ad:
			sira = 0
		if "virtual" in ad or "vethernet" in ad or "vmware" in ad or "docker" in ad:
			sira = 2
		for a in ag["addresses"]:
			var p: PackedStringArray = a.split(".")
			if p.size() == 4 and (p[0] == "192" or p[0] == "10" or (p[0] == "172" and int(p[1]) in range(16, 32))):
				liste.append([sira, a])
	liste.sort()
	return liste.map(func(x): return x[1])


func adres_yolu() -> String:
	return "/%s%s" % [Olcme.sube, parola]


# ---------------------------------------------------------------------
# DURUM (program kapanıp açılırsa telefonlar kaldığı yerden sürsün)
# ---------------------------------------------------------------------
func oturum_adi() -> String:
	return "%s %s %s %s" % [Olcme.sube, Olcme.asama, Olcme.form_no, Time.get_date_string_from_system()]


func durumu_oku() -> void:
	parola = "%04d" % randi_range(1000, 9999)
	if FileAccess.file_exists(DURUM_DOSYASI):
		var d = JSON.parse_string(FileAccess.get_file_as_string(DURUM_DOSYASI))
		if d is Dictionary and d.get("oturum", "") == oturum_adi():
			parola = d["parola"]
			basladi = d["basladi"]
			for kod in d["anahtarlar"]:
				kodu_ayir(kod, d["anahtarlar"][kod])
	durumu_yaz()


func durumu_yaz() -> void:
	var anahtarlar := {}
	for kod in katilanlar:
		anahtarlar[kod] = katilanlar[kod]["anahtar"]
	var dosya := FileAccess.open(DURUM_DOSYASI, FileAccess.WRITE)
	if dosya:
		dosya.store_string(JSON.stringify({"oturum": oturum_adi(), "parola": parola,
			"basladi": basladi, "anahtarlar": anahtarlar}))


func kodu_ayir(kod: String, anahtar: String) -> void:
	var bitti := not Olcme.sonuc_bul(kod, Olcme.asama).is_empty()
	katilanlar[kod] = {"anahtar": anahtar, "durum": "bitti" if bitti else "bekliyor",
		"cevaplar": [], "bitis": 0}


# Öğrenci telefon değiştirirse kod yeniden seçilebilsin (cevapları yarım testte durur)
func kodu_birak(kod: String) -> void:
	if katilanlar.has(kod) and katilanlar[kod]["durum"] == "cozuyor":
		yarimi_yaz(kod)
	katilanlar.erase(kod)
	durumu_yaz()


func testi_baslat() -> void:
	basladi = true
	durumu_yaz()


# ---------------------------------------------------------------------
# BAĞLANTILAR
# ---------------------------------------------------------------------
func _process(_delta: float) -> void:
	while dinleyici.is_connection_available():
		baglantilar.append({"hat": dinleyici.take_connection(), "tampon": PackedByteArray(),
			"cikis": PackedByteArray(), "zaman": Time.get_ticks_msec()})
	for b in baglantilar.duplicate():
		if baglantiyi_isle(b):
			baglantilar.erase(b)
	suresi_dolanlari_kaydet()


# İstek tamamlandıysa cevaplar; bağlantının işi bittiyse true döndürür
func baglantiyi_isle(b: Dictionary) -> bool:
	var hat: StreamPeerTCP = b["hat"]
	hat.poll()
	var yas: int = Time.get_ticks_msec() - b["zaman"]
	if hat.get_status() != StreamPeerTCP.STATUS_CONNECTED or yas > 10000:
		hat.disconnect_from_host()
		return true
	if not b["cikis"].is_empty():      # cevap hazır: ağın kaldırdığı kadarını gönder, kalanı sonraki karede
		b["cikis"] = b["cikis"].slice(hat.put_partial_data(b["cikis"])[1])
		if b["cikis"].is_empty():
			hat.disconnect_from_host()
			return true
		return false
	var gelen := hat.get_available_bytes()
	if gelen > 0:
		b["tampon"].append_array(hat.get_data(gelen)[1])
	if b["tampon"].size() > EN_BUYUK_ISTEK:
		hat.disconnect_from_host()
		return true
	# İstek = başlık satırları + boş satır + gövde
	var ayrac := -1
	var ham: PackedByteArray = b["tampon"]
	for i in range(0, ham.size() - 3):
		if ham[i] == 13 and ham[i + 1] == 10 and ham[i + 2] == 13 and ham[i + 3] == 10:
			ayrac = i
			break
	if ayrac < 0:
		return false
	var basliklar := ham.slice(0, ayrac).get_string_from_utf8().split("\r\n")
	var uzunluk := 0
	for s in basliklar:
		if s.to_lower().begins_with("content-length:"):
			uzunluk = int(s.get_slice(":", 1))
	if ham.size() < ayrac + 4 + uzunluk:
		return false
	var istek := basliklar[0].split(" ")
	if istek.size() < 2:
		hat.disconnect_from_host()
		return true
	b["cikis"] = cevapla(istek[0], istek[1], ham.slice(ayrac + 4, ayrac + 4 + uzunluk).get_string_from_utf8())
	return false


func paket(durum: String, tur: String, govde: PackedByteArray) -> PackedByteArray:
	var bas := "HTTP/1.1 %s\r\nContent-Type: %s\r\nContent-Length: %d\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n" % [durum, tur, govde.size()]
	return bas.to_utf8_buffer() + govde


func cevapla(yontem: String, yol: String, govde: String) -> PackedByteArray:
	yol = yol.get_slice("?", 0)
	if yontem == "GET" and yol == adres_yolu():
		return paket("200 OK", "text/html; charset=utf-8", sayfa)
	if yontem == "GET" and yol.begins_with(adres_yolu() + "/resim/"):
		var png := soru_resmi(int(yol.get_file()))
		return paket("404 Not Found" if png.is_empty() else "200 OK", "image/png", png)
	if yontem == "POST" and yol == adres_yolu() + "/istek":
		var veri = JSON.parse_string(govde)
		var sonuc := istegi_yap(veri) if veri is Dictionary else {"hata": "Anlaşılmadı"}
		return paket("200 OK", "application/json; charset=utf-8", JSON.stringify(sonuc).to_utf8_buffer())
	return paket("404 Not Found", "text/html; charset=utf-8", "<h1>Bu adres artık geçerli değil</h1><p>Tahtadaki QR kodu yeniden okutun.</p>".to_utf8_buffer())


func soru_resmi(no: int) -> PackedByteArray:
	if not basladi or no < 0 or no >= Olcme.sorular.size():
		return PackedByteArray()
	if not resimler.has(no):
		var resim: Texture2D = Veri.gorsel_yukle(Olcme.sorular[no]["gorsel"])
		resimler[no] = resim.get_image().save_png_to_buffer() if resim else PackedByteArray()
	return resimler[no]


# ---------------------------------------------------------------------
# TELEFONUN İSTEKLERİ
# ---------------------------------------------------------------------
func istegi_yap(v: Dictionary) -> Dictionary:
	var is_adi := str(v.get("is", ""))
	var kod := str(v.get("kod", ""))
	if is_adi == "kodlar":
		return {"grup": Olcme.sube, "asama": Olcme.ASAMALAR[Olcme.asama], "kodlar": bos_kodlar()}
	if is_adi == "katil":
		if not kod in bos_kodlar():
			return {"hata": "Bu kod dolu. Kodunu yanlış seçmiş olabilirsin; doğruysa öğretmenine söyle."}
		kodu_ayir(kod, Crypto.new().generate_random_bytes(8).hex_encode())
		durumu_yaz()
		return {"anahtar": katilanlar[kod]["anahtar"]}

	# Bundan sonrası yalnızca kodun sahibi olan telefona açık
	if not katilanlar.has(kod) or katilanlar[kod]["anahtar"] != str(v.get("anahtar", "")):
		return {"hata": "Yeniden katılman gerekiyor.", "yeniden": true}
	var k: Dictionary = katilanlar[kod]
	if is_adi == "durum":
		return {"durum": k["durum"], "basladi": basladi, "gorus": k["durum"] == "bitti" and gorus_bekleniyor(kod)}
	if is_adi == "sorular" and basladi and k["durum"] != "bitti":
		if k["durum"] == "bekliyor":
			teste_basla(kod)
		return {"sorular": Olcme.sorular.map(soru_paketi), "cevaplar": k["cevaplar"], "kalan": kalan_sn(kod)}
	if is_adi in ["kaydet", "bitir"] and k["durum"] == "bekliyor" and basladi:
		teste_basla(kod)      # bu program testin ortasında kapanıp açılmışsa
	if is_adi in ["kaydet", "bitir"] and k["durum"] == "cozuyor":
		if not cevaplar_gecerli(v.get("cevaplar")):
			return {"hata": "Cevaplar anlaşılamadı."}
		k["cevaplar"] = v["cevaplar"]
		if is_adi == "kaydet":
			yarimi_yaz(kod)
			return {"kalan": kalan_sn(kod)}
		return testi_bitir(kod)
	if is_adi == "bitir" and k["durum"] == "bitti":      # cevap telefona ulaşmadıysa yeniden sorabilir
		return {"bitti": true, "gorus": gorus_bekleniyor(kod)}
	if is_adi == "gorus" and k["durum"] == "bitti":
		var g = v.get("cevaplar")
		if g is Array and g.size() == 4 and gorus_bekleniyor(kod):
			Olcme.gorus_kaydet(kod, g.map(func(c): return str(c).left(300)))
		return {"tamam": true}
	return {"hata": "Şu an yapılamıyor."}


# Görüş formu gerekiyor ve bu öğrenci henüz doldurmadı mı?
func gorus_bekleniyor(kod: String) -> bool:
	return Olcme.gorus_istenir_mi(kod) and not Olcme.dosya_satirlari(Olcme.GORUS_DOSYASI).any(func(s): return s.get_slice(";", 1) == kod)


# Kimsenin almadığı ve bu testi henüz çözmemiş kodlar
func bos_kodlar() -> Array:
	var liste := Olcme.sonuclar()
	return Olcme.grup_kodlari().filter(func(kod): return not katilanlar.has(kod) and Olcme.sonuc_bul(kod, Olcme.asama, liste).is_empty())


# Telefona giden soru: DOĞRU CEVAP GÖNDERİLMEZ
func soru_paketi(s: Dictionary) -> Dictionary:
	return {"soru": s["soru"], "resim": s["gorsel"] != "", "a": s["a"], "b": s["b"], "c": s["c"], "d": s["d"]}


func cevaplar_gecerli(c) -> bool:
	return c is Array and c.size() == Olcme.sorular.size() and c.all(func(h): return h is String and h in ["a", "b", "c", "d", "-"])


func teste_basla(kod: String) -> void:
	var k: Dictionary = katilanlar[kod]
	var sure := Olcme.TEST_SURESI_DK * 60.0
	k["cevaplar"] = Olcme.sorular.map(func(_s): return "-")
	var yarim := Olcme.yarim_oku(kod)
	if not yarim.is_empty():
		k["cevaplar"] = yarim["cevaplar"]
		sure = yarim["kalan_sn"]
	k["bitis"] = Time.get_ticks_msec() + int(sure * 1000)
	k["durum"] = "cozuyor"
	yarimi_yaz(kod)


func kalan_sn(kod: String) -> int:
	return maxi(0, (katilanlar[kod]["bitis"] - Time.get_ticks_msec()) / 1000)


func yarimi_yaz(kod: String) -> void:
	Olcme.yarim_kaydet(kod, katilanlar[kod]["cevaplar"], kalan_sn(kod))


func testi_bitir(kod: String) -> Dictionary:
	var k: Dictionary = katilanlar[kod]
	var gecen := Olcme.TEST_SURESI_DK * 60 - kalan_sn(kod)
	if not Olcme.sonuc_kaydet(kod, Olcme.asama, k["cevaplar"], gecen, "telefon"):
		yarimi_yaz(kod)
		return {"hata": "Cevapların kaydedilemedi. Sayfayı kapatma, öğretmenini çağır."}
	Olcme.yarim_sil(kod)
	k["durum"] = "bitti"
	return {"bitti": true, "gorus": gorus_bekleniyor(kod)}


# Telefonun şarjı bitse bile süre dolunca son cevaplar kaydedilir (20 sn pay)
func suresi_dolanlari_kaydet() -> void:
	for kod in katilanlar:
		if katilanlar[kod]["durum"] == "cozuyor" and Time.get_ticks_msec() > katilanlar[kod]["bitis"] + 20000:
			if testi_bitir(kod).has("hata"):
				katilanlar[kod]["bitis"] = Time.get_ticks_msec() + 60000   # 1 dakika sonra yeniden dener
