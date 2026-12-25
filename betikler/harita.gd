# =====================================================================
# harita.gd  -  81 İLLİ KABARTMA TÜRKİYE HARİTASI (v0.9 "Lezzet Haritası")
# Yazan: Öğrenci __
# YZ beyanı: Bu dosyanın ilk iskeleti yapay zekâ desteğiyle hazırlandı.
#
# Lezzet haritası:
#   - İllerin kabartma dokusu il sınırlarıyla aynı koordinat sisteminde.
#   - KIRMIZI IŞIK ANİMASYONU korundu: seçilen il kırmızı yanıp yükselir.
#   - Fare üstüne gelen il parlak maviye döner (tıklamadan önce gör).
#   - Bölge renkleri bir ödüldür: yemeği pişirilen il bölge rengine boyanır
#     ve üstüne yemeğin rozeti konur. Harita oyun boyunca renklenir.
#   - Sipariş aşamasında il adları GİZLİ (isim_gizli); cevabı ele vermesin.
#   - Piyonlar komşu illere zıplar, arkalarında kesik kırmızı rota izi kalır.
# =====================================================================
extends Node3D

signal il_tiklandi(plaka: int)
signal ustune_gelindi(plaka: int)
signal yakinlasti          # parmak iki ilin arasına denk geldi: il seçilmedi, harita büyütüldü

const OLCEK := 0.01                       # 1 harita pikseli = 1 cm (harita ~12,8 m genişlikte)
const ZEMIN_YERI := Vector2(-20, -10)
const ZEMIN_BOYU := Vector2(1280, 540)
const SINIR_MALZEMESI := preload("res://veri/sinir_malzemesi.tres")
const YAZI_TIPI := preload("res://yazitipi/kalin.tres")
const PIYON_OLCEGI := 0.95

# 7 Coğrafi Bölge renkleri (yemeği pişen il bu renge boyanır)
const BOLGE_RENKLERI := {
	"Karadeniz": Color("427447"),
	"Marmara": Color("326291"),
	"Ege": Color("138483"),
	"Akdeniz": Color("d46436"),
	"İç Anadolu": Color("c9972d"),
	"Doğu Anadolu": Color("b73529"),
	"Güneydoğu Anadolu": Color("7f425e"),
}

# İllerin yükseklikleri: vurgulanan iller kabartmanın üstüne yükselir
const YUKSEKLIK_NORMAL := 0.04
const YUKSEKLIK_UZERINDE := 0.05
const YUKSEKLIK_KOMSU := 0.06
const YUKSEKLIK_SARI := 0.10
const YUKSEKLIK_HEDEF := 0.20
const YUKSEKLIK_KIRMIZI := 0.34

# İllerin renkleri
const RENK_NORMAL := Color(0.985, 0.972, 0.94)
const RENK_UZERINDE := Color(0.42, 0.82, 0.98)
const RENK_KOMSU := Color(0.66, 0.92, 0.70)
const RENK_IZ := Color(1.0, 0.90, 0.62)
const RENK_SARI := Color(1.0, 0.84, 0.40)
const RENK_HEDEF := Color(0.98, 0.52, 0.30)
const RENK_KIRMIZI := Color(0.93, 0.16, 0.14)
const KABARTMA := preload("res://gorseller/harita_zemini.jpg")

# Aynı ilde duran 4 piyonun birbirine girmemesi için 4 köşe yuvası
const PIYON_YUVALARI := [
	Vector3(-0.14, 0, 0.10),
	Vector3(0.14, 0, 0.10),
	Vector3(-0.14, 0, -0.10),
	Vector3(0.14, 0, -0.10),
]

var ibare: int = 0               # kırmızı yanan il (ışık gösterisi / cevabı gösterme)
var altlik: Array = []           # sarı yükselen iller
var hedef: int = 0               # seçilen hedef il
var ustundeki: int = 0           # farenin üstünde olduğu il
var yolculuk_modu: bool = false  # rota aşamasında komşu iller vurgulansın mı?
var rota_izi: Array = []         # bu turda geçilen illerin plakaları
var ipucu_iller: Array = []      # altın pusula ipucu (en kısa yol üzerindeki komşular)
var kart_illeri: Array = []      # sipariş kartlarının illeri (kart üstüne gelince)
var isim_gizli: bool = false     # v0.9: sipariş/il bulma aşamasında il adları gizli
var bolge_ipucu: String = ""     # v0.9: bu bölgenin illeri hafifçe boyanır (ipucu)
var fare_vurgusu: bool = true    # fare üstündeki il mavi olsun mu?

var il_parcalari: Dictionary = {}     # plaka -> MeshInstance3D
var hedef_yukseklik: Dictionary = {}  # plaka -> hedef scale.y
var durak_pullari: Dictionary = {}    # plaka -> durak rozeti (21 il + Ordu)
var komsu_pullari: Dictionary = {}    # plaka -> komşu adım halkası + il etiketi (81 il)
var gecici_renkler: Dictionary = {}   # plaka -> [renk, bitiş zamanı (ms)]
var karakterler: Array = []           # her oyuncunun 3B Piyon düğümü
var iz_koku: Node3D                   # rota izi taşlarını tutan düğüm
var nabiz_zamani: float = 0.0
var kamera_tween: Tween = null
var sarsinti: float = 0.0
var son_uzaklik: float = 0.0

@onready var kamera: Camera3D = get_viewport().get_camera_3d()


