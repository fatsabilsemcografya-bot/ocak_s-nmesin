# =====================================================================
# mutfak.gd  -  3B MUTFAK (ANA MERKEZ VE SOFRA SAHNESİ)
# Yazan: Öğrenci __
# YZ beyanı: Bu dosyanın ilk iskeleti yapay zekâ desteğiyle hazırlandı.
#
# v0.8: Ders modu / Tam oyun seçimi, "Kaldığın yerden devam", otomatik
# pişirme (konfeti ve ses), Lezzet Puanı tablosu, ocak ateşi sesi.
# =====================================================================
extends Node3D

const RAF_SAHNESI := preload("res://sahneler/raf.tscn")
const HARITA_BETIGI := preload("res://betikler/harita.gd")
const TABAK_MODELI := preload("res://modeller/carved_wooden_plate/carved_wooden_plate.gltf")

# Dolap görünümünde kamera biraz sola kaydırılarak sol HUD panelinin Trabzon rafını kapatması önlendi
const KAMERA_YERLERI := {
	"Genel": [Vector3(0.3, 2.5, 4.2), Vector3(0.3, 1.1, -1.0)],
	"Masa": [Vector3(0.1, 2.1, 2.1), Vector3(0.1, 0.85, 0.4)],
	"Dolap": [Vector3(1.12, 1.66, 0.96), Vector3(1.22, 1.63, -1.86)],
}

const NASIL_METNI := """1. BAŞLANGIÇ: Ders modu (3 tur, ~40 dk) ya da Tam oyun (5 tur) seçin, sonra oyuncu sayısını. Herkes ★ ORDU hanesinden başlar. Her turun başında bir OLAY KARTI açılır.
2. SİPARİŞ: '🔔 Sipariş Al' deyin. Kırmızı ışık illerde koşar, 3 SİPARİŞ KARTI açılır. Kartta yemeğin fotoğrafı var ama il adı ▢▢▢ ile gizli. Birini seçin.
3. İLİ BUL: Yemeğin ilini haritada bulup tıklayın (2 hak). 1. tıklamada +5, 2. tıklamada +3. Yanlışta 'sıcak / soğuk' ipucu gelir. Zorlanırsanız 💡 bölge ipucu (−2).
4. KAPMA: Bulamazsanız öteki oyuncular sırayla birer kez dener; bulan +3 kapar. Bekleyen de oyunda!
5. ROTA: Yeşil halkalı KOMŞU illere tıklayarak bulunduğunuz yerden hedefe yol çizin. En kısa yoldan gelen 🐪 Kervan Ustası olur (+3). Yanlış yöne gidince 🧭 pusula açılır.
6. ŞEHİR: Önce LOKANTA, sonra 2 miras alanı. Doğru cevaba rehber yöre pazarından bir ürün hediye eder, 📘 pasaportunuza DAMGA basılır. Kısayollar: 1-2-3-4 cevap, Enter devam.
7. SOFRA: Mutfağa dönünce ürünleri tamam olan yemek kendiliğinden pişer; haritada o il bölge rengine boyanır.
⭐ LEZZET PUANI: yemek 10 · ürün 1 · ili bulma 5/3 · kapma 3 · Kervan Ustası 3 · Bölge Şefi 5 · ⭐ Günün Lezzeti 5 · 3'lü seri 1. En çok puan kazanır!
🤝 Şef Desteği: puanı en düşük olan oyuncu bölge ipucunu bedava alır.
M tuşu: sesi aç/kapat."""

var raflar: Dictionary = {}
var aktif_raf_plaka: int = 0
var ders_secili: bool = true
var mod_dugmeleri: Array = []
var kapak: TextureRect
var oyun_adi: Label
var devam_dugmesi: Button
var pasaport_dugmesi: Button
var pasaport_paneli: Control = null


