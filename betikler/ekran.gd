# =====================================================================
# ekran.gd  -  HER EKRANA UYAN DÜZEN (tahta, bilgisayar, tablet, telefon)
# YZ beyanı: Bu dosya yapay zekâ desteğiyle hazırlandı.
#
# Pencere her değiştiğinde (telefon çevrilince de) oyunun "tuval" boyutunu seçer:
#   - Bilgisayar, tahta, yatay tablet : 1280 x 720
#   - Telefon yatay                   : 1138 x 640  (yazılar biraz büyür)
#   - Telefon dik                     :  600 x 1060 (yazılar okunur, düzen alt alta)
# Sahneler Ekran.degisti sinyalini dinler ve kendi "yerlestir()" işlevini çalıştırır.
# =====================================================================
extends Node

signal degisti

const TELEFON_KISA_KENAR := 540.0     # kısa kenarı bundan küçük ekran telefon sayılır (CSS pikseli)

var dik: bool = false        # ekran boyu eninden uzun mu?
var telefon: bool = false
var basik: bool = false      # telefon yatay: yükseklik az, resimler küçülür


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_window().size_changed.connect(uygula)
	uygula()


func uygula() -> void:
	var pencere := get_window()
	var piksel := Vector2(pencere.size)
	if piksel.x < 8 or piksel.y < 8:
		return
	telefon = minf(piksel.x, piksel.y) / piksel_orani() < TELEFON_KISA_KENAR
	dik = piksel.y > piksel.x * 1.05
	basik = telefon and not dik
	var taban := Vector2i(1280, 720)
	if dik:
		taban = Vector2i(600, 1060) if telefon else Vector2i(760, 1060)
	elif basik:
		taban = Vector2i(1138, 640)
	pencere.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	if pencere.content_scale_size != taban:
		pencere.content_scale_size = taban
	degisti.emit.call_deferred()


# Bir CSS pikselinde kaç gerçek piksel var? (telefonlarda 2-4)
func piksel_orani() -> float:
	if OS.has_feature("web"):
		var oran = JavaScriptBridge.eval("window.devicePixelRatio || 1", true)
		return maxf(float(oran), 0.5)
	if OS.has_feature("mobile"):
		return maxf(DisplayServer.screen_get_dpi() / 160.0, 1.0)
	return 1.0


# Tuvalin o anki boyutu (arayüz birimiyle)
func boy() -> Vector2:
	return get_window().get_visible_rect().size


# İstenen genişlik ekrana sığmıyorsa küçültür
func en(istenen: float, bosluk := 28.0) -> float:
	return minf(istenen, boy().x - bosluk)


# Sahne kapanınca bağlantı kendiliğinden kopar; hemen bir kez de çalıştırır
func izle(dugum: Node, islem: Callable) -> void:
	degisti.connect(islem)
	dugum.tree_exiting.connect(func():
		if degisti.is_connected(islem):
			degisti.disconnect(islem))
	islem.call()


# Kodda kısa yazmak için: çapa ve kenar boşluklarını tek satırda verir
static func yerles(c: Control, capa: Rect2, sol: float, ust: float, sag: float, alt: float) -> void:
	c.anchor_left = capa.position.x
	c.anchor_top = capa.position.y
	c.anchor_right = capa.end.x
	c.anchor_bottom = capa.end.y
	c.offset_left = sol
	c.offset_top = ust
	c.offset_right = sag
	c.offset_bottom = alt


# Resmin, verilen kutuyu oranı bozulmadan dolduran parçası. odak: hangi bölge görünsün (0-1)
static func kirp(doku: Texture2D, kutu: Vector2, odak := Vector2(0.5, 0.5), kaynak := Rect2(0, 0, 1, 1)) -> AtlasTexture:
	var tum := Rect2(kaynak.position * doku.get_size(), kaynak.size * doku.get_size())
	var olcek := maxf(kutu.x / tum.size.x, kutu.y / tum.size.y)
	var parca := kutu / olcek
	var a := AtlasTexture.new()
	a.atlas = doku
	a.region = Rect2(tum.position + (tum.size - parca) * odak, parca)
	return a


# Kutu yine de ekrana sığmıyorsa (küçük çerçeve, uzun metin) bütününü küçültür
func sigdir(c: Control, bosluk := 12.0) -> void:
	var ister := c.get_combined_minimum_size()
	var oran := minf(1.0, minf((boy().x - bosluk) / maxf(ister.x, 1.0), (boy().y - bosluk) / maxf(ister.y, 1.0)))
	c.pivot_offset = c.size / 2.0
	c.scale = Vector2.ONE * oran
