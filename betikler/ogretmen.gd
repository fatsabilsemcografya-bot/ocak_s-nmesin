# =====================================================================
# ogretmen.gd  -  ÖĞRETMEN PANELİ
# Yazan: Öğrenci __
# YZ beyanı: Bu dosyanın ilk iskeleti yapay zekâ desteğiyle hazırlandı.
#
# Solda  : aşama ve şube seçilir, uygulama başlatılır.
# Sağda  : bu bilgisayardaki (ve eklenen) sonuçlar öğrenci öğrenci görünür.
# Altta  : sonuçları USB belleğe kaydet, başka bilgisayarın sonuçlarını ekle,
#          kâğıtta çözülen testi gir, seçili testi sil.
# Şifre: ilk açılışta öğretmen belirler (olcme.gd -> ÖĞRETMEN ŞİFRESİ)
# =====================================================================
extends Control

# Tablodaki sütunlar -> hangi test (silmek için tıklanan sütundan anlaşılır)
const SUTUNLAR := ["Kod", "Ön A", "Ön B", "Son A", "Son B", "Kalıcı A", "Kalıcı B", "Kazanım"]
const TUR_ADLARI := {"": "Kura bekliyor", "oyun": "Deney", "kontrol": "Kontrol", "pilot": "Soru deneme"}
const SUTUN_TESTI := {1: "on", 2: "on", 3: "son", 4: "son", 5: "kalici", 6: "kalici"}

var tablo: Tree
var ozet_yazisi: Label
var durum_yazisi: Label
var asama_dugmeleri: Dictionary = {}
var sube_dugmeleri: Dictionary = {}
var qr_dugmesi: Button
var basla_dugmesi: Button
var secilen_asama: String = ""
var dosya_penceresi: FileDialog = null


func _ready() -> void:
	Ses.ortam("")
	secilen_asama = Olcme.asama
	Form.zemin_yap(self)
	sifre_ekrani()


# ---------------------------------------------------------------------
# ŞİFRE
# ---------------------------------------------------------------------
func sifre_ekrani() -> void:
	if not Olcme.sifre_var_mi():
		sifre_belirleme_ekrani(self, geri_don, paneli_kur)
		return
	var kutu := Form.kart(self, 460)
	kutu.add_child(Form.yazi("🎓 Öğretmen paneli", 30))
	var uyari := Form.yazi("Şifreyi yazın.", 18)
	kutu.add_child(uyari)
	var alan := sifre_alani(kutu)
	var dene := func(_metin: String = ""):
		if Olcme.sifre_dogru_mu(alan.text):
			paneli_kur()
		else:
			alan.text = ""
			uyari.text = "Şifre yanlış. Unuttuysanız öğretmen yönergesine bakın."
	alan.text_submitted.connect(dene)
	kutu.add_child(Form.dugme("Giriş", Form.YESIL, dene))
	kutu.add_child(Form.dugme("Geri dön", Form.GRI, geri_don, 16))
	alan.grab_focus()


func sifre_alani(kutu: Control, ipucu: String = "") -> LineEdit:
	var alan := Form.yazi_alani(24, ipucu)
	alan.secret = true
	alan.alignment = HORIZONTAL_ALIGNMENT_CENTER
	kutu.add_child(alan)
	return alan