func _ready() -> void:
	get_viewport().physics_object_picking = true
	Ses.ortam("ates")
	$Oda/Fayans.material_override = Atolye.yuzey(Atolye.CINI, Color.WHITE, 1.35)
	var pencere := StandardMaterial3D.new()
	pencere.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pencere.albedo_texture = preload("res://gorseller/anadolu/ufuk.webp")
	pencere.uv1_scale = Vector3(0.34, 0.47, 1.0)
	pencere.uv1_offset = Vector3(0.10, 0.19, 0)
	$Oda/Pencere.material_override = pencere

	var logo := Veri.gorsel_yukle("ui_logo_ocak.png")
	if logo:
		%LogoSimge.texture = logo
	else:
		%LogoSimge.visible = false

	var sira_no := 0
	for plaka in Veri.oyun_illeri:
		var raf = RAF_SAHNESI.instantiate()
		raf.position = Vector3((sira_no % 7) * 0.44, (2 - sira_no / 7) * 0.46, 0)
		raf.uzerine_gelindi.connect(_on_raf_uzerinde)
		raf.uzerinden_cikildi.connect(_on_raf_cikildi)
		%Raflar.add_child(raf)
		raflar[plaka] = raf
		sira_no += 1

	for dugme in %Sayilar.get_children():
		dugme.pressed.connect(_on_oyun_baslat.bind(int(dugme.text.left(1))))
	for dugme in %Kameralar.get_children():
		dugme.pressed.connect(kameraya_git.bind(dugme.name))
	%YolaCikDugmesi.pressed.connect(_on_yola_cik)
	%PisirDugmesi.pressed.connect(_on_pisir)
	%DevretDugmesi.pressed.connect(_on_devret)
	%KayitDugmesi.pressed.connect(Kayit.klasoru_ac)
	%NasilDugmesi.pressed.connect(func(): %NasilPaneli.visible = true)
	%NasilKapatDugmesi.pressed.connect(func(): %NasilPaneli.visible = false)
	%KaynaklarDugmesi.pressed.connect(func(): %KaynakPaneli.visible = true)
	%KapatDugmesi.pressed.connect(func(): %KaynakPaneli.visible = false)
	%KaynakMetni.text = kaynak_listesi()
	$Arayuz/NasilPaneli/Kutu/NasilMetin.text = NASIL_METNI
	$Arayuz/NasilPaneli/Kutu/NasilMetin.add_theme_font_size_override("font_size", 16)
	baslangic_kutusunu_kur()
	pasaport_dugmesi = Button.new()
	pasaport_dugmesi.text = "📘 Pasaport"
	pasaport_dugmesi.custom_minimum_size = Vector2(0, 46)
	pasaport_dugmesi.add_theme_font_size_override("font_size", 18)
	pasaport_dugmesi.pressed.connect(pasaportu_ac)
	%YolaCikDugmesi.get_parent().add_child(pasaport_dugmesi)
	kameraya_git("Genel", 0.0)
	guncelle()

	# Şehirden dönülünce ürünleri tamamlanan yemek kendiliğinden pişer
	if not Oyun.oyuncular.is_empty() and not Oyun.oyun_bitti and not Oyun.hazir_yemekler(Oyun.aktif()).is_empty():
		await get_tree().create_timer(0.7).timeout
		_on_pisir()
	elif Oyun.oyun_bitti:
		await get_tree().create_timer(0.4).timeout
		Ses.cal("zafer")
		Afis.konfeti($Arayuz, 140)
		kameraya_git("Masa")