func _ready() -> void:
	zemini_kur()
	iz_koku = Node3D.new()
	iz_koku.name = "RotaIzleri"
	add_child(iz_koku)

	for plaka in Veri.iller:
		var parca := MeshInstance3D.new()
		parca.name = Veri.iller[plaka]["ad"]
		parca.mesh = il_sekli_yap(Veri.iller[plaka]["poligonlar"])
		parca.set_surface_override_material(0, ust_malzemesi())
		parca.set_surface_override_material(1, yan_malzemesi())
		parca.set_surface_override_material(2, SINIR_MALZEMESI)
		parca.scale.y = YUKSEKLIK_NORMAL
		add_child(parca)
		il_parcalari[plaka] = parca
		hedef_yukseklik[plaka] = YUKSEKLIK_NORMAL
		komsu_pulu_yap(plaka)

	baslangic_hanesi_yap(Kurallar.BASLANGIC_PLAKA)
	for plaka in Veri.oyun_illeri:
		durak_pulu_yap(plaka)

	for i in Oyun.oyuncular.size():
		piyon_olustur(i)
	yenile()
	olcekleri_ayarla()


# ---------------------------------------------------------------------
# DÜZ HARİTA
# ---------------------------------------------------------------------
func yere_cevir(nokta: Vector2, yukseklik: float = 0.0) -> Vector3:
	var orta: Vector2 = Veri.harita_boyutu / 2
	return Vector3((nokta.x - orta.x) * OLCEK, yukseklik, (nokta.y - orta.y) * OLCEK)


func haritaya_cevir(yer: Vector3) -> Vector2:
	return Vector2(yer.x / OLCEK, yer.z / OLCEK) + Veri.harita_boyutu / 2


func il_sekli_yap(poligonlar: Array) -> ArrayMesh:
	var sekil := ArrayMesh.new()
	var ust := SurfaceTool.new()
	var yan := SurfaceTool.new()
	var cizgi := SurfaceTool.new()
	ust.begin(Mesh.PRIMITIVE_TRIANGLES)
	yan.begin(Mesh.PRIMITIVE_TRIANGLES)
	cizgi.begin(Mesh.PRIMITIVE_LINES)
	for poligon in poligonlar:
		for sira in Geometry2D.triangulate_polygon(poligon):
			var nokta: Vector2 = poligon[sira]
			ust.set_uv((nokta - ZEMIN_YERI) / ZEMIN_BOYU)
			ust.set_normal(Vector3.UP)
			ust.add_vertex(yere_cevir(nokta, 1.0))
		for i in poligon.size():
			var a := yere_cevir(poligon[i])
			var b := yere_cevir(poligon[(i + 1) % poligon.size()])
			var dik := Vector3(b.z - a.z, 0, a.x - b.x).normalized()
			for kose in [a, b, b + Vector3.UP, a, b + Vector3.UP, a + Vector3.UP]:
				yan.set_normal(dik)
				yan.add_vertex(kose)
			cizgi.add_vertex(a + Vector3.UP * 1.01)
			cizgi.add_vertex(b + Vector3.UP * 1.01)
	ust.commit(sekil)
	yan.commit(sekil)
	cizgi.commit(sekil)
	return sekil


func ust_malzemesi() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://veri/atlas.gdshader")
	m.set_shader_parameter("kabartma", KABARTMA)
	return m


func yan_malzemesi() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.34, 0.44, 0.48)
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func zemini_kur() -> void:
	var zemin := MeshInstance3D.new()
	var duzlem := PlaneMesh.new()
	duzlem.size = Vector2.ONE * 160.0      # dik ekranda da kenarı görünmesin
	zemin.mesh = duzlem
	zemin.position = yere_cevir(ZEMIN_YERI + ZEMIN_BOYU / 2, -0.01)
	var m := ShaderMaterial.new()
	m.shader = preload("res://veri/deniz.gdshader")
	m.set_shader_parameter("atlas", preload("res://gorseller/defter/atlas.webp"))
	zemin.material_override = m
	add_child(zemin)


static func bolge_rengi(bolge: String) -> Color:
	return BOLGE_RENKLERI.get(bolge, Color(0.85, 0.55, 0.15))


