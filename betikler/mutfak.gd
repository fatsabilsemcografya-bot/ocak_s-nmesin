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
const DEFTER := preload("res://gorseller/defter/defter.webp")
const SOFRA := preload("res://gorseller/defter/sofra.webp")
const TABAK_MODELI := preload("res://modeller/carved_wooden_plate/carved_wooden_plate.gltf")

# Dolap görünümünde kamera biraz sola kaydırılarak sol HUD panelinin Trabzon rafını kapatması önlendi
const KAMERA_YERLERI := {
	"Genel": [Vector3(0.3, 2.5, 4.2), Vector3(0.3, 1.1, -1.0)],
	"Masa": [Vector3(-0.12, 2.15, 2.05), Vector3(-0.12, 0.85, 0.62)],
	"Dolap": [Vector3(1.28, 1.66, 0.72), Vector3(1.28, 1.66, -1.86)],
}
# Dik telefonda kamera tam ortadan bakar
const KAMERA_DIK := {
	"Genel": [Vector3(0.3, 2.5, 4.2), Vector3(0.3, 1.1, -1.0)],
	"Masa": [Vector3(0.3, 2.75, 1.75), Vector3(0.3, 0.80, 0.72)],
	"Dolap": [Vector3(1.75, 1.55, 1.38), Vector3(1.75, 1.45, -1.86)],
}

const NASIL_METNI := """1. BAŞLANGIÇ: Ders modu (3 tur, ~40 dk) ya da Tam oyun (5 tur) seçeneklerinden birini ve oyuncu sayısını seçip Yola çık düğmesine basın. Herkes ★ ORDU hanesinden başlar. Her turun başında bir OLAY KARTI açılır.
2. SİPARİŞ: Mutfakta Sipariş Al’a basın. Haritada Sipariş al puluna dokunun. İl adı gizli üç yemekten birini seçin.
3. İLİ BUL: Yemeğin ilini haritada bulup tıklayın (2 hak). 1. tıklamada +5, 2. tıklamada +3. Yanlışta 'sıcak / soğuk' ipucu gelir. Zorlanırsanız 💡 bölge ipucu (−2).
4. KAPMA: Bulamazsanız öteki oyuncular sırayla birer kez dener; bulan +3 kapar. Bekleyen de oyunda!
5. ROTA: Yeşil halkalı KOMŞU illere tıklayarak bulunduğunuz yerden hedefe yol çizin. En kısa yoldan gelen 🐪 Kervan Ustası olur (+3). Yanlış yöne gidince 🧭 pusula açılır.
6. ŞEHİR: Önce LOKANTA, sonra 2 miras alanı. Doğru cevaba rehber yöre pazarından bir ürün hediye eder, 📘 pasaportunuza DAMGA basılır. Kısayollar: 1-2-3-4 cevap, Enter devam.
7. SOFRA: Mutfağa dönünce ürünleri tamam olan yemek kendiliğinden pişer; haritada o il bölge rengine boyanır.
⭐ LEZZET PUANI: yemek 10 · ürün 1 · ili bulma 5/3 · kapma 3 · Kervan Ustası 3 · Bölge Şefi 5 · ⭐ Günün Lezzeti 5 · 3'lü seri 1. En çok puan kazanır!
🤝 Şef Desteği: puanı en düşük olan oyuncu bölge ipucunu bedava alır.
Harita: tek parmakla ya da fareyle kaydırın, iki parmakla (farede tekerlekle) yakınlaştırın. M tuşu ya da 🔊: sesi aç/kapat."""

var raflar: Dictionary = {}
var aktif_raf_plaka: int = 0
var ders_secili: bool = true
var mod_dugmeleri: Array = []
var kapak: Control
var kapak_parcalari: Array = []     # [zemin, sol sayfa / defter, sağ sayfa (dik ekran)]
var oyun_adi: Label
var baslat: Button
var sayi := 2
var mutfak_resmi: TextureRect
var mutfak_yuzleri: TextureRect     # dik ekranda üstteki gezginler
var mutfak_masasi: TextureRect      # dik ekranda resmin altını tamamlayan masa
var servis: HFlowContainer
var gorunen := "Genel"
var devam_dugmesi: Button
var pasaport_dugmesi: Button
var pasaport_paneli: Control = null