# Başlangıç kutusuna mod seçimi ve "Kaldığın yerden devam" düğmesi eklenir
func baslangic_kutusunu_kur() -> void:
	var kutu: VBoxContainer = %Sayilar.get_parent()
	kapak = TextureRect.new()
	kapak.texture = preload("res://gorseller/anadolu/sofra.webp")
	kapak.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	kapak.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	kapak.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	$Arayuz.add_child(kapak)
	$Arayuz.move_child(kapak, 0)
	for p in [$Arayuz/SolPanel, $Arayuz/KameraPaneli, $Arayuz/MesajPaneli, %RafPaneli]:
		p.add_theme_stylebox_override("panel", Cini.pano(true, 14, 10, false))
	for p in [%NasilPaneli, %KaynakPaneli]:
		p.add_theme_stylebox_override("panel", Cini.pano(false, 28, 20))
	# Yardım metni kısa ekranlarda veya daha geniş sistem yazı tipleriyle de erişilebilir.
	var metin := $Arayuz/NasilPaneli/Kutu/NasilMetin
	var kaydir := ScrollContainer.new()
	kaydir.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	kaydir.size_flags_vertical = Control.SIZE_EXPAND_FILL
	metin.get_parent().add_child(kaydir)
	metin.get_parent().move_child(kaydir, metin.get_index())
	metin.reparent(kaydir)
	metin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var perde := ColorRect.new()
	perde.color = Color("081d29b0")
	perde.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	$Arayuz.add_child(perde)
	$Arayuz.move_child(perde, %NasilPaneli.get_index())
	for panel in [%NasilPaneli, %KaynakPaneli]:
		panel.visibility_changed.connect(func(): perde.visible = %NasilPaneli.visible or %KaynakPaneli.visible)
	perde.hide()
	Cini.dugme(%YolaCikDugmesi, Cini.ATES)
	Cini.dugme(%PisirDugmesi, Cini.ATES)
	%KaynaklarDugmesi.text = "Kaynaklar ve lisanslar"
	%KayitDugmesi.text = "Öğretmen kayıtları"
	%NasilDugmesi.text = "Nasıl oynanır?"
	for d in $Arayuz/AltDugmeler.get_children():
		Cini.dugme(d, Cini.LACIVERT)
	for d in %Kameralar.get_children():
		d.toggle_mode = true
		Cini.dugme(d, Color("23464a"), true)
	%BaslangicKutusu.add_theme_stylebox_override("panel", Cini.pano(true, 36, 26))
	kutu.add_theme_constant_override("separation", 10)
	var ust := Afis.cip("✦    ANADOLU LEZZET YOLCULUĞU    ✦", 17, Cini.ALTIN)
	kutu.add_child(ust)
	kutu.move_child(ust, 0)
	oyun_adi = Afis.cip("Ocak Sönmesin", 56, Cini.KAGIT)
	oyun_adi.add_theme_font_override("font", Cini.BASLIK)
	oyun_adi.add_theme_color_override("font_shadow_color", Color("091d21"))
	oyun_adi.add_theme_constant_override("shadow_offset_y", 4)
	kutu.add_child(oyun_adi)
	kutu.move_child(oyun_adi, 1)
	%Soru.add_theme_color_override("font_color", Cini.KAGIT)
	%Soru.add_theme_font_size_override("font_size", 21)
	%Aciklama.add_theme_color_override("font_color", Color("ffe1a2"))
	%Aciklama.add_theme_font_size_override("font_size", 17)
	for d in %Sayilar.get_children():
		Cini.dugme(d, Cini.ATES)
		d.add_theme_font_size_override("font_size", 20)
	%Sayilar.custom_minimum_size.y = 54
	var modlar := HBoxContainer.new()
	modlar.add_theme_constant_override("separation", 10)
	kutu.add_child(modlar)
	kutu.move_child(modlar, %Soru.get_index())
	for veri in [[true, "Ders modu\n%d tur · ~40 dk" % Kurallar.DERS_TUR_SAYISI], [false, "Tam oyun\n%d tur" % Kurallar.TUR_SAYISI]]:
		var d := Button.new()
		Cini.dugme(d, Color("24494f"), true)
		d.text = veri[1]
		d.toggle_mode = true
		d.button_pressed = veri[0] == ders_secili
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		d.custom_minimum_size = Vector2(0, 62)
		d.add_theme_font_size_override("font_size", 18)
		d.pressed.connect(func():
			ders_secili = veri[0]
			Ses.cal("kart")
			for m in mod_dugmeleri:
				m.button_pressed = (m == d))
		modlar.add_child(d)
		mod_dugmeleri.append(d)
	devam_dugmesi = Button.new()
	devam_dugmesi.custom_minimum_size = Vector2(0, 50)
	devam_dugmesi.add_theme_font_size_override("font_size", 18)
	devam_dugmesi.pressed.connect(_on_kayittan_devam)
	kutu.add_child(devam_dugmesi)
	%BaslangicKutusu.anchor_top = 0.46
	%BaslangicKutusu.anchor_bottom = 0.46
	%BaslangicKutusu.anchor_left = 0.25
	%BaslangicKutusu.anchor_right = 0.25
	%BaslangicKutusu.offset_top = 0
	%BaslangicKutusu.offset_bottom = 0
	%BaslangicKutusu.offset_left = -278
	%BaslangicKutusu.offset_right = 278


