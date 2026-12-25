# =====================================================================
# denetim.gd  -  VERİ VE OYUN AKIŞI DENETİMİ (öğretmen / öğrenci aracı)
# YZ beyanı: Bu dosya yapay zekâ desteğiyle hazırlandı.
#
# CSV dosyalarını değiştirdikten sonra çalıştırın. Komut satırından:
#   Godot_v4.7.2-stable_win64.exe --headless --path . --script res://araclar/denetim.gd
# Telefon ekranında denemek için sonuna boyut yazın:  ... denetim.gd -- 412x800
# Kontrol eder:
#   1. Her ilde 4 ürün, en az 2 miras alanı, her alanda en az 3 soru, görseller
#   2. Soru şıkları: aynı şık iki kez yazılmış mı? Doğru şık hep en uzun mu?
#   3. Bütün bir oyunu otomatik oynar (sipariş, ili bul, kapma, rota, soru, pişirme, kayıt)
#   4. 21 şehir sahnesinde lokanta ve miras panolarını, 5 yol sınavı türünü açar
# "SORUN" yazan satır yoksa her şey yolunda demektir.
# =====================================================================
extends SceneTree

var sorun := 0


func hata(metin: String) -> void:
	sorun += 1
	print("  SORUN: ", metin)


func _initialize() -> void:
	await process_frame
	var boyut := OS.get_cmdline_user_args()
	if boyut.size() > 0:
		root.size = Vector2i(int(boyut[0].get_slice("x", 0)), int(boyut[0].get_slice("x", 1)))
		await process_frame
	print("Ekran: ", root.size, " -> ", root.get_visible_rect().size)
	var V = root.get_node("Veri")
	var O = root.get_node("Oyun")
	var K = root.get_node("Kurallar")
	# Öğretmenin gerçek oyun kaydı bozulmasın: yedekle, sonunda geri koy
	var yedek := FileAccess.get_file_as_string(O.KAYIT_DOSYASI) if FileAccess.file_exists(O.KAYIT_DOSYASI) else ""

	print("=== 1. VERİ BÜTÜNLÜĞÜ ===")
	for p in V.oyun_illeri:
		var il: Dictionary = V.oyun_illeri[p]
		var alanlar: Array = V.ilin_alanlari(p)
		if il["malzemeler"].size() != K.URUN_SAYISI:
			hata("%s: %d ürün var (%d olmalı)" % [il["il"], il["malzemeler"].size(), K.URUN_SAYISI])
		if alanlar.size() < 2:
			hata("%s: %d miras alanı var (2 olmalı)" % [il["il"], alanlar.size()])
		for a in alanlar:
			var qs: Array = V.sorular.filter(func(s): return int(s["plaka"]) == p and s.get("alan", "") == a["alan"])
			if qs.size() < K.ALAN_SORU_HAKKI:
				hata("%s / %s: %d soru var" % [il["il"], a["alan"], qs.size()])
			if V.galeri(p, alanlar.find(a)).is_empty():
				hata("galeri boş: " + a["alan"])
			if V.yz_gorseli_mi(a.get("gorsel", "")):
				print("  not: '%s' görseli YZ çizimi (oyunda 'Temsili çizim' yazar). Gerçek fotoğrafla değiştirin." % a["alan"])
		if V.gorsel_yukle(il["gorsel"]) == null:
			hata("yemek görseli yok: " + il["gorsel"])

	print("=== 2. SORU ŞIKLARI ===")
	var uzun := 0
	for s in V.sorular:
		var sec := [s["a"], s["b"], s["c"], s["d"]]
		if not s["dogru"].to_lower() in ["a", "b", "c", "d"]:
			hata("geçersiz doğru harfi: " + s["soru"])
			continue
		var tekil := {}
		for x in sec:
			tekil[x] = 1
		if tekil.size() < 4:
			hata("aynı şık iki kez: " + s["soru"])
		var d: int = "abcd".find(s["dogru"].to_lower())
		var ikinci := 0
		for i in 4:
			if i != d:
				ikinci = maxi(ikinci, sec[i].length())
		if sec[d].length() > ikinci:
			uzun += 1
			if sec[d].length() > ikinci * 1.5 and sec[d].length() - ikinci > 8:
				print("  ipucu riski (doğru şık belirgin uzun): ", s["soru"])
	var oran := 100.0 * uzun / maxf(V.sorular.size(), 1)
	print("  Doğru şıkkın en uzun olduğu sorular: %d/%d (%%%.0f). Hedef: %%30'un altı." % [uzun, V.sorular.size(), oran])

	print("=== 3. OTOMATİK OYUN ===")
	O.yeni_oyun(3, true)
	var adim_toplam := 0
	var hamle := 0
	var bulunan := 0
	var kapilan := 0
	while not O.oyun_bitti and hamle < 100:
		hamle += 1
		var kartlar: Array = O.kart_cek()
		if kartlar.size() != K.KART_SAYISI:
			hata("kart sayısı %d" % kartlar.size())
		for p in kartlar:
			if O.maskeli_ad(p) == "" or (O.maskeli_ad(p) == V.oyun_illeri[p]["yemek"] and not V.oyun_illeri[p]["yemek"].begins_with("İskender")):
				hata("maske yok: " + V.oyun_illeri[p]["yemek"])
		O.siparis_sec(kartlar.pick_random())
		# İli bul: %60 ilk tıklamada bulur, yoksa bir komşuya tıklar
		var bulundu := false
		for deneme in K.BUL_HAKKI:
			var tik: int = O.hedef if randf() < 0.6 else V.iller[O.hedef]["komsular"][0]
			var r: Dictionary = O.bul_dene(tik)
			if r["dogru"]:
				bulundu = true
				bulunan += 1
				break
			if r["ipucu"] == "":
				hata("sıcak/soğuk ipucu boş")
		if not bulundu:
			for k in O.kapma_sirasi():
				if O.kapma_dene(k, O.hedef if randf() < 0.5 else 52)["dogru"]:
					kapilan += 1
					break
		# Rota: en kısa yol
		var en_kisa: int = O.mesafe(O.aktif()["konum"], O.hedef)
		var adim := 0
		while true:
			var yon: Array = O.en_kisa_yon(O.aktif()["konum"], O.hedef)
			if yon.is_empty():
				hata("rota bulunamadı %d -> %d" % [O.aktif()["konum"], O.hedef])
				break
			adim += 1
			if O.ilerle(yon[0]) == "vardi":
				break
		adim_toplam += adim
		if O.rota_puani(adim, en_kisa) <= 0:
			hata("en kısa rotaya bonus verilmedi")
		for sira in 2:
			var a: Dictionary = V.ilin_alanlari(O.hedef)[sira]
			while O.kalan_soru(a["alan"]) > 0 and O.alanin_eksik_urunu(O.aktif(), O.hedef, sira) != "":
				var s: Dictionary = V.soru_sec(O.hedef, a["alan"])
				O.cevap_ver(randf() < 0.75, a["alan"], sira, s["metin"])
		O.pisir()
		O.sirayi_devret()
	for o in O.siralama_tablosu():
		print("  Oyuncu %d: %d puan, %d yemek, %d ürün, %d damga" % [o["no"], O.puan(o), o["yemekler"].size(), O.malzeme_sayisi(o), o["damgalar"].size()])
	print("  %d hamle, ortalama rota %.1f il, %d bulundu, %d kapıldı" % [hamle, float(adim_toplam) / hamle, bulunan, kapilan])
	# 81 ilin bölgesi tanımlı mı?
	for p in V.iller:
		if V.il_bolgesi(p) == "":
			hata("bölgesi yok: %d" % p)
	for p in V.oyun_illeri:
		if V.il_bolgesi(p) != V.oyun_illeri[p]["bolge"]:
			hata("bölge uyuşmuyor: %s" % V.oyun_illeri[p]["il"])
	print("  Günün lezzeti: ", V.oyun_illeri[O.gunun_lezzeti()]["yemek"])
	if not O.oyun_bitti:
		hata("oyun bitmedi")

	print("=== 4. KAYIT / YÜKLEME ===")
	O.yeni_oyun(2, false)
	O.aktif()["dolap"][38] = ["Un", "Kıyma"]
	O.kaydet()
	var onceki: int = O.puan(O.aktif())
	O.oyuncular.clear()
	if not O.yukle():
		hata("kayıt yüklenemedi")
	elif O.puan(O.aktif()) != onceki or O.aktif()["dolap"].get(38, []).size() != 2:
		hata("yüklenen kayıt farklı")
	else:
		print("  kayıt -> yükleme tamam")

	print("=== 5. SAHNELER ===")
	for yol in ["res://sahneler/mutfak.tscn", "res://sahneler/harita_ekrani.tscn"]:
		var s = load(yol).instantiate()
		root.add_child(s)
		for i in 5:
			await process_frame
		print("  açıldı: ", yol)
		s.queue_free()
		await process_frame
	var sehir_sahne = load("res://sahneler/sehir.tscn")
	for p in V.oyun_illeri:
		O.yeni_oyun(2)
		O.hedef = p
		O.aktif()["konum"] = V.iller[p]["komsular"][0]
		O.ilerle(p)
		var s = sehir_sahne.instantiate()
		root.add_child(s)
		s.set_process(false)
		s.karakter.set_process(false)
		var portreler := []
		for durak in ["lokanta", "bati", "dogu"]:
			s.bulundugu_durak = durak
			if durak == "lokanta":
				s.lokanta_goster()
			else:
				s.alana_vardi(s.duraklar[durak])
			# İç içe kapların minimum boyutlarının yerleşmesini bekle.
			for kare in 5:
				await process_frame
			var portre = s.get_node("%Portre").texture
			if portre == null or portre in portreler:
				hata("%d / %s: aşçı ve iki gezgin için ayrı portreler bekleniyor" % [p, durak])
			portreler.append(portre)
			if s.gezi.gezgin.visible != (durak != "lokanta"):
				hata("%d / %s: gezgin çiziminin görünürlüğü yanlış" % [p, durak])
			var pano: Rect2 = s.get_node("%SagPanel").get_global_rect()
			for cubuk in ["UstCubuk", "AltCubuk"]:
				if pano.intersects(s.get_node("Arayuz/" + cubuk).get_global_rect()):
					hata("%d / %s: pano %s ile çakışıyor" % [p, durak, cubuk])
			if not root.get_visible_rect().encloses(pano):
				hata("%d / %s: pano ekran dışına taşıyor" % [p, durak])
			if durak == "lokanta":
				var liste: Rect2 = s.gezi.liste.get_global_rect()
				if s.gezi.liste.visible and (liste.intersects(pano) or liste.intersects(s.get_node("%AltCubuk").get_global_rect())):
					hata("%d: alışveriş listesi diğer panolarla çakışıyor" % p)
			else:
				s.soru_sor()
				for kare in 5:
					await process_frame
				if not root.get_visible_rect().encloses(s.sk_kart.get_global_rect()):
					hata("%d / %s: soru kartı ekran dışına taşıyor" % [p, durak])
				s.soru_katmanini_ac(false)
		s.queue_free()
		await process_frame
	print("  21 şehir, 63 bilgi panosu ve 42 soru kartı açıldı")
	O.yeni_oyun(2)
	O.hedef = 27
	for tur in ["sirala", "rota", "eslestir", "ikili", "harita"]:
		var y = PanelContainer.new()
		y.set_script(load("res://betikler/yol_oyunu.gd"))
		root.add_child(y)
		y.baslat(tur, "")
		y.queue_free()
	print("  5 yol sınavı türü açıldı")
	await process_frame
	# Deneme hamleleri öğretmen kayıtlarına karışmasın
	DirAccess.remove_absolute(root.get_node("Kayit").dosya_yolu)
	if yedek != "":
		FileAccess.open(O.KAYIT_DOSYASI, FileAccess.WRITE).store_string(yedek)
	else:
		DirAccess.remove_absolute(O.KAYIT_DOSYASI)
	print("=== SONUÇ: %d SORUN ===" % sorun)
	quit(1 if sorun > 0 else 0)