static func duz_malzeme(renk: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = renk
	return m


func etiket_yap(metin: String, kenar: Color, boy: int = 44) -> Label3D:
	var yazi := Label3D.new()
	yazi.name = "Ad"
	yazi.text = metin
	yazi.font = YAZI_TIPI
	yazi.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	yazi.fixed_size = true
	yazi.no_depth_test = true
	yazi.pixel_size = 0.00047
	yazi.font_size = boy
	yazi.outline_size = 20
	yazi.modulate = Cini.KAGIT
	yazi.outline_modulate = kenar
	yazi.position.y = 0.16
	return yazi


func baslangic_hanesi_yap(plaka: int) -> void:
	var kok := Node3D.new()
	kok.name = "BaslangicHanesi"
	var dis := MeshInstance3D.new()
	dis.mesh = Piyon.silindir(0.11, 0.11, 0.02)
	dis.material_override = duz_malzeme(Color(1.0, 0.80, 0.22))
	kok.add_child(dis)
	var ic := MeshInstance3D.new()
	ic.name = "Disk"
	ic.mesh = Piyon.silindir(0.08, 0.08, 0.026)
	ic.material_override = duz_malzeme(Color(0.80, 0.18, 0.12))
	kok.add_child(ic)
	kok.add_child(etiket_yap("★ BAŞLANGIÇ", Color(0.45, 0.10, 0.04), 40))
	add_child(kok)
	durak_pullari[plaka] = kok


# 21 gastronomi durağı: bölge renkli halkalı beyaz rozet.
# Yemek pişirilince rozetin üstüne yemeğin fotoğrafı ve pişirenin renk halkası gelir.
func durak_pulu_yap(plaka: int) -> void:
	var il_bilgi: Dictionary = Veri.oyun_illeri[plaka]
	var b_renk: Color = bolge_rengi(il_bilgi["bolge"])
	var kok := Node3D.new()
	kok.name = "Durak_%d" % plaka

	var halka := MeshInstance3D.new()
	halka.name = "Cerceve"
	halka.mesh = Piyon.silindir(0.085, 0.085, 0.016)
	halka.material_override = duz_malzeme(b_renk)
	kok.add_child(halka)

	var disk := MeshInstance3D.new()
	disk.name = "Disk"
	disk.mesh = Piyon.silindir(0.062, 0.062, 0.022)
	disk.material_override = duz_malzeme(Color(1, 1, 1))
	kok.add_child(disk)

	# Pişince açılan yemek rozeti (koleksiyon)
	var odul := Node3D.new()
	odul.name = "Odul"
	odul.visible = false
	var sahip := MeshInstance3D.new()
	sahip.name = "Sahip"
	sahip.mesh = Piyon.silindir(0.17, 0.17, 0.03)
	sahip.material_override = duz_malzeme(Color.WHITE)
	odul.add_child(sahip)
	var tabak := MeshInstance3D.new()
	tabak.mesh = Piyon.silindir(0.15, 0.15, 0.036)
	tabak.material_override = duz_malzeme(Color(1, 1, 1))
	odul.add_child(tabak)
	var resim := Sprite3D.new()
	resim.texture = Veri.gorsel_yukle(il_bilgi["gorsel"])
	if resim.texture:
		resim.pixel_size = 0.29 / float(resim.texture.get_width())
	resim.rotation.x = -PI / 2
	resim.position.y = 0.04
	resim.shaded = false
	resim.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	odul.add_child(resim)
	kok.add_child(odul)

	kok.add_child(etiket_yap(Veri.iller[plaka]["ad"], b_renk.darkened(0.55)))
	add_child(kok)
	durak_pullari[plaka] = kok


# Rota aşamasında gidilebilecek komşu illeri gösteren parlayan adım taşı
func komsu_pulu_yap(plaka: int) -> void:
	var kok := Node3D.new()
	kok.visible = false
	var halka := MeshInstance3D.new()
	halka.name = "Halka"
	halka.mesh = Piyon.silindir(0.07, 0.07, 0.012)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.15, 0.78, 0.42, 0.9)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halka.material_override = mat
	kok.add_child(halka)
	var ad := etiket_yap("➤ " + Veri.iller[plaka]["ad"], Color(0.05, 0.30, 0.15), 40)
	ad.pixel_size = 0.00072
	ad.position.y = 0.12
	ad.offset.y = 40.0       # yazı, ilin ortasındaki halkayı kapatmasın
	kok.add_child(ad)
	add_child(kok)
	komsu_pullari[plaka] = kok


# ---------------------------------------------------------------------
# PİYONLAR VE ROTA İZİ
# ---------------------------------------------------------------------
func piyon_olustur(i: int) -> void:
	var piyon := Piyon.new()
	piyon.scale = Vector3.ONE * PIYON_OLCEGI
	add_child(piyon)
	piyon.renk_ver(Oyun.OYUNCU_RENKLERI[i % 4])
	piyon.numara_ver(Oyun.oyuncular[i]["no"])
	piyon.aktif_yap(i == Oyun.sira)
	piyon.isinla(karakter_yeri(i, Oyun.oyuncular[i]["konum"]))
	karakterler.append(piyon)


func karakter_yeri(i: int, plaka: int) -> Vector3:
	var ayni_ildekiler := 0
	for o in Oyun.oyuncular:
		if o["konum"] == plaka:
			ayni_ildekiler += 1
	var kayma: Vector3 = Vector3(0, 0, 0.05) if ayni_ildekiler <= 1 else PIYON_YUVALARI[i % 4] * isaret_olcegi
	return il_ustu(plaka) + kayma


func aktif_karakteri_yurut(plaka: int) -> void:
	var onceki_plaka := 0
	if not rota_izi.is_empty():
		onceki_plaka = rota_izi.back()
	rota_izi.append(plaka)
	if onceki_plaka != 0 and onceki_plaka != plaka:
		iz_ciz(onceki_plaka, plaka)
	for i in karakterler.size():
		karakterler[i].aktif_yap(i == Oyun.sira)
	karakterler[Oyun.sira].yuru(karakter_yeri(Oyun.sira, plaka))


func aktif_karakter() -> Node3D:
	return karakterler[Oyun.sira]


func rota_izini_sifirla(baslangic_plaka: int = 0) -> void:
	rota_izi.clear()
	for c in iz_koku.get_children():
		c.queue_free()
	if baslangic_plaka != 0:
		rota_izi.append(baslangic_plaka)