func kapagi_goster(acik: bool) -> void:
	kapak.visible = acik
	for p in [$Arayuz/SolPanel, $Arayuz/KameraPaneli, $Arayuz/MesajPaneli]:
		p.visible = not acik
	var alt := $Arayuz/AltDugmeler
	alt.anchor_left = 0.25 if acik else 0.0
	alt.anchor_right = alt.anchor_left
	alt.offset_left = -278 if acik else 14
	alt.offset_right = 278 if acik else 314
	alt.offset_top = -67 if acik else -135
	alt.offset_bottom = -14
	alt.columns = 3 if acik else 1
	if acik:
		kapak.modulate.a = 0.0
		kapak.create_tween().tween_property(kapak, "modulate:a", 1.0, 0.42)


func _process(_delta: float) -> void:
	%AtesIsigi.light_energy = 0.8 + 0.25 * sin(Time.get_ticks_msec() * 0.02) * randf()


func kameraya_git(gorunum: String, sure: float = 0.8) -> void:
	for d in %Kameralar.get_children():
		d.set_pressed_no_signal(d.name == gorunum)
	var yer: Vector3 = KAMERA_YERLERI[gorunum][0]
	var bakis: Vector3 = KAMERA_YERLERI[gorunum][1]
	var hedef := Transform3D(Basis(), yer).looking_at(bakis, Vector3.UP)
	if sure <= 0.0:
		%Kamera.global_transform = hedef
		return
	var hareket := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	hareket.tween_property(%Kamera, "global_transform", hedef, sure)


func _on_oyun_baslat(oyuncu_sayisi: int) -> void:
	Oyun.yeni_oyun(oyuncu_sayisi, ders_secili)
	%Soru.text = "Kaç oyuncu oynayacak?"
	guncelle()
	Afis.goster($Arayuz, "🎲 OYUN BAŞLADI!", "%s · %d oyuncu · %d tur" % ["Ders modu" if ders_secili else "Tam oyun", oyuncu_sayisi, Oyun.tur_sayisi()], Color(0.80, 0.42, 0.10), 1.2)
	%Mesaj.text = "🎲 Oyun başladı! %s, '🔔 Sipariş Al' ile Lezzet Haritası'na geçin." % Oyun.oyuncu_adi()


func _on_kayittan_devam() -> void:
	if Oyun.yukle():
		guncelle()
		Afis.goster($Arayuz, "▶ KALDIĞINIZ YERDEN", "Tur %d · Sıra %s" % [Oyun.tur, Oyun.oyuncu_adi()], Color(0.20, 0.50, 0.30), 1.2)


