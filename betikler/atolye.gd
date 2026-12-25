# Aynı atlası kullanan dekorlar dokuları paylaşır. Her yüzeyin ayrı mipmap
# zinciri olması uzakta komşu hücrenin renginin karışmasını engeller.
class_name Atolye
extends RefCounted

enum { TAS, AHSAP, KIREMIT, SIVA, CINI, BAZALT, CAYIR, TOPRAK, SOKAK }
const DOKU := preload("res://gorseller/anadolu/doku.webp")
const TARLA := preload("res://gorseller/anadolu/tarla.webp")
const BAHCE := preload("res://gorseller/anadolu/bahce.webp")
const PAZAR := preload("res://gorseller/anadolu/pazar.webp")
const MIRAS := preload("res://gorseller/anadolu/miras.webp")
const USTALAR := preload("res://gorseller/anadolu/ustalar.webp")
const YORESEL := preload("res://gorseller/anadolu/yoresel.webp")
const PORTRE := preload("res://gorseller/anadolu/portre.webp")

static var hucreler: Dictionary = {}
static var malzemeler: Dictionary = {}


static func hucre(atlas: Texture2D, no: int, sutun: int, satir: int, pay := 0) -> Texture2D:
	if not hucreler.has(atlas):
		hucreler[atlas] = {}
	if not hucreler[atlas].has(no):
		var adim := atlas.get_size() / Vector2(sutun, satir)
		var xy := Vector2(no % sutun, no / sutun)
		var alan := Rect2i(Vector2i((xy * adim).round()), Vector2i(adim.floor())).grow(-pay)
		# Ufuk çizimleri dosyanın üst %40'ında, alttaki ağaçlara taşmasın.
		if atlas == YORESEL:
			alan.size.y = 411
		if atlas == USTALAR:
			alan.position.x = 0 if no == 0 else 660
			alan.size.x = 655 if no == 0 else 594
		var parca := atlas.get_image().get_region(alan)
		parca.generate_mipmaps()
		hucreler[atlas][no] = ImageTexture.create_from_image(parca)
	return hucreler[atlas][no]


static func doku(no: int) -> Texture2D:
	return hucre(DOKU, no, 3, 3, 3)


static func yuzey(no: int, renk := Color.WHITE, tekrar := 0.4) -> StandardMaterial3D:
	var anahtar := "%d|%s|%s" % [no, renk, tekrar]
	if not malzemeler.has(anahtar):
		var m := StandardMaterial3D.new()
		m.albedo_texture = doku(no)
		m.albedo_color = renk
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * tekrar
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m.roughness = 0.85
		malzemeler[anahtar] = m
	return malzemeler[anahtar]


static func maket(atlas: Texture2D, no: int, sutun: int, satir: int, boy: float) -> Sprite3D:
	var kart := Sprite3D.new()
	kart.texture = hucre(atlas, no, sutun, satir)
	kart.pixel_size = boy / kart.texture.get_height()
	kart.position.y = boy * (0.45 if atlas in [TARLA, PAZAR, USTALAR] else 0.48)
	kart.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	kart.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	kart.alpha_scissor_threshold = 0.86 if atlas == YORESEL else 0.46
	kart.double_sided = true
	kart.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return kart