func _ready() -> void:
	get_viewport().physics_object_picking = true
	Ses.ortam("ates")
	var duvar := StandardMaterial3D.new()
	duvar.albedo_texture = Cini.SAYFA
	duvar.uv1_scale = Vector3(0.62, 0.62, 1.0)
	duvar.uv1_offset = Vector3(0.19, 0.19, 0)
	for yuzey in [$Oda/ArkaDuvar, $Oda/SagDuvar, $Oda/SolDuvar]:
		yuzey.material_override = duvar
	var serit := StandardMaterial3D.new()
	serit.albedo_texture = preload("res://gorseller/defter/atlas.webp")
	$Oda/Fayans.material_override = serit
	$Dolap/DolapYazisi.text = "Malzeme dolabı"
	$Ocak/OcakYazisi.text = "Ocak"
	for yazi in [$Dolap/DolapYazisi, $Masa/BosMasa, $Ocak/OcakYazisi]:
		yazi.font = Cini.BASLIK
		yazi.modulate = Cini.KAGIT
		yazi.outline_modulate = Cini.LACIVERT
	var pencere := StandardMaterial3D.new()
	pencere.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pencere.albedo_texture = preload("res://gorseller/anadolu/ufuk.webp")
	pencere.uv1_scale = Vector3(0.34, 0.47, 1.0)
	pencere.uv1_offset = Vector3(0.10, 0.19, 0)
	$Oda/Pencere.material_override = pencere

	var sira_no := 0
	for plaka in Veri.oyun_illeri:
		var raf = RAF_SAHNESI.instantiate()
		raf.position = Vector3((sira_no % 7) * 0.44, (2 - sira_no / 7) * 0.46, 0)
		raf.uzerine_gelindi.connect(_on_raf_uzerinde)
		raf.uzerinden_cikildi.connect(_on_raf_cikildi)
		%Raflar.add_child(raf)
		raflar[plaka] = raf
		sira_no += 1

	for dugme in %Kameralar.get_children():
		dugme.pressed.connect(kameraya_git.bind(dugme.name))
	%YolaCikDugmesi.pressed.connect(_on_yola_cik)
	%PisirDugmesi.pressed.connect(_on_pisir)
	%DevretDugmesi.pressed.connect(_on_devret)
	# v1.0: ön test / son test ve kayıtlar öğretmen panelinden yönetilir
	%KayitDugmesi.text = "Öğretmen paneli"
	%KayitDugmesi.pressed.connect(func(): get_tree().change_scene_to_file("res://sahneler/ogretmen.tscn"))
	%NasilDugmesi.pressed.connect(func(): %NasilPaneli.visible = true)
	%NasilKapatDugmesi.pressed.connect(func(): %NasilPaneli.visible = false)
	%KaynaklarDugmesi.pressed.connect(func(): %KaynakPaneli.visible = true)
	%KapatDugmesi.pressed.connect(func(): %KaynakPaneli.visible = false)
	%KaynakMetni.text = kaynak_listesi()
	$Arayuz/NasilPaneli/Kutu/NasilMetin.text = NASIL_METNI
	$Arayuz/NasilPaneli/Kutu/NasilMetin.add_theme_font_size_override("font_size", 16)
	baslangic_kutusunu_kur()
	pasaport_dugmesi = Button.new()
	pasaport_dugmesi.text = "Gezi pasaportum   ›"
	Cini.dugme(pasaport_dugmesi, Cini.DENIZ)
	pasaport_dugmesi.add_theme_font_override("font", Cini.BASLIK)
	pasaport_dugmesi.custom_minimum_size = Vector2(0, 46)
	pasaport_dugmesi.add_theme_font_size_override("font_size", 18)
	pasaport_dugmesi.pressed.connect(pasaportu_ac)
	%YolaCikDugmesi.get_parent().add_child(pasaport_dugmesi)
	%Kameralar.add_child(Ses.dugme())
	kameraya_git("Genel", 0.0)
	guncelle()
	Ekran.izle(self, yerlestir)

	# Şehirden dönülünce ürünleri tamamlanan yemek kendiliğinden pişer
	if not Oyun.oyuncular.is_empty() and not Oyun.oyun_bitti and not Oyun.hazir_yemekler(Oyun.aktif()).is_empty():
		await get_tree().create_timer(0.7).timeout
		_on_pisir()
	elif Oyun.oyun_bitti:
		await get_tree().create_timer(0.4).timeout
		Ses.cal("zafer")
		Afis.konfeti($Arayuz, 140)


# Sağ sayfadaki iki biletin yazısı, seçimi ve işaretleri çalışırken çizilir.
class Bilet extends Button:
	const RESIM := preload("res://gorseller/defter/bilet.webp")
	var ders: bool

	func _init(kisa: bool) -> void:
		ders = kisa
		custom_minimum_size.y = 121
		toggle_mode = true
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tooltip_text = "Ders modu" if ders else "Tam oyun"
		accessibility_name = tooltip_text
		for stil in Cini.DURUMLAR:
			add_theme_stylebox_override(stil, StyleBoxEmpty.new())

	func _draw() -> void:
		var alan := Rect2(0, 0.19 if ders else 0.516, 1, 0.317)
		alan.position *= RESIM.get_size()
		alan.size *= RESIM.get_size()
		var r := Rect2(Vector2.ZERO, size)
		if is_hovered():
			r.position.y -= 3
		draw_texture_rect_region(RESIM, r, alan)
		var sol := Vector2(49, r.position.y + 60)
		draw_string(Cini.BASLIK, sol, tooltip_text, HORIZONTAL_ALIGNMENT_CENTER, 246, 33, Cini.LACIVERT)
		var detay := "%d tur  ·  ~40 dk" % Kurallar.DERS_TUR_SAYISI if ders else "%d tur" % Kurallar.TUR_SAYISI
		draw_string(Cini.METIN, sol + Vector2(0, 29), detay, HORIZONTAL_ALIGNMENT_CENTER, 246, 21, Cini.LACIVERT)
		if button_pressed:
			var p := Vector2(size.x-38, r.position.y+24)
			draw_circle(p, 23, Cini.KAGIT, true, -1, true)
			draw_circle(p, 20, Cini.ATES, false, 3, true)
			draw_polyline(PackedVector2Array([p+Vector2(-11,0),p+Vector2(-4,8),p+Vector2(12,-11)]), Cini.ATES, 5, true)