func guncelle() -> void:
	var basladi := not Oyun.oyuncular.is_empty()
	kapagi_goster(not basladi)
	%BaslangicKutusu.visible = not basladi or Oyun.oyun_bitti
	var kayit_var := Oyun.kayit_var_mi() and not basladi
	devam_dugmesi.visible = kayit_var
	if kayit_var:
		devam_dugmesi.text = "Devam et  ·  " + Oyun.kayit_ozeti()
	if not basladi:
		%SiraEtiketi.text = "Oyun başlamadı"
		%Bilgi.text = ""
		%Skor.text = ""
		%Aciklama.text = "Ordu’dan yola çık, 21 ilin lezzetlerini keşfet.\n★  Günün lezzeti   ·   %s   +%d puan" % [
			Veri.oyun_illeri[Oyun.gunun_lezzeti()]["yemek"], Kurallar.PUAN_GUNUN_LEZZETI]
		%Mesaj.text = "Hoş geldiniz! Oyun türünü ve oyuncu sayısını seçin."
		for dugme in [%YolaCikDugmesi, %PisirDugmesi, %DevretDugmesi, pasaport_dugmesi]:
			dugme.visible = false
		return

	var oyuncu: Dictionary = Oyun.aktif()
	var o_renk: Color = Oyun.OYUNCU_RENKLERI[Oyun.sira % 4]
	%SiraEtiketi.text = "♟ Sıra: %s  (Tur %d/%d)" % [Oyun.oyuncu_adi(), mini(Oyun.tur, Oyun.tur_sayisi()), Oyun.tur_sayisi()]
	var rozet: StyleBoxFlat = %SiraEtiketi.get_theme_stylebox("normal").duplicate()
	rozet.bg_color = o_renk.darkened(0.22)
	%SiraEtiketi.add_theme_stylebox_override("normal", rozet)

	%Bilgi.text = "📍 Konum: %s   📘 Damga: %d/42\n🍲 Pişen: %d   🧺 Ürün: %d   ⭐ %d" % [
		Oyun.il_adi(oyuncu["konum"]), oyuncu.get("damgalar", []).size(), oyuncu["yemekler"].size(), Oyun.malzeme_sayisi(oyuncu), Oyun.puan(oyuncu)]

	var hazir_yemekler: Array = Oyun.hazir_yemekler(oyuncu).map(func(p): return Veri.oyun_illeri[p]["yemek"])
	var hazir_var := not hazir_yemekler.is_empty()

	%YolaCikDugmesi.visible = not Oyun.yola_cikti and not Oyun.oyun_bitti
	%PisirDugmesi.visible = hazir_var and not Oyun.oyun_bitti
	%DevretDugmesi.visible = Oyun.yola_cikti and not Oyun.oyun_bitti and not hazir_var
	%YolaCikDugmesi.text = "Sipariş Al   ›"
	pasaport_dugmesi.visible = true

	for plaka in raflar:
		raflar[plaka].goster(plaka, oyuncu)
	masayi_kur(oyuncu)

	var skor := "⭐ LEZZET PUANI\n"
	for o in Oyun.siralama_tablosu():
		var isaret := "▶ " if o["no"] == oyuncu["no"] else "   "
		skor += "%sOyuncu %d: %d puan (%d yemek)\n" % [isaret, o["no"], Oyun.puan(o), o["yemekler"].size()]
	%Skor.text = skor.strip_edges()

	if Oyun.oyun_bitti:
		%BaslangicKutusu.anchor_left = 0.5
		%BaslangicKutusu.anchor_right = 0.5
		oyun_adi.text = "Sofra hazır!"
		var kazanan: Dictionary = Oyun.siralama_tablosu()[0]
		%Soru.text = "🏆 KAZANAN: OYUNCU %d" % kazanan["no"]
		%Aciklama.text = "%d puan · %d coğrafi işaretli yemek · %d ürün. Ocak sönmedi! Yeni oyun için oyun türünü ve oyuncu sayısını seçin." % [
			Oyun.puan(kazanan), kazanan["yemekler"].size(), Oyun.malzeme_sayisi(kazanan)]
		%Mesaj.text = "Oyun tamamlandı! Tebrikler Oyuncu %d!" % kazanan["no"]
	elif hazir_var:
		%Mesaj.text = "✨ Malzemeleri tamamlanan lezzet hazır: %s!" % ", ".join(hazir_yemekler)
	elif Oyun.yola_cikti:
		%Mesaj.text = "Bu turdaki yolculuğunuz tamamlandı. '⏭ Sırayı Devret' ile sıradaki oyuncuya geçin."
	else:
		%Mesaj.text = "%s  ·  %s\nHaritaya geçmek için Sipariş Al’a bas." % [
			Oyun.oyuncu_adi(), Oyun.il_adi(oyuncu["konum"])]


func _on_yola_cik() -> void:
	get_tree().change_scene_to_file("res://sahneler/harita_ekrani.tscn")


