# Durak açıldığında gezi defterinin manzara sayfası. Şehirde yürürken
# alttaki 3B dünya ve kamera çalışmaya devam eder.
extends Control

const GEZGINLER := preload("res://gorseller/defter/gezgin.webp")
const SUMELA := preload("res://gorseller/defter/sumela.webp")
const LOKANTA := preload("res://gorseller/defter/sofra.webp")
var zemin := TextureRect.new()
var liste := PanelContainer.new()
var manzara := TextureRect.new()
var gezgin := TextureRect.new()
var etiket := Label.new()
var kaynak := Label.new()
var gecis: Tween
var baski := ShaderMaterial.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for c in [zemin, manzara, gezgin, liste, etiket, kaynak]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
	zemin.texture = preload("res://gorseller/defter/atlas.webp")
	zemin.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	liste.add_theme_stylebox_override("panel", Cini.pano(false, 28, 22))
	liste.set_anchors_and_offsets_preset(PRESET_CENTER_LEFT)
	liste.offset_left = 42
	liste.offset_top = 31
	liste.rotation_degrees = -2
	for resim in [zemin, manzara, gezgin]:
		resim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		resim.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		resim.clip_contents = true
	manzara.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	baski.shader = preload("res://veri/suluboya.gdshader")
	baski.set_shader_parameter("kagit", Cini.SAYFA)
	gezgin.texture = GEZGINLER
	gezgin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gezgin.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	# İki gezginin kare çizimini sayfanın sol altına, manzaranın önüne yerleştir.
	gezgin.offset_left = 8
	gezgin.offset_right = 368
	gezgin.offset_top = -438
	gezgin.offset_bottom = -78
	etiket.position = Vector2(36, 91)
	etiket.rotation_degrees = -5
	etiket.add_theme_font_override("font", Cini.BASLIK)
	etiket.add_theme_font_size_override("font_size", 33)
	etiket.add_theme_color_override("font_color", Cini.KAGIT)
	etiket.add_theme_stylebox_override("normal", Cini.pano(true, 24, 10))
	kaynak.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	kaynak.offset_left = 22
	kaynak.offset_top = -135
	kaynak.offset_right = 632
	kaynak.offset_bottom = -109
	kaynak.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	kaynak.add_theme_font_size_override("font_size", 14)
	kaynak.add_theme_color_override("font_color", Cini.KAGIT)
	kaynak.add_theme_stylebox_override("normal", Cini.baski(Color("123348e1"), 9, 2))
	kaynak.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	hide()


var acik_sira := -1
var acik_plaka := 0
const GEZGIN_YERI := Rect2(8, -438, 360, 360)


# Dik ekranda manzara üstte kalır, bilgi kartı altına gelir. alt_sinir: kartın üst kenarı
func yerlestir(ust: float, alt_sinir: float) -> void:
	var e := Ekran.boy()
	var dik := Ekran.dik
	liste.visible = acik_sira < 0 and not dik
	manzara.anchor_bottom = 0.0 if dik else 1.0
	manzara.offset_bottom = alt_sinir + 46.0 if dik else 0.0
	if dik:
		manzara.offset_left = 0
		manzara.offset_right = 0
		var boyu := clampf((alt_sinir - ust) * 0.82, 120.0, 360.0)
		Ekran.yerles(gezgin, Rect2(0, 0, 0, 0), 4, alt_sinir + 14 - boyu, 4 + boyu, alt_sinir + 14)
		if acik_sira < 0:
			manzara.texture = Ekran.kirp(LOKANTA, Vector2(e.x, alt_sinir + 46.0), Vector2(0.87, 0.0), Rect2(0, 0, 1, 0.60))
		Ekran.yerles(kaynak, Rect2(0, 0, 0, 0), 12, alt_sinir - 30, minf(12 + kaynak_eni, e.x - 12), alt_sinir - 4)
		etiket.scale = Vector2.ONE * 0.74
		etiket.position = Vector2(14, ust + 20)
		return
	var oran := 0.86 if Ekran.basik else 1.0
	Ekran.yerles(gezgin, Rect2(0, 1, 0, 0), GEZGIN_YERI.position.x, GEZGIN_YERI.end.y - GEZGIN_YERI.size.y * oran, GEZGIN_YERI.position.x + GEZGIN_YERI.size.x * oran, GEZGIN_YERI.end.y)
	liste.offset_left = 42
	liste.offset_top = 20 if Ekran.basik else 31
	# Resim, geniş ekranda da çocukların yüzü kartın solunda kalacak biçimde kaydırılır
	if acik_sira < 0:
		manzara.texture = Ekran.kirp(LOKANTA, e, Vector2(0.5, 0.06))
		manzara.offset_left = -520
		manzara.offset_right = -520
	elif manzara.material != null:
		manzara.offset_right = -493
	Ekran.yerles(kaynak, Rect2(0, 1, 0, 0), 22, -135, 22 + minf(632, kaynak_eni), -109)
	etiket.position = Vector2(18, 76) if acik_sira < 0 else Vector2(36, 91)
	etiket.scale = Vector2.ONE * minf(0.74, 194.0 / etiket.size.x) if acik_sira < 0 else Vector2.ONE