# İlk açılışta ve "Şifreyi değiştir" düğmesinde kullanılır.
func sifre_belirleme_ekrani(ust: Control, vazgec: Callable, bitince: Callable) -> void:
	var kutu := Form.kart(ust, 560)
	kutu.add_child(Form.yazi("🎓 Öğretmen şifresi belirleyin", 28))
	kutu.add_child(Form.yazi("Bu şifre yalnızca bu bilgisayarda geçerlidir. En az %d karakter olsun ve öğrencilerle paylaşmayın." % Olcme.EN_KISA_SIFRE, 18))
	var alan := sifre_alani(kutu, "Yeni şifre")
	var tekrar := sifre_alani(kutu, "Yeni şifre (tekrar)")
	var uyari := Form.yazi(" ", 17, Form.KIRMIZI)
	kutu.add_child(uyari)
	var kaydet := func(_metin: String = ""):
		if alan.text.length() < Olcme.EN_KISA_SIFRE:
			uyari.text = "Şifre en az %d karakter olmalı." % Olcme.EN_KISA_SIFRE
		elif alan.text != tekrar.text:
			uyari.text = "İki şifre aynı değil."
		elif not Olcme.sifre_belirle(alan.text):
			uyari.text = "Şifre kaydedilemedi."
		else:
			bitince.call()
	alan.text_submitted.connect(func(_metin: String): tekrar.grab_focus())
	tekrar.text_submitted.connect(kaydet)
	kutu.add_child(Form.dugme("Şifreyi kaydet", Form.YESIL, kaydet))
	kutu.add_child(Form.dugme("Vazgeç", Form.GRI, vazgec, 16))
	alan.grab_focus()


func sifreyi_degistir() -> void:
	var perde := ColorRect.new()
	perde.color = Color(0, 0, 0, 0.55)
	perde.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(perde)
	sifre_belirleme_ekrani(perde, perde.queue_free, func():
		perde.queue_free()
		bilgi("Şifre değişti", "Yeni şifre bu bilgisayarda geçerli."))


func geri_don() -> void:
	get_tree().change_scene_to_file("res://sahneler/uygulama.tscn")


# ---------------------------------------------------------------------
# PANEL
# ---------------------------------------------------------------------
func paneli_kur() -> void:
	for c in get_children():
		c.queue_free()
	Form.zemin_yap(self)
	var kenar := MarginContainer.new()
	kenar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for yon in ["left", "right", "top", "bottom"]:
		kenar.add_theme_constant_override("margin_" + yon, 14)
	add_child(kenar)
	var satir := HBoxContainer.new()
	satir.add_theme_constant_override("separation", 14)
	kenar.add_child(satir)
	sol_taraf(satir)
	sag_taraf(satir)
	secimleri_yenile()
	tabloyu_doldur()


func bolum(ust: Control, baslik: String) -> VBoxContainer:
	var kutu := VBoxContainer.new()
	kutu.add_theme_constant_override("separation", 6)
	kutu.add_child(Form.yazi(baslik, 18, Form.TURUNCU, true))
	ust.add_child(kutu)
	return kutu


func sol_taraf(satir: HBoxContainer) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Form.stil(Form.KREM, Form.TURUNCU, 3))
	panel.custom_minimum_size = Vector2(400, 0)
	satir.add_child(panel)
	var sol := VBoxContainer.new()
	sol.add_theme_constant_override("separation", 12)
	panel.add_child(sol)
	sol.add_child(Form.yazi("🎓 Öğretmen paneli", 26))

	var b1 := bolum(sol, "1. Test grubu")
	var s1 := HBoxContainer.new()
	b1.add_child(s1)
	for harf in Olcme.SUBELER + [Olcme.PILOT]:
		var d := Form.dugme(sube_adi(harf), Color.WHITE, func():
			Olcme.sube = harf
			secimleri_yenile(), 18)
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s1.add_child(d)
		sube_dugmeleri[harf] = d

	b1.add_child(Form.dugme("Grubu oluştur / ayarla", Form.MAVI, grubu_ayarla, 16))

	var b2 := bolum(sol, "2. Aşama")
	var izgara := GridContainer.new()
	izgara.columns = 2
	b2.add_child(izgara)
	var secenekler: Dictionary = Olcme.ASAMALAR.duplicate()
	secenekler[""] = "SERBEST OYUN"
	for a in secenekler:
		var d := Form.dugme(secenekler[a], Color.WHITE, func():
			secilen_asama = a
			secimleri_yenile(), 16)
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		d.custom_minimum_size = Vector2(0, 44)
		izgara.add_child(d)
		asama_dugmeleri[a] = d

	basla_dugmesi = Form.dugme("", Form.YESIL, baslat.bind("res://sahneler/uygulama.tscn"), 21)
	basla_dugmesi.custom_minimum_size = Vector2(0, 56)
	basla_dugmesi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bolum(sol, "3. Nasıl katılacaklar?").add_child(basla_dugmesi)
	qr_dugmesi = Form.dugme("Telefonla, QR kodla katılsınlar", Form.MAVI, baslat.bind("res://sahneler/katilim.tscn"), 19)
	qr_dugmesi.custom_minimum_size = Vector2(0, 50)
	sol.add_child(qr_dugmesi)
	durum_yazisi = Form.yazi("", 15, Form.KOYU, true)
	sol.add_child(durum_yazisi)


