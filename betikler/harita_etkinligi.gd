# =====================================================================
# harita_etkinligi.gd  -  OYUNSUZ HARİTA ETKİNLİĞİ (kontrol grubu)
# Yazan: Öğrenci __
# YZ beyanı: Bu dosyanın ilk iskeleti yapay zekâ desteğiyle hazırlandı.
#
# Kontrol grubu oyundaki AYNI 21 ili ve AYNI bilgileri görür; ama puan, yarış,
# sipariş ve soru yoktur. İle tıklanır, bilgi okunur, çalışma yaprağı doldurulur.
# =====================================================================
extends Node3D

@onready var harita = %Harita

var bakilanlar: Array = []
var sayac: Label
var icerik: VBoxContainer
var kaydirma: ScrollContainer


func _ready() -> void:
	# Başka bir oyundan kalan piyonlar haritada görünmesin (otomatik oyun kaydı silinmez)
	if not Oyun.oyuncular.is_empty():
		Oyun.oyuncular.clear()
		get_tree().reload_current_scene.call_deferred()
		return
	arayuzu_kur()
	harita.altlik = Veri.oyun_illeri.keys()
	harita.yenile()
	harita.durak_pullari[Kurallar.BASLANGIC_PLAKA].visible = false   # "başlangıç hanesi" oyuna ait
	# Sağdaki bilgi panosu haritanın doğusunu kapatmasın diye kamera sağa bakar
	harita.pay_sag = 440.0
	harita.pay_yan = 14.0
	harita.ad_siniri = 40.0      # etkinlikte il adları açılışta da okunur
	Ekran.izle(self, harita.kamerayi_yenile)
	harita.il_tiklandi.connect(il_goster)
	harita.yakinlik_dugmelerini_kur(%Arayuz, true)
	harita.yakinlik_kutusu.vertical = false      # sağdaki pano açıkken batı illerini kapatmasın
	Ekran.yerles(harita.yakinlik_kutusu, Rect2(0, 1, 0, 0), 330, -92, 520, -34)


func arayuzu_kur() -> void:
	var ust := PanelContainer.new()
	ust.add_theme_stylebox_override("panel", Form.stil(Form.KREM, Form.TURUNCU, 2))
	ust.position = Vector2(14, 14)
	%Arayuz.add_child(ust)
	var satir := HBoxContainer.new()
	satir.add_theme_constant_override("separation", 16)
	ust.add_child(satir)
	sayac = Afis.cip("", 20, Form.KOYU)
	satir.add_child(sayac)
	satir.add_child(Form.dugme("Etkinliği kapat", Form.GRI, func(): get_tree().change_scene_to_file("res://sahneler/uygulama.tscn"), 16))
	sayaci_yaz()

	var pano := PanelContainer.new()
	pano.add_theme_stylebox_override("panel", Form.stil(Form.KREM, Form.TURUNCU, 3))
	pano.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	pano.offset_left = -440
	pano.offset_right = -12
	pano.offset_top = 12
	pano.offset_bottom = -12
	%Arayuz.add_child(pano)
	kaydirma = ScrollContainer.new()
	kaydirma.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pano.add_child(kaydirma)
	icerik = VBoxContainer.new()
	icerik.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	icerik.add_theme_constant_override("separation", 8)
	kaydirma.add_child(icerik)
	icerik.add_child(Form.yazi("Bir ile tıklayın", 28))
	icerik.add_child(Form.yazi("Sarı 21 ilin yemeğini, malzemelerini ve miras alanlarını burada okuyabilirsiniz. Öteki illerde ilin adı ve komşuları yazar.\n\nFare: tekerlek yakınlaştırır, basılı tutup sürüklemek haritayı kaydırır.\nDokunmatik ekran: tek parmak kaydırır, iki parmak yakınlaştırır. İki ilin arasına dokunursanız harita büyür; sonra ilin üstüne dokunun.", 18, Form.KOYU, true))


func sayaci_yaz() -> void:
	sayac.text = "İncelenen il: %d / %d" % [bakilanlar.size(), Veri.oyun_illeri.size()]


func il_goster(plaka: int) -> void:
	harita.hedef = plaka
	harita.yenile()
	kaydirma.scroll_vertical = 0
	for c in icerik.get_children():
		c.queue_free()
	var komsular: Array = Veri.iller[plaka]["komsular"].map(func(k): return Veri.iller[k]["ad"])
	icerik.add_child(Form.yazi(Veri.iller[plaka]["ad"], 32, Form.TURUNCU))
	if not Veri.oyun_illeri.has(plaka):
		icerik.add_child(Form.yazi("Komşu iller: " + ", ".join(komsular), 18, Form.KOYU, true))
		return
	if not plaka in bakilanlar:
		bakilanlar.append(plaka)
		sayaci_yaz()
		Kayit.yaz(0, "harita_inceleme", Veri.iller[plaka]["ad"], Olcme.sube)
	var il: Dictionary = Veri.oyun_illeri[plaka]
	icerik.add_child(Form.yazi("%s Bölgesi\nKomşu iller: %s" % [il["bolge"], ", ".join(komsular)], 18, Form.KOYU, true))
	bilgi_ekle("" + il["yemek"], il["gorsel"], "Malzemeler: %s\n%s" % [", ".join(il["malzemeler"]), il["bilgi"]])
	for alan in Veri.ilin_alanlari(plaka):
		bilgi_ekle("%s (%s)" % [alan["alan"], alan["tur"].to_lower()], alan["gorsel"], alan["rehber"])


func bilgi_ekle(baslik: String, gorsel: String, metin: String) -> void:
	icerik.add_child(Form.yazi(baslik, 22, Form.MAVI, true))
	var foto := Veri.gorsel_yukle(gorsel)
	if foto:
		var r := TextureRect.new()
		r.texture = foto
		r.custom_minimum_size = Vector2(0, 170)
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icerik.add_child(r)
		# Lisans gereği: fotoğrafın sahibi, yapay görselde "temsili çizim" uyarısı
		icerik.add_child(Form.yazi(Veri.gorsel_kaynagi(gorsel), 12, Form.GRI))
	icerik.add_child(Form.yazi(metin, 18, Form.KOYU, true))