# Defterdeki kesik kırmızı rota, kabartmanın hemen üstünde.
func iz_ciz(a_plaka: int, b_plaka: int) -> void:
	var a := yere_cevir(Veri.iller[a_plaka]["merkez"], 0.085)
	var b := yere_cevir(Veri.iller[b_plaka]["merkez"], 0.085)
	var adet := clampi(ceili(a.distance_to(b) / 0.18), 2, 24)
	var kutu := BoxMesh.new()
	kutu.size = Vector3(0.049, 0.012, a.distance_to(b) * 0.64 / adet)
	kutu.material = duz_malzeme(Cini.ATES)
	for i in adet:
		var cizgi := MeshInstance3D.new()
		cizgi.mesh = kutu
		iz_koku.add_child(cizgi)
		cizgi.look_at_from_position(a.lerp(b, (i + 0.5) / adet), b, Vector3.UP)
	for uc in [a, b]:
		for ic in [false, true]:
			var nokta := MeshInstance3D.new()
			var r := 0.034 if ic else 0.069
			nokta.mesh = Piyon.silindir(r, r, 0.012)
			nokta.material_override = duz_malzeme(Cini.KAGIT if ic else Cini.ATES)
			nokta.position = uc + Vector3.UP * (0.019 if ic else 0.006)
			iz_koku.add_child(nokta)


# ---------------------------------------------------------------------
# KAMERA (neredeyse tepeden bakış; kırmızı il yükselince yanı görünsün diye hafif eğik)
# Yakınlık = kameranın bakılan yere uzaklığı. Açı hiç değişmez; böylece il adları
# yakınlaşınca da uzaklaşınca da aynı boyda kalır.
# ---------------------------------------------------------------------
const EGIM := Vector3(0, 9.6, 2.7)          # bakılan yerden kameraya doğru yön
const HARITA_ORTASI := Vector3(0.15, 0, 0.0)
const HARITA_BOYU := Vector2(13.0, 5.9)
const EN_YAKIN := 2.6

var pay_ust: float = 90.0        # arayüzün kapladığı şeritler (tuval birimi)
var pay_alt: float = 90.0
var pay_yan: float = 0.0
var pay_sag: float = 0.0         # sağda açık duran pano (harita etkinliği)
var ustteki_etiketler_gizli := false


func tan_yari() -> float:
	return tan(deg_to_rad(kamera.fov) / 2.0)


# Verilen alan, arayüz şeritlerinin arasına sığsın diye gereken uzaklık
func sigan_uzaklik(alan: Vector2) -> float:
	var e := Ekran.boy()
	var bos := Vector2(maxf(e.x - pay_yan * 2.0 - pay_sag, 100.0), maxf(e.y - pay_ust - pay_alt, 100.0))
	var birim_en := 2.0 * tan_yari() / e.y            # 1 m uzaklıkta 1 tuval biriminin genişliği
	return maxf(alan.x / (bos.x * birim_en), alan.y / (bos.y * birim_en)) * 1.04


func kamerayi_alana_al(orta: Vector3, alan: Vector2, sure: float) -> void:
	var d := maxf(sigan_uzaklik(alan), EN_YAKIN)
	# Üst ve alt şerit eşit değilse haritayı boş alanın ortasına kaydır
	var birim := 2.0 * d * tan_yari() / Ekran.boy().y
	var bakis := Vector3(orta.x + pay_sag / 2.0 * birim, 0, orta.z - (pay_ust - pay_alt) / 2.0 * birim)
	kamerayi_gotur(bakis + EGIM.normalized() * d, bakis, sure)


func kamerayi_tam_haritaya_al(sure: float = 0.8) -> void:
	son_cerceve = []
	kamerayi_alana_al(HARITA_ORTASI, HARITA_BOYU, sure)


var son_cerceve: Array = []       # en son gösterilen iller (ekran çevrilince yeniden sığdırılır)


# Verilen illerin hepsi görünecek kadar yakınlaş
func kamerayi_illere_al(plakalar: Array, sure: float = 1.0) -> void:
	son_cerceve = plakalar.duplicate()
	var kutu := AABB(il_ustu(plakalar[0]), Vector3.ZERO)
	for p in plakalar:
		kutu = kutu.expand(il_ustu(p))
	kamerayi_alana_al(kutu.get_center(), Vector2(maxf(kutu.size.x + 1.5, 3.0), maxf(kutu.size.z + 1.3, 2.6)), sure)


func kamerayi_yenile() -> void:
	if son_cerceve.is_empty():
		kamerayi_tam_haritaya_al(0)
	else:
		kamerayi_illere_al(son_cerceve, 0)


func kamerayi_gotur(yer: Vector3, bakis: Vector3, sure: float) -> void:
	kamera.fov = 45
	kamera.far = 200.0
	var hedef_hali := Transform3D(Basis(), yer).looking_at(bakis, Vector3.UP)
	if kamera_tween and kamera_tween.is_running():
		kamera_tween.kill()
	if sure <= 0:
		kamera.global_transform = hedef_hali
		olcekleri_ayarla()
		return
	kamera_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	kamera_tween.tween_property(kamera, "global_transform", hedef_hali, sure)


# Kameranın haritaya, bakış çizgisi boyunca uzaklığı
func uzaklik() -> float:
	return kamera.position.distance_to(zemin_noktasi(ekran_ortasi()))


func en_uzak() -> float:
	return sigan_uzaklik(HARITA_BOYU) * 1.12


# 1 metrelik harita ekranda kaç tuval birimi? (telefonda küçük, tahtada büyük)
func metre_birimi() -> float:
	return Ekran.boy().y / (2.0 * maxf(uzaklik(), 0.1) * tan_yari())