func sube_adi(harf: String) -> String:
	return "Pilot" if harf == Olcme.PILOT else harf + " Grubu"


func secimleri_yenile() -> void:
	for harf in sube_dugmeleri:
		Form.boya(sube_dugmeleri[harf], Form.TURUNCU if harf == Olcme.sube else Color.WHITE)
		sube_dugmeleri[harf].text = "%s\n%s · %d kişi" % [sube_adi(harf), TUR_ADLARI[Olcme.grup_adi(harf)], Olcme.ogrenci_sayisi.get(harf, Olcme.EN_COK_OGRENCI)]
	for a in asama_dugmeleri:
		Form.boya(asama_dugmeleri[a], Form.TURUNCU if a == secilen_asama else Color.WHITE)
	qr_dugmesi.disabled = not secilen_asama in Olcme.TESTLER
	if secilen_asama == "":
		basla_dugmesi.text = "Serbest oyunu aç ▶"
		durum_yazisi.text = "Serbest oyun araştırmaya sayılmaz: öğrenci kodu sorulmaz."
	else:
		basla_dugmesi.text = "Bu bilgisayarda başlat ▶"
		durum_yazisi.text = "Seçim bu bilgisayarda saklanır; program yeniden açılınca bu aşamadan başlar. Her bilgisayarda aynı seçimi yapın."
	var sorun := uyumsuzluk()
	if sorun != "":
		durum_yazisi.text = "⚠ " + sorun
	durum_yazisi.add_theme_color_override("font_color", Form.KIRMIZI if sorun != "" else Form.KOYU)


# Yanlış şubeye yanlış aşama açılmasın diye uyarı metni ("" = sorun yok)
func uyumsuzluk() -> String:
	if Olcme.sube == Olcme.PILOT:
		return "" if secilen_asama in ["", "on"] else "Pilot grup yalnızca ÖN TEST aşamasında soruları dener."
	if secilen_asama in ["oyun", "harita", "son"] and Olcme.oyun_subesi == "":
		return "Önce kura çekin ve 'Grubu oluştur / ayarla' düğmesinden deney grubunu seçin."
	if secilen_asama == "oyun" and Olcme.sube != Olcme.oyun_subesi:
		return "%s Grubu kontrol grubudur. Onlara oyun değil HARİTA ETKİNLİĞİ uygulanır." % Olcme.sube
	if secilen_asama == "harita" and Olcme.sube == Olcme.oyun_subesi:
		return "%s Grubu deney grubudur. Harita etkinliği kontrol grubu içindir." % Olcme.sube
	return ""