func _on_pisir() -> void:
	var pisenler: Array = Oyun.pisir()
	if pisenler.is_empty():
		return
	guncelle()
	kameraya_git("Masa")
	Ses.cal("pisir")
	await get_tree().create_timer(0.5).timeout
	Ses.cal("zafer")
	Afis.konfeti($Arayuz)
	Afis.goster($Arayuz, "🍲 %s" % ", ".join(pisenler), "+%d puan! Sofraya kondu." % (Kurallar.PUAN_YEMEK * pisenler.size()), Color(0.75, 0.30, 0.10), 1.6)
	var mesaj := "🍲 Masaya kondu: %s!" % ", ".join(pisenler)
	if Oyun.son_gunun_lezzeti:
		await get_tree().create_timer(2.0).timeout
		Ses.cal("seri")
		Afis.goster($Arayuz, "⭐ GÜNÜN LEZZETİ!", "Bugünün özel yemeğini pişirdin: +%d puan" % Kurallar.PUAN_GUNUN_LEZZETI, Color(0.85, 0.60, 0.05), 1.6)
		mesaj += "  ⭐ Günün Lezzeti!"
		guncelle()
	if not Oyun.son_bolge_sefleri.is_empty():
		await get_tree().create_timer(2.0).timeout
		Ses.cal("seri")
		Afis.goster($Arayuz, "🏅 BÖLGE ŞEFİ!", "%s Bölgesi'nden 2 yemek: +%d puan" % [", ".join(Oyun.son_bolge_sefleri), Kurallar.PUAN_BOLGE_SEFI], Color(0.20, 0.45, 0.70), 1.6)
		mesaj += "  🏅 Bölge Şefi: " + ", ".join(Oyun.son_bolge_sefleri)
		guncelle()
	%Mesaj.text = mesaj + "  Şimdi '⏭ Sırayı Devret' ile sıradaki oyuncuya geçin."


func _on_devret() -> void:
	Oyun.sirayi_devret()
	guncelle()
	if Oyun.oyun_bitti:
		Ses.cal("zafer")
		Afis.konfeti($Arayuz, 140)
		kameraya_git("Masa")
		return
	Afis.goster($Arayuz, "SIRA: %s" % Oyun.oyuncu_adi().to_upper(), "Hazır olunca '🔔 Sipariş Al' düğmesine basın.", Oyun.OYUNCU_RENKLERI[Oyun.sira % 4], 1.0)
	Oyun.sira_gosterilecek = false
	kameraya_git("Genel")