var kaynak_eni := 632.0


func ac(il: String, plaka: int, sira: int) -> void:
	var lokanta := sira < 0
	acik_sira = sira
	acik_plaka = plaka
	var sumela := plaka == 61 and sira == 0
	var fotograflar: Array = [] if lokanta else Veri.galeri(plaka, sira)
	liste.visible = lokanta
	if lokanta:
		listeyi_yaz(plaka)
	gezgin.visible = not lokanta
	manzara.offset_left = 0
	manzara.material = null
	manzara.anchor_right = 1
	manzara.offset_right = 0
	manzara.visible = true
	kaynak.text = "Temsili çizim   ·   Gezginin Defteri"
	if lokanta:
		# Mutfakta sağda duran çocukları lokantada da aynalamadan göster.
		manzara.offset_left = -520
		manzara.offset_right = -520
		manzara.texture = LOKANTA
	elif sumela:
		manzara.texture = SUMELA
	elif not fotograflar.is_empty():
		# Aynı ilin gerçek manzarasını kâğıt dokusuyla göster. Asıl
		# fotoğraf ve kaynak, karttaki galeride olduğu gibi kalır.
		var dosya: String = fotograflar[mini(1, fotograflar.size()-1)]
		manzara.offset_right = -493
		manzara.texture = Veri.gorsel_yukle(dosya)
		manzara.material = baski
		kaynak.text = "Fon  ·  " + Veri.gorsel_kaynagi(dosya)
	else:
		manzara.visible = false
	kaynak.mouse_filter = Control.MOUSE_FILTER_PASS
	kaynak.tooltip_text = kaynak.text
	kaynak_eni = (kaynak.get_theme_font("font").get_string_size(kaynak.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 23.0)
	etiket.text = "%02d  ·  %s" % [plaka, il]
	etiket.reset_size()
	show()
	if gecis:
		gecis.kill()
	modulate.a = 0
	gecis = create_tween()
	gecis.tween_property(self, "modulate:a", 1.0, 0.24)


# Aşçının iki durak için bıraktığı, oyuncunun dolabına bağlı alışveriş notu.
func listeyi_yaz(plaka: int) -> void:
	for eski in liste.get_children():
		eski.queue_free()
	var alanlar := Veri.ilin_alanlari(plaka)
	var toplanan: Array = Oyun.aktif()["dolap"].get(plaka, [])
	var kutu := VBoxContainer.new()
	kutu.custom_minimum_size.x = 522
	kutu.add_theme_constant_override("separation", 8)
	liste.add_child(kutu)
	var baslik := Afis.cip("Alışveriş listesi", 23, Cini.ATES)
	baslik.add_theme_font_override("font", Cini.BASLIK)
	kutu.add_child(baslik)
	var sutunlar := HBoxContainer.new()
	sutunlar.add_theme_constant_override("separation", 16)
	kutu.add_child(sutunlar)
	for i in mini(2, alanlar.size()):
		var sutun := VBoxContainer.new()
		sutun.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sutunlar.add_child(sutun)
		var yer := Afis.cip("%d  ·  %s" % [i+2, alanlar[i]["alan"]], 17, Cini.KAGIT)
		yer.add_theme_stylebox_override("normal", Cini.baski(Cini.DENIZ if i == 0 else Cini.LACIVERT, 4, 2))
		yer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sutun.add_child(yer)
		for urun in Veri.alanin_urunleri(plaka, i):
			var alindi: bool = urun in toplanan
			var satir := Afis.cip(("✔  " if alindi else "□  ") + urun, 18, Cini.YESIL if alindi else Cini.LACIVERT)
			satir.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			sutun.add_child(satir)