# Grup penceresi: öğrenci sayısı ve türü (deney / kontrol)
func grubu_ayarla() -> void:
	var perde := ColorRect.new()
	perde.color = Color(0, 0, 0, 0.55)
	perde.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(perde)
	var kutu := Form.kart(perde, 640)
	kutu.add_child(Form.yazi(sube_adi(Olcme.sube), 30, Form.TURUNCU))
	kutu.add_child(Form.yazi("Bu grupta kaç öğrenci var?", 20))
	var sayi := SpinBox.new()
	sayi.min_value = 1
	sayi.max_value = Olcme.EN_COK_OGRENCI
	sayi.value = Olcme.ogrenci_sayisi.get(Olcme.sube, Olcme.EN_COK_OGRENCI)
	sayi.alignment = HORIZONTAL_ALIGNMENT_CENTER
	sayi.custom_minimum_size = Vector2(0, 48)
	kutu.add_child(sayi)
	kutu.add_child(Form.yazi("Kodlar kendiliğinden oluşur: %s, %s, %s..." % [Olcme.kod_yap(1), Olcme.kod_yap(2), Olcme.kod_yap(3)], 17))
	var tur := OptionButton.new()
	if Olcme.sube != Olcme.PILOT:
		kutu.add_child(Form.yazi("Grubun türü (kura çekildikten sonra seçin)", 20))
		tur.custom_minimum_size = Vector2(0, 48)
		tur.add_item("Kura henüz çekilmedi")
		tur.add_item("Deney grubu (oyunu oynar)")
		tur.add_item("Kontrol grubu (harita etkinliği yapar)")
		tur.select(["", "oyun", "kontrol"].find(Olcme.grup_adi(Olcme.sube)))
		kutu.add_child(tur)
		kutu.add_child(Form.yazi("Öteki grubun türü kendiliğinden değişir.", 16))
	kutu.add_child(Form.dugme("Kaydet", Form.YESIL, func():
		Olcme.ogrenci_sayisi[Olcme.sube] = int(sayi.value)
		if Olcme.sube != Olcme.PILOT:
			var oteki: String = "Y" if Olcme.sube == "X" else "X"
			Olcme.oyun_subesi = ["", Olcme.sube, oteki][tur.selected]
		Olcme.ayarlari_kaydet()
		perde.queue_free()
		secimleri_yenile()
		tabloyu_doldur()))
	kutu.add_child(Form.dugme("Vazgeç", Form.GRI, perde.queue_free, 16))


func baslat(sahne: String) -> void:
	var ac := func():
		Olcme.asama = secilen_asama
		Olcme.ayarlari_kaydet()
		get_tree().change_scene_to_file(sahne)
	if uyumsuzluk() == "":
		ac.call()
	elif Olcme.oyun_subesi == "" or Olcme.sube == Olcme.PILOT:
		Form.sor(self, "Bu aşama açılamaz", uyumsuzluk(), [["Tamam", Form.MAVI, func(): pass]])
	else:
		Form.sor(self, "Emin misiniz?", uyumsuzluk(), [["Vazgeç", Form.GRI, func(): pass], ["Yine de aç", Form.KIRMIZI, ac]])


# ---------------------------------------------------------------------
# SONUÇ TABLOSU
# ---------------------------------------------------------------------
func sag_taraf(satir: HBoxContainer) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Form.stil(Form.KREM, Form.MAVI, 3))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	satir.add_child(panel)
	var sag := VBoxContainer.new()
	sag.add_theme_constant_override("separation", 8)
	panel.add_child(sag)
	sag.add_child(Form.yazi("Sonuçlar  (bilgisayar: %s)" % Olcme.bilgisayar, 22))
	ozet_yazisi = Form.yazi("", 16, Form.KOYU, true)
	sag.add_child(ozet_yazisi)
	tablo = Tree.new()
	tablo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tablo.columns = SUTUNLAR.size()
	tablo.column_titles_visible = true
	tablo.hide_root = true
	tablo.select_mode = Tree.SELECT_SINGLE
	tablo.add_theme_font_size_override("font_size", 17)
	tablo.add_theme_stylebox_override("panel", Afis.stil(Color.WHITE, Form.GRI, 2, 8))
	tablo.add_theme_color_override("font_color", Form.KOYU)
	tablo.add_theme_color_override("font_selected_color", Form.TURUNCU)
	tablo.add_theme_color_override("font_hovered_color", Form.MAVI)
	tablo.add_theme_font_size_override("title_button_font_size", 16)
	for i in SUTUNLAR.size():
		tablo.set_column_title(i, SUTUNLAR[i])
	sag.add_child(tablo)
	var dugmeler := GridContainer.new()
	dugmeler.columns = 2
	dugmeler.add_theme_constant_override("h_separation", 8)
	dugmeler.add_theme_constant_override("v_separation", 8)
	sag.add_child(dugmeler)
	for d in [
			Form.dugme("💾 Sonuçları kaydet (USB)", Form.YESIL, disa_ver, 17),
			Form.dugme("Başka bilgisayarı ekle", Form.MAVI, dosya_ekle, 17),
			Form.dugme("📝 Kâğıttaki testi gir", Form.MAVI, kagittan_gir, 17),
			Form.dugme("Seçili testi sil", Form.KIRMIZI, secileni_sil, 17),
			Form.dugme("Kayıt klasörünü aç", Form.GRI, Kayit.klasoru_ac, 15),
			Form.dugme("Şifreyi değiştir", Form.GRI, sifreyi_degistir, 15),
			Form.dugme("Panelden çık", Form.GRI, geri_don, 15)]:
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		d.custom_minimum_size = Vector2(0, 42)
		dugmeler.add_child(d)