# ---------------------------------------------------------------------
# v0.9 📘 GEZİ PASAPORTU: 21 il × 2 miras alanı = 42 damga (koleksiyon)
# Her doğru cevap o alanın damgasını basar. Bölge bölge dizilir.
# ---------------------------------------------------------------------
func pasaportu_ac() -> void:
	if pasaport_paneli:
		pasaport_paneli.queue_free()
	var oyuncu: Dictionary = Oyun.aktif()
	pasaport_paneli = Control.new()
	pasaport_paneli.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	$Arayuz.add_child(pasaport_paneli)
	var karartma := ColorRect.new()
	karartma.color = Color(0, 0, 0, 0.6)
	karartma.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pasaport_paneli.add_child(karartma)
	var orta := CenterContainer.new()
	orta.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pasaport_paneli.add_child(orta)
	var kitap := PanelContainer.new()
	kitap.add_theme_stylebox_override("panel", Cini.pano(false, 25, 20))
	kitap.custom_minimum_size = Vector2(1160, 0)
	orta.add_child(kitap)
	var kutu := VBoxContainer.new()
	kutu.add_theme_constant_override("separation", 10)
	kitap.add_child(kutu)
	var damgalar: Array = oyuncu.get("damgalar", [])
	kutu.add_child(Afis.etiket("📘 %s · GEZİ PASAPORTU · %d / 42 damga" % [Oyun.oyuncu_adi().to_upper(), damgalar.size()], 26, Color(0.13, 0.22, 0.45)))
	kutu.add_child(Afis.etiket("Her doğru cevap o miras alanının damgasını basar. Bir bölgenin bütün damgalarını topla!", 16, Color(0.35, 0.30, 0.25)))
	var izgara := GridContainer.new()
	izgara.columns = 4
	izgara.add_theme_constant_override("h_separation", 10)
	izgara.add_theme_constant_override("v_separation", 10)
	kutu.add_child(izgara)
	for bolge in Veri.BOLGELER:
		var iller: Array = Veri.oyun_illeri.keys().filter(func(p): return Veri.oyun_illeri[p]["bolge"] == bolge)
		if iller.is_empty():
			continue
		var b_renk: Color = HARITA_BETIGI.bolge_rengi(bolge)
		var sayfa := PanelContainer.new()
		sayfa.add_theme_stylebox_override("panel", Cini.pano(false, 12, 10, false))
		sayfa.custom_minimum_size = Vector2(275, 0)
		var s_kutu := VBoxContainer.new()
		s_kutu.add_theme_constant_override("separation", 3)
		sayfa.add_child(s_kutu)
		var toplam := 0
		for p in iller:
			for k in 2:
				if "%d_%d" % [p, k] in damgalar:
					toplam += 1
		var baslik := Afis.etiket("%s  %d/%d%s" % [bolge, toplam, iller.size() * 2, "  🏅" if toplam == iller.size() * 2 else ""], 18, Color.WHITE)
		var bs := Afis.stil(b_renk.darkened(0.17), b_renk, 0, 8)
		bs.set_content_margin_all(5)
		bs.shadow_size = 0
		baslik.add_theme_stylebox_override("normal", bs)
		s_kutu.add_child(baslik)
		for p in iller:
			var d1: bool = "%d_0" % p in damgalar
			var d2: bool = "%d_1" % p in damgalar
			var pisti: bool = p in oyuncu["yemekler"]
			var satir := Afis.etiket("%s %s  %s%s" % ["✪" if d1 else "○", "✪" if d2 else "○", Veri.oyun_illeri[p]["il"], "  🍲" if pisti else ""], 17,
				b_renk.darkened(0.25) if (d1 or d2) else Color(0.55, 0.52, 0.48))
			satir.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			s_kutu.add_child(satir)
		izgara.add_child(sayfa)
	var kapat := Button.new()
	kapat.text = "Kapat ✕"
	kapat.custom_minimum_size = Vector2(0, 50)
	kapat.add_theme_font_size_override("font_size", 20)
	kapat.pressed.connect(func():
		pasaport_paneli.queue_free()
		pasaport_paneli = null)
	kutu.add_child(kapat)
	Ses.cal("kart")
	var t := kitap.create_tween()
	kitap.modulate.a = 0.0
	t.tween_property(kitap, "modulate:a", 1.0, 0.2)


func _on_raf_uzerinde(plaka: int) -> void:
	if Oyun.oyuncular.is_empty():
		return
	aktif_raf_plaka = plaka
	var il: Dictionary = Veri.oyun_illeri[plaka]
	var toplanan: Array = Oyun.aktif()["dolap"].get(plaka, [])
	var satirlar: Array = []
	for malzeme in il["malzemeler"]:
		satirlar.append(("✔ " if malzeme in toplanan else "•  ") + malzeme)
	%RafBilgi.text = "📍 %s — %s\n%s" % [il["il"], il["yemek"], "\n".join(satirlar)]
	%RafPaneli.visible = true


func _on_raf_cikildi(plaka: int) -> void:
	if aktif_raf_plaka == plaka:
		%RafPaneli.visible = false


