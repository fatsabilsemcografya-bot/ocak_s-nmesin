# =====================================================================
# uygulama.gd  -  ÖĞRENCİ GİRİŞ EKRANI (program açılınca ilk bu gelir)
# Yazan: Öğrenci __
# YZ beyanı: Bu dosyanın ilk iskeleti yapay zekâ desteğiyle hazırlandı.
#
# Öğretmenin seçtiği aşamaya göre:
#   aşama yok            -> doğrudan mutfağa (serbest oyun)
#   ön/son test, kalıcı. -> öğrenci kodunu seçer, onaylar, test başlar
#   oyun                 -> bu bilgisayarda oynayacak 2-4 kod seçilir
#   harita etkinliği     -> oyunsuz etkinlik açılır (kontrol grubu)
# =====================================================================
extends Control

var secilenler: Array = []      # oyun aşamasında seçilen kodlar (seçim sırası = oyuncu sırası)
var kod_dugmeleri: Dictionary = {}
var secim_yazisi: Label
var basla_dugmesi: Button


func _ready() -> void:
	if Olcme.asama == "":
		get_tree().change_scene_to_file.call_deferred("res://sahneler/mutfak.tscn")
		return
	Ses.ortam("")
	Form.zemin_yap(self)
	if Olcme.asama in Olcme.TESTLER:
		kod_ekrani("Kodunu seç", "Öğretmeninin sana verdiği koda tıkla. ✓ işaretli kodlar bu testi bitirdi.")
	elif Olcme.asama == "oyun":
		oyun_ekrani()
	else:
		etkinlik_ekrani()
	ogretmen_dugmesi()


func ogretmen_dugmesi() -> void:
	var d := Form.dugme("🎓 Öğretmen", Form.GRI, func(): get_tree().change_scene_to_file("res://sahneler/ogretmen.tscn"), 15)
	d.custom_minimum_size = Vector2(130, 36)
	d.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	d.offset_left = -144
	d.offset_right = -14
	d.offset_top = 12
	d.offset_bottom = 48
	add_child(d)


# Başlık + 40 kodluk ızgara. Kutuyu döndürür ki altına düğme eklenebilsin.
func kod_ekrani(baslik: String, aciklama: String) -> VBoxContainer:
	var kutu := Form.kart(self, 980)
	kutu.add_child(Form.yazi("%s  ·  %s Grubu" % [Olcme.ASAMALAR[Olcme.asama], Olcme.sube], 20, Form.TURUNCU))
	kutu.add_child(Form.yazi(baslik, 34))
	kutu.add_child(Form.yazi(aciklama, 19))
	var izgara := GridContainer.new()
	izgara.columns = 10
	izgara.add_theme_constant_override("h_separation", 8)
	izgara.add_theme_constant_override("v_separation", 8)
	kutu.add_child(izgara)
	var liste := Olcme.sonuclar()
	for kod in Olcme.grup_kodlari():
		var bitti: bool = Olcme.asama in Olcme.TESTLER and not Olcme.sonuc_bul(kod, Olcme.asama, liste).is_empty()
		var d := Form.dugme(kod + (" ✓" if bitti else ""), Color.WHITE, kod_tiklandi.bind(kod))
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		d.custom_minimum_size = Vector2(0, 54)
		d.disabled = bitti
		izgara.add_child(d)
		kod_dugmeleri[kod] = d
	return kutu


func kod_tiklandi(kod: String) -> void:
	if Olcme.asama == "oyun":
		oyuncu_sec(kod)
		return
	Form.sor(self, "Senin kodun %s mi?" % kod,
		"%d soru var, süren %d dakika. Bu test not için değildir. Bilmediğin soruyu boş bırakabilir, istediğin soruya geri dönebilirsin. Lütfen kimseye sormadan kendin çöz." % [
			Olcme.sorular.size(), Olcme.TEST_SURESI_DK],
		[["Hayır, geri dön", Form.GRI, func(): pass],
		["Evet, teste başla ▶", Form.YESIL, func():
			Olcme.aktif_kod = kod
			get_tree().change_scene_to_file("res://sahneler/test_ekrani.tscn")]])


# --- OYUN AŞAMASI ------------------------------------------------------
func oyun_ekrani() -> void:
	var kutu := kod_ekrani("Bu bilgisayarda kimler oynayacak?", "2, 3 ya da 4 kod seçin. İlk seçtiğiniz kod Oyuncu 1 olur.")
	secim_yazisi = Form.yazi("", 21, Form.MAVI)
	kutu.add_child(secim_yazisi)
	basla_dugmesi = Form.dugme("🎲 Yeni oyuna başla (ders modu)", Form.YESIL, yeni_oyuna_basla, 22)
	kutu.add_child(basla_dugmesi)
	# Önceki derste yarım kalan oyun, aynı öğrencilerle sürdürülebilir
	if Oyun.kayit_var_mi() and not Olcme.oyuncu_kodlari.is_empty():
		kutu.add_child(Form.dugme("▶ Yarım kalan oyuna devam: %s  (%s)" % [
			", ".join(Olcme.oyuncu_kodlari), Oyun.kayit_ozeti()], Form.MAVI, oyuna_devam, 18))
	secimi_yaz()


func oyuncu_sec(kod: String) -> void:
	if kod in secilenler:
		secilenler.erase(kod)
	elif secilenler.size() < 4:
		secilenler.append(kod)
	secimi_yaz()


func secimi_yaz() -> void:
	for kod in kod_dugmeleri:
		Form.boya(kod_dugmeleri[kod], Form.TURUNCU if kod in secilenler else Color.WHITE)
	var parcalar: Array = []
	for i in secilenler.size():
		parcalar.append("%s: %s" % [Oyun.oyuncu_adi(i), secilenler[i]])
	secim_yazisi.text = "   ".join(parcalar) if not parcalar.is_empty() else "Henüz kimse seçilmedi."
	basla_dugmesi.disabled = secilenler.size() < 2


func yeni_oyuna_basla() -> void:
	Olcme.oyuncu_kodlari = secilenler.duplicate()
	Olcme.ayarlari_kaydet()
	Oyun.yeni_oyun(secilenler.size(), true)
	get_tree().change_scene_to_file("res://sahneler/mutfak.tscn")


func oyuna_devam() -> void:
	if Oyun.yukle():
		get_tree().change_scene_to_file("res://sahneler/mutfak.tscn")


# --- OYUNSUZ HARİTA ETKİNLİĞİ (kontrol grubu) ----------------------------
func etkinlik_ekrani() -> void:
	var kutu := Form.kart(self, 760)
	kutu.add_child(Form.yazi("HARİTA ETKİNLİĞİ  ·  %s Grubu" % Olcme.sube, 20, Form.TURUNCU))
	kutu.add_child(Form.yazi("Türkiye'nin Lezzet ve Miras Haritası", 34))
	kutu.add_child(Form.yazi("Haritada 21 il sarı renkte. Bir ile tıklayınca yemeğini, malzemelerini, miras alanlarını ve komşularını görürsünüz. Öğrendiklerinizi çalışma yaprağınıza yazın.", 20))
	kutu.add_child(Form.dugme("Haritayı aç", Form.YESIL, func(): get_tree().change_scene_to_file("res://sahneler/harita_etkinligi.tscn"), 24))
