# =====================================================================
# test_ekrani.gd  -  BAŞARI TESTİ (ön test, son test ve kalıcılık aynı test)
# Yazan: Öğrenci __
# YZ beyanı: Bu dosyanın ilk iskeleti yapay zekâ desteğiyle hazırlandı.
#
# Sorular veri/test_sorulari.csv dosyasından gelir, sırası ve şıkları HERKESTE
# aynıdır (kâğıt testle birebir aynı olsun diye karıştırılmaz).
# Test bitince doğru sayısı öğrenciye GÖSTERİLMEZ: aynı test tekrar
# uygulanacağı için cevaplar öğrenilmemelidir.
# =====================================================================
extends Control

const HARFLER := ["a", "b", "c", "d"]

var cevaplar: Array = []        # her soru için "a".."d" ya da "-" (boş)
var soru_no: int = 0            # ekrandaki soru (0'dan başlar)
var kalan_sn: float = 0.0
var kayit_sayaci: float = 0.0
var bitti: bool = false

var sure_yazisi: Label
var soru_yazisi: Label
var bolum_yazisi: Label
var resim: TextureRect
var secenek_dugmeleri: Array = []
var numara_dugmeleri: Array = []
var onceki_dugmesi: Button
var sonraki_dugmesi: Button


func _ready() -> void:
	kalan_sn = Olcme.TEST_SURESI_DK * 60.0
	cevaplar.resize(Olcme.sorular.size())
	cevaplar.fill("-")
	# Yarım kalan test varsa cevaplar ve süre kaldığı yerden devam eder
	var yarim := Olcme.yarim_oku(Olcme.aktif_kod)
	if not yarim.is_empty():
		cevaplar = yarim["cevaplar"]
		kalan_sn = yarim["kalan_sn"]
	ekrani_kur()
	soruyu_goster(0)


func ekrani_kur() -> void:
	Form.zemin_yap(self)
	var kenar := MarginContainer.new()
	kenar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for yon in ["left", "right", "top", "bottom"]:
		kenar.add_theme_constant_override("margin_" + yon, 18)
	add_child(kenar)
	var sutun := VBoxContainer.new()
	sutun.add_theme_constant_override("separation", 10)
	kenar.add_child(sutun)

	# Üst satır: kod, test adı, süre
	var ust := HBoxContainer.new()
	sutun.add_child(ust)
	ust.add_child(Afis.cip("Kod: %s   ·   %s" % [Olcme.aktif_kod, Olcme.ASAMALAR[Olcme.asama]], 22, Form.KOYU))
	var bosluk := Control.new()
	bosluk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ust.add_child(bosluk)
	sure_yazisi = Afis.cip("", 24, Form.KOYU)
	ust.add_child(sure_yazisi)

	# Soru numaraları: cevaplananlar yeşil, ekrandaki turuncu
	var numaralar := HBoxContainer.new()
	numaralar.add_theme_constant_override("separation", 5)
	sutun.add_child(numaralar)
	for i in Olcme.sorular.size():
		var d := Form.dugme(str(i + 1), Color.WHITE, soruyu_goster.bind(i), 17)
		d.custom_minimum_size = Vector2(0, 38)
		d.set_meta("boyu_sabit", true)
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		numaralar.add_child(d)
		numara_dugmeleri.append(d)

	# Soru kartı
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Form.stil(Form.KREM, Form.TURUNCU, 3))
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sutun.add_child(panel)
	var kart := VBoxContainer.new()
	kart.add_theme_constant_override("separation", 10)
	kart.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(kart)
	bolum_yazisi = Form.yazi("", 17, Form.TURUNCU, true)
	kart.add_child(bolum_yazisi)
	soru_yazisi = Form.yazi("", 26, Form.KOYU, true)
	kart.add_child(soru_yazisi)
	resim = TextureRect.new()
	resim.custom_minimum_size = Vector2(0, 250)
	resim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	resim.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	kart.add_child(resim)
	var secenekler := GridContainer.new()
	secenekler.columns = 2
	secenekler.add_theme_constant_override("h_separation", 12)
	secenekler.add_theme_constant_override("v_separation", 10)
	kart.add_child(secenekler)
	for harf in HARFLER:
		var d := Form.dugme("", Color.WHITE, cevapla.bind(harf), 21)
		d.alignment = HORIZONTAL_ALIGNMENT_LEFT
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		d.custom_minimum_size = Vector2(0, 74)
		secenekler.add_child(d)
		secenek_dugmeleri.append(d)

	# Alt satır
	var alt := HBoxContainer.new()
	alt.add_theme_constant_override("separation", 12)
	sutun.add_child(alt)
	onceki_dugmesi = Form.dugme("◀ Önceki", Form.MAVI, func(): soruyu_goster(soru_no - 1))
	sonraki_dugmesi = Form.dugme("Sonraki ▶", Form.MAVI, func(): soruyu_goster(soru_no + 1))
	var bitir := Form.dugme("Testi bitir", Form.YESIL, bitirmeyi_sor)
	for d in [onceki_dugmesi, sonraki_dugmesi, bitir]:
		d.set_meta("boyu_sabit", true)     # 48 birim; daha yüksek olursa resimli sorular sığmaz
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		alt.add_child(d)