# Küçük ekranda rozetler ve piyonlar büyür, yazılar hep okunur boyda kalır
var ad_siniri := 70.0      # harita bundan küçükse 21 ilin adı gizlenir (üst üste binmesin)
var isaret_olcegi: float = 1.0
func olcekleri_ayarla() -> void:
	isaret_olcegi = clampf(92.0 / metre_birimi(), 0.55, 2.1)
	var gizle := metre_birimi() < ad_siniri
	if gizle != ustteki_etiketler_gizli:
		ustteki_etiketler_gizli = gizle
		yenile()
	var yazi := 720.0 / Ekran.boy().y * (1.1 if Ekran.telefon else 1.0)
	for k in karakterler:
		k.yazi_olcegi = yazi / isaret_olcegi
		k.aktif_yap(k.aktif_mi)
	for e in find_children("*", "Label3D", true, false):
		if e.get_parent() is Piyon:
			continue
		if not e.has_meta("boy"):
			e.set_meta("boy", e.pixel_size)
		# Rozet ve piyon büyüyüp küçülse de üstündeki yazı aynı boyda kalsın
		var ust := e.get_parent()
		e.pixel_size = e.get_meta("boy") * yazi / (1.0 if ust == self else isaret_olcegi)
		if ust in komsu_pullari.values():      # uzak hedefte komşular küçük kalır; adları üst üste binmesin
			e.pixel_size *= clampf(metre_birimi() / 105.0, 0.62, 1.0)


# Yanlış cevapta kısa ve hafif sarsıntı (0,25 sn). Fazlası mide bulandırır!
func sars(guc: float = 0.08) -> void:
	sarsinti = guc


# Bir ili kısa süre başka renge boyar (yanlış tıklama, kapma vb.)
func isaretle(plaka: int, renk: Color, sure: float = 0.9) -> void:
	gecici_renkler[plaka] = [renk, Time.get_ticks_msec() + int(sure * 1000)]
	yenile()


# ---------------------------------------------------------------------
# DURUM -> RENK, YÜKSEKLİK, ROZETLER
# ---------------------------------------------------------------------
func aktif_komsular() -> Array:
	if not yolculuk_modu or Oyun.oyuncular.is_empty():
		return []
	var konum: int = Oyun.aktif()["konum"]
	return Veri.iller[konum]["komsular"]


func ili_kim_pisirdi(plaka: int) -> int:
	for i in Oyun.oyuncular.size():
		if plaka in Oyun.oyuncular[i]["yemekler"]:
			return i
	return -1


func il_rengi(plaka: int, komsular: Array) -> Array:   # [renk, yükseklik]
	var simdi := Time.get_ticks_msec()
	if gecici_renkler.has(plaka) and gecici_renkler[plaka][1] > simdi:
		return [gecici_renkler[plaka][0], YUKSEKLIK_SARI]
	if plaka == ibare:
		return [RENK_KIRMIZI, YUKSEKLIK_KIRMIZI]
	if plaka == hedef:
		return [RENK_HEDEF, YUKSEKLIK_HEDEF]
	if plaka in komsular:
		return [RENK_KOMSU.lightened(0.15) if plaka == ustundeki else RENK_KOMSU, YUKSEKLIK_KOMSU]
	if plaka in kart_illeri:
		return [RENK_SARI, YUKSEKLIK_SARI]
	if plaka in altlik:
		return [RENK_SARI, YUKSEKLIK_SARI]
	if fare_vurgusu and plaka == ustundeki:
		return [RENK_UZERINDE, YUKSEKLIK_UZERINDE]
	if plaka in rota_izi:
		return [RENK_IZ, YUKSEKLIK_NORMAL]
	var bolge := Veri.il_bolgesi(plaka)
	if ili_kim_pisirdi(plaka) >= 0:
		return [bolge_rengi(bolge).lightened(0.18), YUKSEKLIK_NORMAL]
	if bolge_ipucu != "" and bolge == bolge_ipucu:
		return [bolge_rengi(bolge).lightened(0.62), YUKSEKLIK_NORMAL]
	return [RENK_NORMAL, YUKSEKLIK_NORMAL]