func tam_resim(doku: Texture2D) -> TextureRect:
	var t := TextureRect.new()
	t.texture = doku
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	$Arayuz.add_child(t)
	$Arayuz.move_child(t, 0)
	return t


func baslangic_kutusunu_kur() -> void:
	var kutu: VBoxContainer = %Sayilar.get_parent()
	kapak = Control.new()
	kapak.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	kapak.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$Arayuz.add_child(kapak)
	$Arayuz.move_child(kapak, 0)
	for i in 3:
		var sayfa := TextureRect.new()
		sayfa.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sayfa.stretch_mode = TextureRect.STRETCH_SCALE
		sayfa.mouse_filter = Control.MOUSE_FILTER_IGNORE
		kapak.add_child(sayfa)
		kapak_parcalari.append(sayfa)
	mutfak_resmi = tam_resim(SOFRA)
	servis = HFlowContainer.new()
	servis.alignment = FlowContainer.ALIGNMENT_CENTER
	servis.add_theme_constant_override("h_separation", 12)
	servis.add_theme_constant_override("v_separation", 6)
	mutfak_masasi = tam_resim(SOFRA)
	mutfak_yuzleri = tam_resim(SOFRA)
	for parca in [mutfak_masasi, mutfak_yuzleri]:
		parca.reparent(mutfak_resmi, false)
	mutfak_resmi.add_child(servis)
	$Arayuz/SolPanel.add_theme_stylebox_override("panel", Cini.pano(false, 24, 30))
	for p in [%NasilPaneli, %KaynakPaneli]:
		p.add_theme_stylebox_override("panel", Cini.pano(false, 42, 40))
		p.get_node("Kutu").add_theme_constant_override("separation", 16)
	for d in [%NasilKapatDugmesi, %KapatDugmesi]:
		d.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		d.custom_minimum_size = Vector2(204, 43)
	for baslik in [$Arayuz/NasilPaneli/Kutu/NasilBaslik, $Arayuz/KaynakPaneli/Kutu/KaynakBaslik]:
		baslik.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		baslik.custom_minimum_size.y = 60
		baslik.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	%KaynakMetni.custom_minimum_size.x = 0
	%KaynakMetni.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	$Arayuz/KaynakPaneli/Kutu/Kaydirma.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	for p in [$Arayuz/KameraPaneli, $Arayuz/MesajPaneli, %RafPaneli]:
		p.add_theme_stylebox_override("panel", Cini.pano(false, 12, 9, false))
	for etiket in [%Bilgi, %Skor, %Mesaj, %RafBilgi, %Soru, %Aciklama, %KaynakMetni, $Arayuz/NasilPaneli/Kutu/NasilMetin]:
		etiket.add_theme_color_override("font_color", Cini.LACIVERT)
	var logo := $Arayuz/SolPanel/Kutu/BaslikSatiri/Baslik
	logo.text = "Ocak Sönmesin"
	%LogoSimge.hide()
	logo.get_parent().alignment = BoxContainer.ALIGNMENT_CENTER
	for l in [logo, %Soru, $Arayuz/NasilPaneli/Kutu/NasilBaslik, $Arayuz/KaynakPaneli/Kutu/KaynakBaslik]:
		l.add_theme_font_override("font", Cini.BASLIK)
		l.add_theme_color_override("font_color", Cini.LACIVERT)
	for d in [%DevretDugmesi, %NasilKapatDugmesi, %KapatDugmesi]:
		Cini.dugme(d, Cini.DENIZ)
	%Bilgi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	%RafBilgi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	%SiraEtiketi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	%YolaCikDugmesi.custom_minimum_size.y = 50
	%YolaCikDugmesi.add_theme_font_override("font", Cini.BASLIK)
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
	%NasilDugmesi.text = "Nasıl oynanır?"
	for d in $Arayuz/AltDugmeler.get_children():
		Cini.dugme(d, Cini.LACIVERT)
	for d in %Kameralar.get_children():
		d.toggle_mode = true
		Cini.dugme(d, Cini.DENIZ, true)
	%BaslangicKutusu.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	kutu.add_theme_constant_override("separation", 7)
	kutu.alignment = BoxContainer.ALIGNMENT_CENTER
	oyun_adi = Afis.cip("", 26, Cini.ATES)
	oyun_adi.add_theme_font_override("font", Cini.BASLIK)
	kutu.add_child(oyun_adi)
	kutu.move_child(oyun_adi, 0)
	for ders in [true, false]:
		var bilet := Bilet.new(ders)
		bilet.button_pressed = ders == ders_secili
		bilet.pressed.connect(mod_sec.bind(bilet))
		kutu.add_child(bilet)
		kutu.move_child(bilet, 1 + mod_dugmeleri.size())
		mod_dugmeleri.append(bilet)
	%Soru.text = "Oyuncu sayısı"
	%Soru.add_theme_font_size_override("font_size", 24)
	%Aciklama.add_theme_font_size_override("font_size", 17)
	%Sayilar.add_theme_constant_override("separation", 22)
	for d in %Sayilar.get_children():
		d.text = d.text.left(1)
		d.toggle_mode = true
		d.accessibility_name = d.text + " oyuncu"
		d.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		d.custom_minimum_size = Vector2(84, 79)
		d.add_theme_font_size_override("font_size", 42)
		d.add_theme_font_override("font", Cini.BASLIK)
		d.pressed.connect(sayi_sec.bind(int(d.text)))
	sayi_sec(sayi, false)
	baslat = Button.new()
	baslat.name = "YolaCik"
	baslat.text = "Yola çık   ›"
	baslat.custom_minimum_size = Vector2(390, 72)
	baslat.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	baslat.add_theme_font_override("font", Cini.BASLIK)
	baslat.add_theme_font_size_override("font_size", 34)
	Cini.dugme(baslat, Cini.ATES)
	baslat.pressed.connect(func(): _on_oyun_baslat(sayi))
	baslat.draw.connect(_isaret_ciz)
	%Soru.draw.connect(_yaprak_ciz)
	kutu.add_child(baslat)
	devam_dugmesi = Button.new()
	devam_dugmesi.custom_minimum_size = Vector2(392, 45)
	devam_dugmesi.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	devam_dugmesi.add_theme_font_size_override("font_size", 18)
	devam_dugmesi.pressed.connect(_on_kayittan_devam)
	Cini.dugme(devam_dugmesi, Cini.DENIZ)
	kutu.add_child(devam_dugmesi)