func tabloyu_doldur() -> void:
	tablo.clear()
	var kok := tablo.create_item()
	var basliklar := Olcme.ozet_basligi().split(";")
	var sayi := {"on": 0, "son": 0, "kalici": 0}
	for satir in Olcme.ozet_satirlari():
		var h: PackedStringArray = satir.split(";")
		var deger := {}
		for i in basliklar.size():
			deger[basliklar[i]] = h[i]
		var oge := tablo.create_item(kok)
		var hucreler := [deger["kod"], deger["on_A"], deger["on_B"], deger["son_A"], deger["son_B"],
			deger["kalici_A"], deger["kalici_B"], deger["kazanim_toplam"]]
		for i in hucreler.size():
			oge.set_text(i, hucreler[i] if hucreler[i] != "" else "–")
			oge.set_text_alignment(i, HORIZONTAL_ALIGNMENT_CENTER)
		for test in sayi:
			if deger[test + "_toplam"] != "":
				sayi[test] += 1
	var a := Olcme.sorular.filter(func(s): return s["bolum"] == "A").size()
	ozet_yazisi.text = "Ön test: %d   ·   Son test: %d   ·   Kalıcılık: %d öğrenci.   A bölümü %d, B bölümü %d puan üzerinden." % [
		sayi["on"], sayi["son"], sayi["kalici"], a, Olcme.sorular.size() - a]


func secileni_sil() -> void:
	var oge := tablo.get_selected()
	var test: String = SUTUN_TESTI.get(tablo.get_selected_column(), "") if oge else ""
	if test == "" or Olcme.sonuc_bul(oge.get_text(0), test).is_empty():
		bilgi("Önce bir puan seçin", "Silmek istediğiniz testin puanına tıklayın. Örneğin X07'nin ön testini silmek için o satırdaki \"Ön A\" puanına tıklayın.")
		return
	var kod := oge.get_text(0)
	Form.sor(self, "%s · %s silinsin mi?" % [kod, Olcme.ASAMALAR[test]],
		"Öğrenci yanlış kodla girdiyse kullanın. Silinen test \"silinenler.csv\" dosyasında saklanır.", [
		["Vazgeç", Form.GRI, func(): pass],
		["Sil", Form.KIRMIZI, func():
			Olcme.sonuc_sil(kod, test)
			tabloyu_doldur()]])


func bilgi(baslik: String, metin: String) -> void:
	Form.sor(self, baslik, metin, [["Tamam", Form.MAVI, func(): pass]])


# ---------------------------------------------------------------------
# DOSYALAR
# ---------------------------------------------------------------------
func pencere_ac(tur: FileDialog.FileMode) -> FileDialog:
	if dosya_penceresi:
		dosya_penceresi.queue_free()
	dosya_penceresi = FileDialog.new()
	dosya_penceresi.access = FileDialog.ACCESS_FILESYSTEM
	dosya_penceresi.file_mode = tur
	dosya_penceresi.use_native_dialog = true     # Windows'un bildik dosya penceresi
	dosya_penceresi.size = Vector2i(900, 560)
	add_child(dosya_penceresi)
	return dosya_penceresi