# Masaya pişen her yemek için oyma ahşap tabak + şeffaf PNG yemek sunumu koyar
func masayi_kur(oyuncu: Dictionary) -> void:
	for eski in %Tabaklar.get_children():
		eski.queue_free()
	%BosMasa.visible = oyuncu["yemekler"].is_empty()
	var sira_no := 0
	for plaka in oyuncu["yemekler"]:
		var yemek: Dictionary = Veri.oyun_illeri[plaka]
		var tabak := Node3D.new()
		tabak.position = Vector3(-0.9 + (sira_no % 7) * 0.3, 0, -0.35 + (sira_no / 7) * 0.35)
		tabak.add_child(TABAK_MODELI.instantiate())
		var resim := Veri.gorsel_yukle(yemek["gorsel"])
		if resim:
			tabak.add_child(tabaktaki_resim(resim))
		var ad := Label3D.new()
		ad.text = yemek["yemek"]
		ad.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		# v0.8: daha kalın ve kontrastlı; komşu tabaklar çakışmasın diye dar ve basamaklı
		ad.fixed_size = true   # kamera uzaklaşınca küçülüp okunmaz hale gelmesin
		ad.pixel_size = 0.00030
		ad.font_size = 60
		ad.outline_size = 18
		ad.modulate = Color(1.0, 0.97, 0.88)
		ad.outline_modulate = Color(0.22, 0.09, 0.02)
		ad.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ad.width = 460
		ad.position = Vector3(0, 0.15 + (sira_no % 2) * 0.10, -0.05)
		tabak.add_child(ad)
		%Tabaklar.add_child(tabak)
		sira_no += 1


# Şeffaf PNG yemek görselini yuvarlak ahşap tabağın içine arka plansız yerleştirir
func tabaktaki_resim(resim: Texture2D) -> MeshInstance3D:
	var kart := MeshInstance3D.new()
	var kare := QuadMesh.new()
	kare.size = Vector2(0.20, 0.20)
	kart.mesh = kare
	kart.rotation.x = -PI / 2
	kart.position.y = 0.032
	var malzeme := StandardMaterial3D.new()
	malzeme.albedo_texture = resim
	malzeme.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	malzeme.cull_mode = BaseMaterial3D.CULL_DISABLED
	malzeme.roughness = 0.45
	malzeme.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	kart.material_override = malzeme
	return kart


func kaynak_listesi() -> String:
	var metin := "YZ BEYANI: Oyun yazılım iskeleti ve arka plansız stüdyo yemek/arayüz görsellerinin bir bölümü Google üretken yapay zekâ altyapısı desteğiyle hazırlanmış, ekip tarafından düzenlenip doğrulanmıştır. Yapay zekâ ile üretilen miras alanı görsellerinin altında 'Temsili çizim' uyarısı yazar; bunlar gerçek fotoğraf değildir.\n"
	metin += "Kapak, portreler, manzara, bitki, miras, malzeme ve yüzey çizimleri OpenAI ImageGen ile üretildi. Şehir maketleri temsilidir. Gezgin ve yürüyüş animasyonu kodla oluşturuldu. Başlık yazı tipi Fraunces (SIL OFL).\n"
	metin += "SESLER: Oyundaki bütün sesler kodla (betikler/ses.gd) üretilmiştir; ses dosyası ve telif yoktur.\n\n"
	metin += "Harita: İl sınırları ve göller Natural Earth (naturalearthdata.com), kamu malı.\n"
	metin += "Kabartma: Mapzen Terrain Tiles (AWS Open Data); SRTM/GMTED USGS, ETOPO1 NOAA, EU-DEM Copernicus.\n\n"
	metin += "3D MODELLER, DOKULAR VE YAZI TİPİ (Poly Haven ve Kenney: CC0; Baloo 2: SIL OFL):\n"
	for satir in Veri.model_kaynaklari:
		metin += "• %s: \"%s\", %s, %s. %s\n" % [satir["kullanim"], satir["ad"], satir["yazar"], satir["lisans"], satir["sayfa"]]
	metin += "\nGÖRSEL VARLIKLAR VE FOTOĞRAFLAR:\n"
	var dosyalar: Array = Veri.gorsel_kaynaklari.keys()
	dosyalar.sort()
	for dosya in dosyalar:
		var k: Dictionary = Veri.gorsel_kaynaklari[dosya]
		var uyari := "  ⚠ TEMSİLİ ÇİZİM" if Veri.yz_gorseli_mi(dosya) else ""
		metin += "• %s: \"%s\", %s, %s. %s%s\n" % [k["konu"], k["eser"], k["yazar"], k["lisans"], k["sayfa"], uyari]
	return metin