# Kapaktaki kırmızı baskının iki yanındaki kısa ışınlar.
func _isaret_ciz() -> void:
	for yon in [-1, 1]:
		var uc := Vector2(0 if yon < 0 else baslat.size.x, baslat.size.y / 2)
		for i in [-1, 0, 1]:
			var bas := uc + Vector2(yon * 9, i * 13)
			baslat.draw_line(bas, bas + Vector2(yon * (18 if i == 0 else 13), i * 7), Cini.ATES, 4.2, true)


func _yaprak_ciz() -> void:
	var e := %Soru as Label
	var orta := e.size * 0.5
	for yon in [-1, 1]:
		var dal := orta + Vector2(yon * 103, 1)
		e.draw_line(dal, dal + Vector2(yon * 47, -2), Cini.YESIL, 1.5, true)
		for i in 7:
			var a := dal + Vector2(yon * i * 6, 0)
			var v := Vector2(yon * 13, 9 if i % 2 else -11)
			var en := v.orthogonal() * 0.24
			e.draw_colored_polygon(PackedVector2Array([a, a + v * 0.55 + en, a + v, a + v * 0.55 - en]), Cini.YESIL if i % 2 else Color("789348"))


func mod_sec(bilet: Bilet) -> void:
	ders_secili = bilet.ders
	Ses.cal("kart")
	for m in mod_dugmeleri:
		m.set_pressed_no_signal(m == bilet)
		m.queue_redraw()


func sayi_sec(no: int, sesli := true) -> void:
	sayi = no
	if sesli:
		Ses.cal("kart")
	for d in %Sayilar.get_children():
		d.set_pressed_no_signal(int(d.text) == no)
		Cini.dugme(d, Color("b1d4c1"), true, Cini.Bicim.PUL)
		for durum in ["font_color", "font_hover_color", "font_focus_color"]:
			d.add_theme_color_override(durum, Cini.LACIVERT)


func kapagi_goster(acik: bool) -> void:
	kapak.visible = acik
	oyun_adi.visible = Oyun.oyun_bitti
	mutfak_resmi.visible = not acik and gorunen == "Genel"
	for p in [$Arayuz/SolPanel, $Arayuz/KameraPaneli, $Arayuz/MesajPaneli]:
		p.visible = not acik
	$Arayuz/SolPanel.visible = not acik and (gorunen == "Genel" or not Ekran.dik)
	yerlestir.call_deferred()
	if acik:
		%RafPaneli.hide()
	if acik:
		kapak.modulate.a = 0
		kapak.create_tween().tween_property(kapak, "modulate:a", 1.0, 0.32)