func yenile() -> void:
	var komsular := aktif_komsular()
	for i in karakterler.size():
		karakterler[i].aktif_yap(i == Oyun.sira)

	for plaka in il_parcalari:
		var r := il_rengi(plaka, komsular)
		hedef_yukseklik[plaka] = r[1]
		var m: ShaderMaterial = il_parcalari[plaka].get_surface_override_material(0)
		m.set_shader_parameter("boya", r[0])
		m.set_shader_parameter("secili", r[0] != RENK_NORMAL)

	for plaka in durak_pullari:
		var pul: Node3D = durak_pullari[plaka]
		var ad_etiketi: Label3D = pul.get_node("Ad")
		if plaka == Kurallar.BASLANGIC_PLAKA:
			ad_etiketi.visible = not isim_gizli and not ustteki_etiketler_gizli and not yolculuk_modu
			continue
		var pisiren := ili_kim_pisirdi(plaka)
		var odul: Node3D = pul.get_node("Odul")
		odul.visible = pisiren >= 0
		if pisiren >= 0:
			(odul.get_node("Sahip") as MeshInstance3D).material_override = duz_malzeme(Oyun.OYUNCU_RENKLERI[pisiren % 4])
		pul.get_node("Cerceve").visible = pisiren < 0
		pul.get_node("Disk").visible = pisiren < 0
		ad_etiketi.visible = not isim_gizli and not ustteki_etiketler_gizli and plaka != hedef and (not yolculuk_modu or (plaka == ustundeki and plaka not in komsular))
		var olcek := 1.3 if (plaka == ibare or plaka in kart_illeri) else 1.0
		pul.scale = Vector3.ONE * olcek * isaret_olcegi

	for plaka in komsu_pullari:
		var kp: Node3D = komsu_pullari[plaka]
		var goster: bool = (plaka in komsular) and (plaka != hedef)
		kp.visible = goster
		if goster:
			var ipucu: bool = plaka in ipucu_iller
			var ad: Label3D = kp.get_node("Ad")
			ad.visible = true
			ad.text = ("🧭 " if ipucu else "") + Veri.iller[plaka]["ad"]
			ad.outline_modulate = Cini.BAKIR.darkened(0.3) if ipucu else Cini.LACIVERT
			var mt: StandardMaterial3D = kp.get_node("Halka").material_override
			mt.albedo_color = Color(1.0, 0.78, 0.15, 0.95) if ipucu else Color(0.15, 0.78, 0.42, 0.9)

	$HedefYazisi.visible = hedef != 0
	if hedef != 0:
		$HedefYazisi.text = "🎯 " + Veri.iller[hedef]["ad"]
	if not Oyun.oyuncular.is_empty():
		var konum: int = Oyun.aktif()["konum"]
		$KonumYazisi.text = "📍 " + Veri.iller[konum]["ad"]
		$KonumYazisi.visible = not isim_gizli and konum != hedef and konum != Kurallar.BASLANGIC_PLAKA


func _process(delta: float) -> void:
	nabiz_zamani += delta * 4.5
	var d := uzaklik()
	if absf(d - son_uzaklik) > 0.02:
		son_uzaklik = d
		olcekleri_ayarla()
	var hiz := clampf(12.0 * delta, 0.0, 1.0)
	for plaka in il_parcalari:
		var parca: MeshInstance3D = il_parcalari[plaka]
		parca.scale.y = lerpf(parca.scale.y, hedef_yukseklik[plaka], hiz)
	for plaka in durak_pullari:
		durak_pullari[plaka].position = il_ustu(plaka)
		durak_pullari[plaka].scale = Vector3.ONE * isaret_olcegi * (1.3 if plaka == ibare or plaka in kart_illeri else 1.0)
	var nabiz := 1.0 + 0.12 * sin(nabiz_zamani)
	for plaka in komsu_pullari:
		var kp: Node3D = komsu_pullari[plaka]
		if kp.visible:
			kp.position = il_ustu(plaka)
			kp.scale = Vector3.ONE * isaret_olcegi
			kp.get_node("Halka").scale = Vector3(nabiz, 1.0, nabiz)
	for i in karakterler.size():
		karakterler[i].scale = Vector3.ONE * PIYON_OLCEGI * isaret_olcegi
		if not karakterler[i].yuruyor:
			karakterler[i].isinla(karakter_yeri(i, Oyun.oyuncular[i]["konum"]))
	if hedef != 0:
		$HedefYazisi.position = il_ustu(hedef) + Vector3(0, 0.4, 0)
	if not Oyun.oyuncular.is_empty():
		$KonumYazisi.position = aktif_karakter().position + Vector3(0, 0.0, 0.15)
	# Geçici renklerin süresi dolunca haritayı tazele
	if not gecici_renkler.is_empty():
		var simdi := Time.get_ticks_msec()
		for p in gecici_renkler.keys():
			if gecici_renkler[p][1] <= simdi:
				gecici_renkler.erase(p)
				yenile()
	# Sarsıntı
	if sarsinti > 0.001:
		kamera.h_offset = randf_range(-sarsinti, sarsinti)
		kamera.v_offset = randf_range(-sarsinti, sarsinti)
		sarsinti = move_toward(sarsinti, 0.0, delta * 0.35)
	elif kamera.h_offset != 0.0:
		kamera.h_offset = 0.0
		kamera.v_offset = 0.0
		sarsinti = 0.0


func il_ustu(plaka: int) -> Vector3:
	return yere_cevir(Veri.iller[plaka]["merkez"], il_parcalari[plaka].scale.y)


# ---------------------------------------------------------------------
# FARE VE DOKUNMA ETKİLEŞİMİ
# ---------------------------------------------------------------------
func il_bul_ekrandan(ekran_noktasi: Vector2) -> int:
	var baslangic := kamera.project_ray_origin(ekran_noktasi)
	var yon := kamera.project_ray_normal(ekran_noktasi)
	var kesisme = Plane(Vector3.UP, YUKSEKLIK_NORMAL).intersects_ray(baslangic, yon)
	if kesisme == null:
		return 0
	return il_bul(haritaya_cevir(kesisme))


func il_bul(nokta: Vector2) -> int:
	for plaka in Veri.iller:
		for poligon in Veri.iller[plaka]["poligonlar"]:
			if Geometry2D.is_point_in_polygon(nokta, poligon):
				return plaka
	return 0


# İl seçilebilir mi? (parmak iki ilin arasındaysa boşuna yakınlaşmasın)
var secim_acik: Callable = func(): return true

const NET_SECIM_BIRIMI := 210.0     # harita bu kadar büyükse parmağın altındaki il doğrudan seçilir