func _process(delta: float) -> void:
	if bitti:
		return
	kalan_sn -= delta
	sure_yazisi.text = "⏱ %02d:%02d" % [maxi(0, int(kalan_sn)) / 60, maxi(0, int(kalan_sn)) % 60]
	sure_yazisi.add_theme_color_override("font_color", Form.KIRMIZI if kalan_sn < 300 else Form.KOYU)
	kayit_sayaci += delta
	if kayit_sayaci > 10.0:
		kayit_sayaci = 0.0
		Olcme.yarim_kaydet(Olcme.aktif_kod, cevaplar, kalan_sn)
	if kalan_sn <= 0:
		testi_bitir()


func soruyu_goster(yeni_no: int) -> void:
	soru_no = clampi(yeni_no, 0, Olcme.sorular.size() - 1)
	var s: Dictionary = Olcme.sorular[soru_no]
	bolum_yazisi.text = "SORU %d / %d" % [soru_no + 1, Olcme.sorular.size()]
	soru_yazisi.text = s["soru"]
	resim.texture = Veri.gorsel_yukle(s["gorsel"])
	resim.visible = resim.texture != null
	for i in 4:
		secenek_dugmeleri[i].text = "%s)  %s" % [HARFLER[i].to_upper(), s[HARFLER[i]]]
	onceki_dugmesi.disabled = soru_no == 0
	sonraki_dugmesi.disabled = soru_no == Olcme.sorular.size() - 1
	renkleri_yenile()


# Aynı şıkka ikinci kez tıklamak cevabı siler (boş bırakmak için).
func cevapla(harf: String) -> void:
	cevaplar[soru_no] = "-" if cevaplar[soru_no] == harf else harf
	Olcme.yarim_kaydet(Olcme.aktif_kod, cevaplar, kalan_sn)
	renkleri_yenile()


func renkleri_yenile() -> void:
	for i in 4:
		Form.boya(secenek_dugmeleri[i], Form.TURUNCU if cevaplar[soru_no] == HARFLER[i] else Color.WHITE)
	for i in numara_dugmeleri.size():
		var renk := Form.YESIL if cevaplar[i] != "-" else Color.WHITE
		Form.boya(numara_dugmeleri[i], Form.TURUNCU if i == soru_no else renk)


func bitirmeyi_sor() -> void:
	var bos := cevaplar.count("-")
	var metin := "Bütün soruları cevapladın. Testi bitirince geri dönemezsin."
	if bos > 0:
		metin = "%d soruyu boş bıraktın (üstte beyaz olanlar). Testi bitirince geri dönemezsin." % bos
	Form.sor(self, "Testi bitiriyor musun?", metin, [
		["Sorulara dön", Form.GRI, func(): pass],
		["Evet, bitir", Form.YESIL, testi_bitir]])


func testi_bitir() -> void:
	if bitti:
		return
	bitti = true
	var gecen := int(Olcme.TEST_SURESI_DK * 60.0 - maxf(kalan_sn, 0.0))
	if not Olcme.sonuc_kaydet(Olcme.aktif_kod, Olcme.asama, cevaplar, gecen):
		# Cevaplar silinmez: yarım test dosyasında durur
		Olcme.yarim_kaydet(Olcme.aktif_kod, cevaplar, maxf(kalan_sn, 60.0))
		son_ekran("Cevapların kaydedilemedi", "Lütfen hiçbir şeyi kapatma ve öğretmenini çağır. Cevapların bu bilgisayarda duruyor.")
		return
	Olcme.yarim_sil(Olcme.aktif_kod)
	if Olcme.gorus_istenir_mi(Olcme.aktif_kod):
		gorus_formu()
	else:
		son_ekran("Teşekkürler!", "Cevapların kaydedildi. Sessizce yerinden kalkabilirsin.")


func ekrani_temizle() -> void:
	for c in get_children():
		c.queue_free()
	Form.zemin_yap(self)


func son_ekran(baslik: String, metin: String) -> void:
	ekrani_temizle()
	var kutu := Form.kart(self, 640)
	kutu.add_child(Form.yazi(baslik, 38))
	kutu.add_child(Form.yazi(metin, 21))
	kutu.add_child(Form.dugme("Sıradaki öğrenci ▶", Form.MAVI, func(): get_tree().change_scene_to_file("res://sahneler/uygulama.tscn")))


# --- GÖRÜŞ FORMU (yalnızca oyun grubu, son testten sonra) -----------------
const GORUS_SORULARI := [
	"Oyunda en çok ne öğrendin?",
	"Oyunda zorlandığın bir yer oldu mu? Neresi?",
	"Yemeğin ilini haritada bularak puan kazanmak sence adil miydi? Neden?",
	"Bu oyunu bir arkadaşına önerir misin? Neden?",
]


func gorus_formu() -> void:
	ekrani_temizle()
	var kutu := Form.kart(self, 900)
	kutu.add_child(Form.yazi("Test bitti. Şimdi sıra senin görüşünde!", 30))
	kutu.add_child(Form.yazi("Adını yazma. Doğru ya da yanlış cevap yoktur.", 18))
	var alanlar: Array = []
	for soru in GORUS_SORULARI:
		kutu.add_child(Form.yazi(soru, 20, Form.KOYU, true))
		var alan := Form.yazi_alani(19)
		alan.max_length = 300
		kutu.add_child(alan)
		alanlar.append(alan)
	kutu.add_child(Form.dugme("Gönder", Form.YESIL, func():
		Olcme.gorus_kaydet(Olcme.aktif_kod, alanlar.map(func(a): return a.text))
		son_ekran("Teşekkürler!", "Cevapların ve görüşlerin kaydedildi. Sessizce yerinden kalkabilirsin.")))
	alanlar[0].grab_focus()