# Bütün parçaları ekrana göre dizer: yatayda defter iki sayfa, dik telefonda alt alta.
func yerlestir() -> void:
	var e := Ekran.boy()
	var dik := Ekran.dik
	kapagi_diz(e, dik)
	for d in mod_dugmeleri:
		d.custom_minimum_size.y = 112 if Ekran.basik else 121
	for d in %Sayilar.get_children():
		d.custom_minimum_size = Vector2(76, 70) if Ekran.basik else Vector2(84, 79)

	if dik:      # yüzler, sıra kartının üstünde kalsın
		var ust := e.y * 0.45
		mutfak_yuzleri.texture = Ekran.kirp(SOFRA, Vector2(e.x, ust), Vector2(0.80, 0.0), Rect2(0, 0, 1, 0.70))
		Ekran.yerles(mutfak_yuzleri, Rect2(0, 0, 1, 0), 0, 0, 0, ust)
		mutfak_masasi.texture = Ekran.kirp(SOFRA, Vector2(e.x, e.y - ust), Vector2(0.5, 1.0), Rect2(0.32, 0.74, 0.60, 0.26))
		Ekran.yerles(mutfak_masasi, Rect2(0, 0, 1, 1), 0, ust, 0, 0)
	else:
		mutfak_resmi.texture = Ekran.kirp(SOFRA, e, Vector2(0.5, 0.3 if Ekran.basik else 0.0))
	mutfak_yuzleri.visible = dik
	mutfak_masasi.visible = dik
	%Kamera.keep_aspect = Camera3D.KEEP_WIDTH if dik else Camera3D.KEEP_HEIGHT
	kameraya_git(gorunen, 0.0)
	if not Oyun.oyuncular.is_empty():
		masayi_kur(Oyun.aktif())
	var panel := $Arayuz/SolPanel
	var alt := $Arayuz/AltDugmeler
	var acik := kapak.visible
	var gorunenler := alt.get_children().filter(func(d): return d.visible).size()
	alt.columns = gorunenler if acik or dik else 1
	$Arayuz/SolPanel/Kutu/BaslikSatiri.visible = not dik and not Ekran.basik
	%Kameralar.add_theme_constant_override("separation", 8 if dik else 6)
	for p in [%NasilPaneli, %KaynakPaneli]:
		var yari := Vector2(minf(520, e.x / 2 - 18), minf(310, e.y / 2 - 22))
		if dik:
			yari.y = minf(480, e.y / 2 - 40)
		Ekran.yerles(p, Rect2(0.5, 0.5, 0, 0), -yari.x, -yari.y, yari.x, yari.y)
	if not dik:
		Ekran.yerles(panel, Rect2(0, 0, 0, 0), 14, 14, 314, 140)
		Ekran.yerles($Arayuz/KameraPaneli, Rect2(1, 1, 0, 0), -336, -78, -14, -12)
		Ekran.yerles($Arayuz/MesajPaneli, Rect2(0, 1, 1, 0), 328, -78, -350, -12)
		Ekran.yerles(%RafPaneli, Rect2(1, 1, 0, 0), -322, -238, -14, -88)
		var masa_ustu := 0.565 if not Ekran.basik else 0.55
		Ekran.yerles(servis, Rect2(0.265, masa_ustu, 0.715, 0.30), 0, 0, 0, 0)
		if not acik:
			Ekran.yerles(alt, Rect2(0, 1, 0, 0), 14, -135, 314, -14)
		return
	# Dik ekran: aşağıdan yukarıya doğru diz (başparmak düğmelere kolay ulaşsın)
	var y := -10.0
	Ekran.yerles($Arayuz/KameraPaneli, Rect2(0, 1, 1, 0), 10, y - 70, -10, y)
	y -= 78
	Ekran.yerles($Arayuz/MesajPaneli, Rect2(0, 1, 1, 0), 10, y - 78, -10, y)
	y -= 88
	if not acik:
		Ekran.yerles(alt, Rect2(0, 1, 1, 0), 10, y - 54, -10, y)
	y -= 62
	Ekran.yerles(%RafPaneli, Rect2(0, 1, 1, 0), 60, y - 160, -60, y)
	Ekran.yerles(servis, Rect2(0, 1, 1, 0), 10, y - 186, -10, y)
	y -= 200
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	Ekran.yerles(panel, Rect2(0, 1, 1, 0), 24, y - 100, -24, y)


func kapagi_diz(e: Vector2, dik: bool) -> void:
	var sayfa_orta := Vector2.ZERO        # sağ sayfanın ortası
	kapak_parcalari[2].visible = dik
	if dik:
		var alt_boy := maxf(e.y * 0.5, 690.0)
		kapak_parcalari[0].texture = null
		var ust := Vector2(e.x, e.y - alt_boy)
		kapak_parcalari[1].texture = Ekran.kirp(DEFTER, ust, Vector2(0.35, 0.02), Rect2(0, 0, 0.492, 1))
		kapak_parcalari[1].position = Vector2.ZERO
		kapak_parcalari[1].size = ust
		kapak_parcalari[2].texture = Ekran.kirp(DEFTER, Vector2(e.x, alt_boy), Vector2(0.0, 0.5), Rect2(0.507, 0, 0.493, 1))
		kapak_parcalari[2].position = Vector2(0, ust.y)
		kapak_parcalari[2].size = Vector2(e.x, alt_boy)
		sayfa_orta = Vector2(e.x * 0.47, ust.y + alt_boy * 0.455)
	else:
		var oran := DEFTER.get_size().x / DEFTER.get_size().y
		var boyut := Vector2(minf(e.x, e.y * oran), minf(e.y, e.x / oran))
		var kose := (e - boyut) / 2.0
		kapak_parcalari[0].texture = Ekran.kirp(DEFTER, e)
		kapak_parcalari[0].modulate = Color(0.42, 0.36, 0.34)
		kapak_parcalari[0].size = e
		kapak_parcalari[1].texture = DEFTER
		kapak_parcalari[1].position = kose
		kapak_parcalari[1].size = boyut
		sayfa_orta = kose + boyut * Vector2(0.711, 0.446)
	Ekran.yerles(%BaslangicKutusu, Rect2(0, 0, 0, 0), sayfa_orta.x - 240, sayfa_orta.y, sayfa_orta.x + 240, sayfa_orta.y)
	if kapak.visible:
		var alt_y: float = e.y - 66.0 if dik else kapak_parcalari[1].position.y + kapak_parcalari[1].size.y * (0.895 if not Dokunma.acik else 0.885)
		Ekran.yerles($Arayuz/AltDugmeler, Rect2(0, 0, 0, 0), sayfa_orta.x - 240, alt_y, sayfa_orta.x + 240, alt_y + 39)