var parmaklar: Dictionary = {}      # parmak no -> ekrandaki yeri
var dokunus_basi := Vector2.ZERO
var dokunma_secimi := false         # parmak kaymadan kalkarsa il seçilir

const FARE_KAYMA_SINIRI := 8.0      # fare bundan az kayarsa hâlâ tıklama sayılır

var fare_basi := Vector2.ZERO
var fare_basili := false            # sol tuş haritanın üstünde basılı
var surukleme := false              # sol ya da sağ tuşla harita kaydırılıyor; bırakınca il seçilmez


func _unhandled_input(olay: InputEvent) -> void:
	if olay is InputEventScreenTouch:
		parmak_degisti(olay)
		return
	if olay is InputEventScreenDrag:
		parmak_kaydi(olay)
		return
	# Godot her dokunuşu bir de fare tıklaması olarak gönderir; il iki kez seçilmesin
	if olay is InputEventMouse and olay.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if olay is InputEventMouseMotion:
		if fare_basili and not (olay.button_mask & MOUSE_BUTTON_MASK_LEFT):
			fare_basili = false      # tuş pencerenin dışında bırakılmış
			surukleme = false
		if fare_basili and not surukleme and olay.position.distance_to(fare_basi) >= FARE_KAYMA_SINIRI:
			surukleme = true
			ustundekini_yaz(0)
			if kamera_tween and kamera_tween.is_running():
				kamera_tween.kill()
		if olay.button_mask & MOUSE_BUTTON_MASK_RIGHT or (fare_basili and surukleme):
			haritayi_tasi(olay.position - olay.relative, olay.position)
			return
		var yeni := il_bul_ekrandan(olay.position)
		if yeni != ustundeki:
			ustundeki = yeni
			yenile()
			ustune_gelindi.emit(yeni)
	elif olay is InputEventMouseButton:
		if olay.button_index == MOUSE_BUTTON_LEFT and olay.pressed:
			fare_basili = true
			surukleme = false
			fare_basi = olay.position
		elif olay.button_index == MOUSE_BUTTON_LEFT:
			# Tuş kaymadan bırakılırsa il seçilir; kaydıysa harita taşınmıştır
			var secildi := fare_basili and not surukleme
			fare_basili = false
			surukleme = false
			var plaka := il_bul_ekrandan(fare_basi) if secildi else 0
			if plaka != 0:
				il_tiklandi.emit(plaka)
		elif olay.button_index == MOUSE_BUTTON_WHEEL_UP and olay.pressed:
			yakinlik_carp(0.88, olay.position)
		elif olay.button_index == MOUSE_BUTTON_WHEEL_DOWN and olay.pressed:
			yakinlik_carp(1.0 / 0.88, olay.position)


# ---------------------------------------------------------------------
# DOKUNMA: tek parmak = seç / kaydır, iki parmak = yakınlaştır
# ---------------------------------------------------------------------
func parmak_degisti(olay: InputEventScreenTouch) -> void:
	if olay.pressed:
		parmaklar[olay.index] = olay.position
		dokunma_secimi = parmaklar.size() == 1
		dokunus_basi = olay.position
		ustundekini_yaz(il_bul_ekrandan(olay.position) if dokunma_secimi else 0)
		return
	if not parmaklar.erase(olay.index):
		return
	if dokunma_secimi and not olay.canceled:
		parmakla_sec(dokunus_basi)
	dokunma_secimi = false


func parmak_kaydi(olay: InputEventScreenDrag) -> void:
	if not parmaklar.has(olay.index):
		return
	var eski: Array = parmaklar.values()
	if dokunma_secimi:
		if olay.position.distance_to(dokunus_basi) < Dokunma.parmak_birimi() * 0.6:
			return      # parmak yalnızca titredi, hâlâ dokunma sayılır
		dokunma_secimi = false
		ustundekini_yaz(0)
	parmaklar[olay.index] = olay.position
	if kamera_tween and kamera_tween.is_running():
		kamera_tween.kill()          # parmak, kendiliğinden giden kamerayı durdurur
	var yeni: Array = parmaklar.values()
	if yeni.size() == 1:
		haritayi_tasi(eski[0], yeni[0])
	elif yeni.size() == 2:
		# Parmakların arası açıldıkça yakınlaş; parmakların ortasındaki yer sabit kalır
		var oran: float = eski[0].distance_to(eski[1]) / maxf(yeni[0].distance_to(yeni[1]), 1.0)
		haritayi_tasi((eski[0] + eski[1]) / 2, (yeni[0] + yeni[1]) / 2)
		yakinlik_carp(oran, (yeni[0] + yeni[1]) / 2)


func _notification(ne: int) -> void:
	if ne == NOTIFICATION_APPLICATION_FOCUS_OUT:   # parmak kalkışı kaybolabilir
		parmaklar.clear()
		dokunma_secimi = false


func ustundekini_yaz(plaka: int) -> void:
	if plaka != ustundeki:
		ustundeki = plaka
		yenile()
		ustune_gelindi.emit(plaka)


# Ekrandaki noktanın harita düzlemindeki yeri
func zemin_noktasi(ekran_noktasi: Vector2) -> Vector3:
	var kesisme = Plane(Vector3.UP, YUKSEKLIK_NORMAL).intersects_ray(
		kamera.project_ray_origin(ekran_noktasi), kamera.project_ray_normal(ekran_noktasi))
	return kesisme if kesisme != null else Vector3.ZERO