func disa_ver() -> void:
	var p := pencere_ac(FileDialog.FILE_MODE_OPEN_DIR)
	p.title = "Sonuçların kaydedileceği klasörü seçin (ör. USB bellek)"
	p.dir_selected.connect(func(klasor: String):
		var yol := Olcme.disa_ver(klasor)
		if yol == "":
			bilgi("Kaydedilemedi", "Bu klasöre yazılamıyor. Başka bir klasör seçin.")
		else:
			bilgi("Kaydedildi", "Klasör: %s\n\nİçinde: testler, görüşler, oyun kayıtları ve analiz tablosu." % yol.get_file()))
	p.popup_centered()


func dosya_ekle() -> void:
	var p := pencere_ac(FileDialog.FILE_MODE_OPEN_FILES)
	p.title = "Başka bilgisayardan gelen dosyaları seçin (klasördeki hepsini seçebilirsiniz)"
	p.filters = PackedStringArray(["*.csv ; Sonuç dosyaları"])
	p.files_selected.connect(func(yollar: PackedStringArray):
		var sonuc := Olcme.dosyalari_ekle(yollar)
		tabloyu_doldur()
		bilgi("Sonuçlar birleştirildi", sonuc))
	p.popup_centered()


# Bilgisayar yetmezse test kâğıtta çözülür; cevaplar buradan girilir.
func kagittan_gir() -> void:
	var perde := ColorRect.new()
	perde.color = Color(0, 0, 0, 0.55)
	perde.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(perde)
	var kutu := Form.kart(perde, 700)
	kutu.add_child(Form.yazi("Kâğıttaki testi gir", 28))
	var n := Olcme.sorular.size()
	kutu.add_child(Form.yazi("Cevapları sırayla yazın: %d harf. Boş bırakılan soru için - koyun. Araya boşluk koyabilirsiniz." % n, 18))
	var satir := HBoxContainer.new()
	kutu.add_child(satir)
	var kod := Form.yazi_alani(20, "Kod (X07)")
	kod.custom_minimum_size = Vector2(150, 48)
	satir.add_child(kod)
	var test := OptionButton.new()
	test.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for t in Olcme.TESTLER:
		test.add_item(Olcme.ASAMALAR[t])
	satir.add_child(test)
	var cevap := Form.yazi_alani(24, "ör. ABCD- ABCDA ...")
	kutu.add_child(cevap)
	var uyari := Form.yazi(" ", 17, Form.KIRMIZI)
	kutu.add_child(uyari)
	var kaydet := func():
		var k := kod.text.strip_edges().to_upper()
		var harfler := cevap.text.to_lower().replace(" ", "").split("")
		if not Olcme.kod_gecerli_mi(k):
			uyari.text = "Kod X07 gibi olmalı (X, Y ya da pilot için P, sonra iki rakam)."
		elif harfler.size() != n or Array(harfler).any(func(h): return not h in ["a", "b", "c", "d", "-"]):
			uyari.text = "%d harf olmalı, siz %d yazdınız. Yalnızca A, B, C, D ve - kullanın." % [n, cevap.text.replace(" ", "").length()]
		elif not Olcme.sonuc_kaydet(k, Olcme.TESTLER[test.selected], Array(harfler), 0, "kagit"):
			uyari.text = "%s bu testi zaten çözmüş. Yanlışsa önce tablodan silin." % k
		else:
			uyari.text = "✓ %s kaydedildi. Sıradakini girebilirsiniz." % k
			kod.text = ""
			cevap.text = ""
			kod.grab_focus()
			tabloyu_doldur()
	var alt := HBoxContainer.new()
	kutu.add_child(alt)
	for d in [Form.dugme("Kapat", Form.GRI, perde.queue_free), Form.dugme("Kaydet", Form.YESIL, kaydet)]:
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		alt.add_child(d)
	kod.grab_focus()