func _process(_delta: float) -> void:
	%AtesIsigi.light_energy = 0.8 + 0.25 * sin(Time.get_ticks_msec() * 0.02) * randf()


func kameraya_git(gorunum: String, sure: float = 0.8) -> void:
	gorunen = gorunum
	mutfak_resmi.visible = gorunum == "Genel" and not kapak.visible
	$Arayuz/SolPanel.visible = not kapak.visible and (gorunum == "Genel" or not Ekran.dik)
	%RafPaneli.hide()
	for d in %Kameralar.get_children():
		d.set_pressed_no_signal(d.name == gorunum)
	var yerler := KAMERA_DIK if Ekran.dik else KAMERA_YERLERI
	var yer: Vector3 = yerler[gorunum][0]
	var bakis: Vector3 = yerler[gorunum][1]
	var hedef := Transform3D(Basis(), yer).looking_at(bakis, Vector3.UP)
	if sure <= 0.0:
		%Kamera.global_transform = hedef
		return
	var hareket := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	hareket.tween_property(%Kamera, "global_transform", hedef, sure)


func _on_oyun_baslat(oyuncu_sayisi: int) -> void:
	Oyun.yeni_oyun(oyuncu_sayisi, ders_secili)
	kameraya_git("Genel", 0.0)
	%Soru.text = "Kaç oyuncu oynayacak?"
	guncelle()
	Afis.goster($Arayuz, "🎲 OYUN BAŞLADI!", "%s · %d oyuncu · %d tur" % ["Ders modu" if ders_secili else "Tam oyun", oyuncu_sayisi, Oyun.tur_sayisi()], Color(0.80, 0.42, 0.10), 1.2)
	%Mesaj.text = "🎲 Oyun başladı! %s, 'Sipariş Al' ile Lezzet Haritası'na geçin." % Oyun.oyuncu_adi()


func _on_kayittan_devam() -> void:
	if Oyun.yukle():
		guncelle()
		Afis.goster($Arayuz, "› KALDIĞINIZ YERDEN", "Tur %d · Sıra %s" % [Oyun.tur, Oyun.oyuncu_adi()], Color(0.20, 0.50, 0.30), 1.2)