func haritayi_tasi(eski: Vector2, yeni: Vector2) -> void:
	kamera.position += zemin_noktasi(eski) - zemin_noktasi(yeni)
	haritada_kal()


# Kamerayı ekrandaki bir noktaya doğru yaklaştırır / uzaklaştırır (o nokta yerinde kalır)
func yakinlik_carp(oran: float, ekran_yeri: Vector2) -> void:
	var tutulan := zemin_noktasi(ekran_yeri)
	var simdi := uzaklik()
	var yeni := clampf(simdi * oran, EN_YAKIN, en_uzak())
	kamera.position += kamera.global_basis.z * (yeni - simdi)
	kamera.position += tutulan - zemin_noktasi(ekran_yeri)
	haritada_kal()


# Harita ekrandan kaçmasın: ekranın ortası hep Türkiye'nin üstünde kalır
func haritada_kal() -> void:
	var orta := zemin_noktasi(ekran_ortasi())
	kamera.position += Vector3(clampf(orta.x, -6.4, 6.4), orta.y, clampf(orta.z, -3.4, 3.4)) - orta


func ekran_ortasi() -> Vector2:
	return get_viewport().get_visible_rect().size / 2


# Verilen yeri ekranın ortasına alarak yumuşakça yakınlaşır / uzaklaşır
func yakinlas(yer: Vector3, oran: float) -> void:
	if kamera_tween and kamera_tween.is_running():
		kamera_tween.kill()
	var yeni := clampf(uzaklik() * oran, EN_YAKIN, en_uzak())
	if yeni >= en_uzak() * 0.93:
		kamerayi_tam_haritaya_al(0.35)
		return
	var bakis := Vector3(clampf(yer.x, -6.4, 6.4), 0, clampf(yer.z, -3.4, 3.4))
	kamerayi_gotur(bakis + EGIM.normalized() * yeni, bakis, 0.35)


# Parmak, fare gibi tek bir noktayı değil bir daireyi gösterir. Dairenin içinde
# hangi ilden ne kadar var diye 17 noktaya bakılır:
#   - Denize / boşluğa dokunulduysa dairedeki il seçilir.
#   - Rota çizerken gidilebilen komşu il öne geçer.
#   - Dairede birden çok il varsa seçim yapılmaz, harita oraya yakınlaşır.
func parmakla_sec(yer: Vector2) -> void:
	var tam_alti := il_bul_ekrandan(yer)
	var paylar := {}
	var noktalar: Array = [yer]
	for i in 8:
		for r in [0.5, 1.0]:
			noktalar.append(yer + Vector2.from_angle(TAU * i / 8) * Dokunma.parmak_birimi() * r)
	for n in noktalar:
		var p := il_bul_ekrandan(n)
		if p != 0:
			paylar[p] = paylar.get(p, 0) + 1
	var komsular := aktif_komsular()
	if komsular.any(func(p): return paylar.get(p, 0) >= 4):
		for p in paylar.keys():
			if not p in komsular:
				paylar.erase(p)
	if paylar.is_empty():
		return
	var secilen: int = paylar.keys().reduce(func(a, b): return a if paylar[a] >= paylar[b] else b)
	if paylar.has(tam_alti):
		secilen = tam_alti
	var digerleri := 0
	for p in paylar:
		if p != secilen:
			digerleri = maxi(digerleri, paylar[p])
	if not secim_acik.call():
		return
	if digerleri >= 4 and paylar[secilen] < 11 and metre_birimi() < NET_SECIM_BIRIMI and uzaklik() > EN_YAKIN * 1.05:
		ustundekini_yaz(0)
		yakinlas(zemin_noktasi(yer), 0.45)
		yakinlasti.emit()
		return
	ustundekini_yaz(secilen)
	il_tiklandi.emit(secilen)


# Yakınlaştırma düğmeleri: her zaman görünür (fare, tahta ve telefon için)
var yakinlik_kutusu: BoxContainer
func yakinlik_dugmelerini_kur(katman: CanvasLayer, sol: bool) -> void:
	yakinlik_kutusu = BoxContainer.new()
	yakinlik_kutusu.vertical = true
	yakinlik_kutusu.add_theme_constant_override("separation", 8)
	yakinlik_kutusu.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT if sol else Control.PRESET_CENTER_RIGHT)
	yakinlik_kutusu.offset_left = 18 if sol else -76
	yakinlik_kutusu.offset_right = yakinlik_kutusu.offset_left + 58
	yakinlik_kutusu.offset_top = 114 if sol else -95
	katman.add_child(yakinlik_kutusu)
	for bilgi in [["+", 0.6, "Yakınlaştır"], ["−", 1.0 / 0.6, "Uzaklaştır"], ["Tümü", 0.0, "Bütün haritayı göster"]]:
		var d := Button.new()
		d.text = bilgi[0]
		d.tooltip_text = bilgi[2]
		d.focus_mode = Control.FOCUS_NONE
		d.custom_minimum_size = Vector2(58, 58)
		d.add_theme_font_size_override("font_size", 17 if bilgi[1] == 0.0 else 32)
		Cini.dugme(d, Cini.LACIVERT)
		d.pressed.connect(func():
			if bilgi[1] == 0.0:
				kamerayi_tam_haritaya_al(0.4)
			else:
				yakinlas(zemin_noktasi(ekran_ortasi()), bilgi[1]))
		yakinlik_kutusu.add_child(d)