func guncelle() -> void:
	var basladi := not Oyun.oyuncular.is_empty()
	kapagi_goster(not basladi or Oyun.oyun_bitti)
	%Soru.text = "Oyuncu sayısı"
	baslat.text = "Yeniden oyna   ›" if Oyun.oyun_bitti else "Yola çık   ›"
	%BaslangicKutusu.visible = not basladi or Oyun.oyun_bitti
	var kayit_var := Oyun.kayit_var_mi() and not basladi
	devam_dugmesi.visible = kayit_var
	if kayit_var:
		devam_dugmesi.text = "Devam et  ·  " + Oyun.kayit_ozeti()
	if not basladi:
		%SiraEtiketi.text = "Oyun başlamadı"
		%Bilgi.text = ""
		%Skor.text = ""
		%Aciklama.text = "Günün lezzeti   •   %s   +%d puan" % [
			Veri.oyun_illeri[Oyun.gunun_lezzeti()]["yemek"], Kurallar.PUAN_GUNUN_LEZZETI]
		%Mesaj.text = "Hoş geldiniz! Oyun türünü ve oyuncu sayısını seçin."
		for dugme in [%YolaCikDugmesi, %PisirDugmesi, %DevretDugmesi, pasaport_dugmesi]:
			dugme.visible = false
		return

	var oyuncu: Dictionary = Oyun.aktif()
	var o_renk: Color = Oyun.OYUNCU_RENKLERI[Oyun.sira % 4]
	%SiraEtiketi.text = "♟ Sıra: %s  (Tur %d/%d)" % [Oyun.oyuncu_adi(), mini(Oyun.tur, Oyun.tur_sayisi()), Oyun.tur_sayisi()]
	%SiraEtiketi.add_theme_stylebox_override("normal", Cini.baski(o_renk.darkened(0.3), 4, 5))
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
		var isaret := "› " if o["no"] == oyuncu["no"] else "   "
		skor += "%sOyuncu %d: %d puan (%d yemek)\n" % [isaret, o["no"], Oyun.puan(o), o["yemekler"].size()]
	%Skor.text = skor.strip_edges()

	if Oyun.oyun_bitti:
		var kazanan: Dictionary = Oyun.siralama_tablosu()[0]
		oyun_adi.text = "Sofra hazır!   •   Oyuncu %d kazandı" % kazanan["no"]
		%Aciklama.text = "%d puan   ·   %d yemek   ·   %d ürün" % [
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
	kameraya_git("Genel")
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
		return
	Afis.goster($Arayuz, "SIRA: %s" % Oyun.oyuncu_adi().to_upper(), "Hazır olunca 'Sipariş Al' düğmesine basın.", Oyun.OYUNCU_RENKLERI[Oyun.sira % 4], 1.0)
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
	kitap.add_theme_stylebox_override("panel", Cini.pano(false, 38, 33))
	kitap.custom_minimum_size = Vector2(Ekran.en(1160, 56), 0)
	orta.add_child(kitap)
	var kutu := VBoxContainer.new()
	kutu.add_theme_constant_override("separation", 10)
	kitap.add_child(kutu)
	var damgalar: Array = oyuncu.get("damgalar", [])
	var ad := Afis.etiket(("Gezi pasaportu\nOyuncu %d  ·  %d / 42 damga" if Ekran.dik else "Gezi pasaportu    ·    Oyuncu %d    ·    %d / 42 damga") % [oyuncu["no"],damgalar.size()], 30, Cini.LACIVERT)
	ad.add_theme_font_override("font", Cini.BASLIK)
	kutu.add_child(ad)
	kutu.add_child(Afis.etiket("Her doğru cevap o miras alanının damgasını basar. Bir bölgenin bütün damgalarını topla!", 16, Color(0.35, 0.30, 0.25)))
	var izgara := GridContainer.new()
	izgara.columns = 2 if Ekran.dik else 4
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
		sayfa.custom_minimum_size = Vector2(0 if Ekran.dik else 256, 0)
		sayfa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var s_kutu := VBoxContainer.new()
		s_kutu.add_theme_constant_override("separation", 3)
		sayfa.add_child(s_kutu)
		var toplam := 0
		for p in iller:
			for k in 2:
				if "%d_%d" % [p, k] in damgalar:
					toplam += 1
		var baslik := Afis.etiket("%s  %d/%d%s" % [bolge, toplam, iller.size() * 2, "  🏅" if toplam == iller.size() * 2 else ""], 18, Color.WHITE)
		var bs := Cini.baski(b_renk.darkened(0.17), 6, 5)
		baslik.add_theme_stylebox_override("normal", bs)
		s_kutu.add_child(baslik)
		for p in iller:
			var d1: bool = "%d_0" % p in damgalar
			var d2: bool = "%d_1" % p in damgalar
			var pisti: bool = p in oyuncu["yemekler"]
			var satir := Afis.etiket("%s %s  %s%s" % ["✪" if d1 else "○", "✪" if d2 else "○", Veri.oyun_illeri[p]["il"], "  🍲" if pisti else ""], 17,
				b_renk.darkened(0.25) if (d1 or d2) else Color("695d51"))
			satir.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			s_kutu.add_child(satir)
		izgara.add_child(sayfa)
	var hatira := PanelContainer.new()
	hatira.add_theme_stylebox_override("panel", Cini.pano(false, 12, 8, false))
	var durum := VBoxContainer.new()
	durum.alignment = BoxContainer.ALIGNMENT_CENTER
	hatira.add_child(durum)
	durum.add_child(Afis.cip("Yolculuk özeti",20,Cini.DENIZ))
	var ozet := Afis.cip("%d puan" % Oyun.puan(oyuncu),31,Cini.ATES)
	ozet.add_theme_font_override("font", Cini.BASLIK)
	durum.add_child(ozet)
	durum.add_child(Afis.cip("%d yemek   ·   %d ürün" % [oyuncu["yemekler"].size(),Oyun.malzeme_sayisi(oyuncu)],17,Cini.LACIVERT))
	izgara.add_child(hatira)
	var kapat := Button.new()
	Cini.dugme(kapat, Cini.ATES)
	kapat.text = "Kapat  ×"
	kapat.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	kapat.custom_minimum_size.x = 310
	kapat.custom_minimum_size.y = 50
	kapat.add_theme_font_size_override("font_size", 20)
	kapat.pressed.connect(func():
		pasaport_paneli.queue_free()
		pasaport_paneli = null)
	kutu.add_child(kapat)
	Ses.cal("kart")
	var t := kitap.create_tween()
	kitap.modulate.a = 0.0
	t.tween_property(kitap, "modulate:a", 1.0, 0.2)
	kitap.resized.connect(func(): Ekran.sigdir(kitap, 40))


func _on_raf_uzerinde(plaka: int) -> void:
	if Oyun.oyuncular.is_empty() or kapak.visible or gorunen != "Dolap":
		return
	aktif_raf_plaka = plaka
	var il: Dictionary = Veri.oyun_illeri[plaka]
	var toplanan: Array = Oyun.aktif()["dolap"].get(plaka, [])
	var satirlar: Array = []
	for malzeme in il["malzemeler"]:
		satirlar.append(("✔ " if malzeme in toplanan else "•  ") + malzeme)
	%RafBilgi.text = "📍 %s — %s\n%s" % [il["il"], il["yemek"], "\n".join(satirlar)]
	%RafPaneli.visible = true


# Dokunmatikte: başka yere dokununca raf bilgisi kapanır (rafa dokunulduysa hemen yenisi açılır)
func _unhandled_input(olay: InputEvent) -> void:
	if olay is InputEventScreenTouch and olay.pressed:
		%RafPaneli.visible = false


func _on_raf_cikildi(plaka: int) -> void:
	# Parmak ekrandan kalkınca "fare ayrıldı" sinyali gelir; bilgi okunabilsin diye açık kalsın
	if aktif_raf_plaka == plaka and not Dokunma.parmakla:
		%RafPaneli.visible = false


# Masaya pişen her yemek için oyma ahşap tabak + şeffaf PNG yemek sunumu koyar
func masayi_kur(oyuncu: Dictionary) -> void:
	for eski in servis.get_children():
		eski.queue_free()
	# Ana sayfada son beş tabak, Masa görünümünde bütün sofra.
	var tabaklar: Array = oyuncu["yemekler"].slice(-3 if Ekran.dik else -5)
	if tabaklar.is_empty():
		var ozel: Dictionary = Veri.oyun_illeri[Oyun.gunun_lezzeti()]
		var notum := PanelContainer.new()
		notum.add_theme_stylebox_override("panel", Cini.pano(false, 32, 22))
		notum.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var satir := HBoxContainer.new()
		satir.add_theme_constant_override("separation", 18)
		notum.add_child(satir)
		var ornek := TextureRect.new()
		ornek.texture = Veri.gorsel_yukle(ozel["gorsel"])
		ornek.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ornek.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ornek.custom_minimum_size = Vector2(122, 122)
		Tepsi.ekle(ornek)
		satir.add_child(ornek)
		var anlat := VBoxContainer.new()
		anlat.alignment = BoxContainer.ALIGNMENT_CENTER
		anlat.add_child(Afis.cip("GÜNÜN LEZZETİ", 17, Cini.ATES))
		var yemek_adi := Afis.cip(ozel["yemek"], 25, Cini.LACIVERT)
		yemek_adi.add_theme_font_override("font", Cini.BASLIK)
		anlat.add_child(yemek_adi)
		anlat.add_child(Afis.cip("Sofrana ekle, +%d puan kazan!" % Kurallar.PUAN_GUNUN_LEZZETI, 18, Cini.DENIZ))
		satir.add_child(anlat)
		servis.add_child(notum)
	for plaka in tabaklar:
		var kutu := VBoxContainer.new()
		kutu.custom_minimum_size.x = 162
		servis.add_child(kutu)
		var tabak := TextureRect.new()
		tabak.texture = Veri.gorsel_yukle(Veri.oyun_illeri[plaka]["gorsel"])
		tabak.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tabak.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tabak.custom_minimum_size.y = 146
		Tepsi.ekle(tabak)
		kutu.add_child(tabak)
		var isim := Afis.etiket(Veri.oyun_illeri[plaka]["yemek"], 16, Cini.KAGIT)
		isim.add_theme_stylebox_override("normal", Cini.baski(Cini.LACIVERT, 4, 3))
		kutu.add_child(isim)
	for eski in %Tabaklar.get_children():
		eski.queue_free()
	%BosMasa.visible = oyuncu["yemekler"].is_empty()
	var sira_no := 0
	for plaka in oyuncu["yemekler"]:
		var yemek: Dictionary = Veri.oyun_illeri[plaka]
		var tabak := Node3D.new()
		# Tabaklar masanın ortasında: yatayda beşli, dik telefonda üçlü sıralar
		var sutun := 3 if Ekran.dik else 5
		var satirdaki := mini(sutun, oyuncu["yemekler"].size() - sira_no / sutun * sutun)
		tabak.position = Vector3((sira_no % sutun - (satirdaki - 1) / 2.0) * (0.44 if Ekran.dik else 0.42), 0,
			(0.0 if Ekran.dik else 0.12) + (sira_no / sutun) * 0.40)
		tabak.scale = Vector3.ONE * 1.5
		tabak.add_child(TABAK_MODELI.instantiate())
		var resim := Veri.gorsel_yukle(yemek["gorsel"])
		if resim:
			tabak.add_child(tabaktaki_resim(resim))
		var ad := Label3D.new()
		ad.font = Cini.METIN
		ad.text = yemek["yemek"]
		ad.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		# v0.8: daha kalın ve kontrastlı; komşu tabaklar çakışmasın diye dar ve basamaklı
		ad.fixed_size = true   # kamera uzaklaşınca küçülüp okunmaz hale gelmesin
		ad.pixel_size = (0.00042 if Ekran.dik else 0.00032) / tabak.scale.x
		ad.font_size = 60
		ad.outline_size = 18
		ad.modulate = Color(1.0, 0.97, 0.88)
		ad.outline_modulate = Cini.LACIVERT
		ad.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ad.width = 460
		ad.position = Vector3(0, 0.02, 0.14)
		ad.no_depth_test = true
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
	metin += "Gezginin Defteri çizimleri, portreler, manzara, bitki, miras, malzeme ve yüzey çizimleri OpenAI ImageGen ile üretildi. Şehir maketleri temsilidir. 3B karakter ve yürüyüş animasyonu kodla oluşturuldu. Duraklarda kullanılan fotoğraf fonlarına kâğıt dokusu ve renk efekti uygulandı. Lora ve Source Sans 3 yazı tipleri SIL OFL lisanslıdır.\n"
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
