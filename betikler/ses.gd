# =====================================================================
# ses.gd  -  OYUNUN SESLERİ (kodla üretilir, ses dosyası YOKTUR)
# Yazan: Öğrenci __
# YZ beyanı: Bu dosyanın ilk iskeleti yapay zekâ desteğiyle hazırlandı.
#
# Neden kodla? Hazır ses dosyalarında lisans takibi gerekir. Burada her ses
# matematikle (sinüs dalgası, gürültü, sönümlenme) üretilir; telif sorunu yoktur.
#
# Kullanım:   Ses.cal("dogru")      Ses.ortam("ates")      Ses.ortam("")
# Sesler: tik, zipla, dogru, yanlis, urun, pisir, zafer, kart, zar, olay, seri, adim_bitti
# M tuşu ya da 🔊 düğmesi (Ses.dugme()): sesi aç / kapat.
# Her Button'a basınca kendiliğinden "tik" sesi çalar.
# =====================================================================
extends Node

signal sessizlik_degisti

const ORNEK_HIZI := 22050
const SES_DUZEYI_DB := -6.0

var sesler: Dictionary = {}
var oynaticilar: Array = []
var ortam_oynatici: AudioStreamPlayer
var ortam_sesleri: Dictionary = {}
var sessiz: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 8:
		var o := AudioStreamPlayer.new()
		o.volume_db = SES_DUZEYI_DB
		add_child(o)
		oynaticilar.append(o)
	ortam_oynatici = AudioStreamPlayer.new()
	ortam_oynatici.volume_db = SES_DUZEYI_DB - 10.0
	add_child(ortam_oynatici)
	sesleri_uret()
	get_tree().node_added.connect(_on_dugum_eklendi)


func _on_dugum_eklendi(d: Node) -> void:
	if d is BaseButton and not d.has_meta("sessiz"):
		d.pressed.connect(func(): cal("tik"))


func _unhandled_key_input(olay: InputEvent) -> void:
	if olay is InputEventKey and olay.pressed and not olay.echo and olay.keycode == KEY_M:
		sesi_ac_kapat()


func sesi_ac_kapat() -> void:
	sessiz = not sessiz
	AudioServer.set_bus_mute(0, sessiz)
	sessizlik_degisti.emit()


# Klavyesi olmayan dokunmatik ekranlar için ses düğmesi
func dugme() -> Button:
	var d := Button.new()
	d.custom_minimum_size = Vector2(52, 52)
	d.add_theme_font_size_override("font_size", 24)
	d.tooltip_text = "Sesi aç / kapat (M)"
	d.focus_mode = Control.FOCUS_NONE
	d.text = "🔇" if sessiz else "🔊"
	d.pressed.connect(sesi_ac_kapat)
	var yaz := _ses_dugmesini_yaz.bind(d)
	sessizlik_degisti.connect(yaz)
	d.tree_exiting.connect(func(): sessizlik_degisti.disconnect(yaz))
	return d


func _ses_dugmesini_yaz(d: Button) -> void:
	d.text = "🔇" if sessiz else "🔊"


func cal(ad: String, perde: float = 1.0) -> void:
	if not sesler.has(ad):
		return
	for o in oynaticilar:
		if not o.playing:
			o.stream = sesler[ad]
			o.pitch_scale = perde
			o.play()
			return
	oynaticilar[0].stream = sesler[ad]
	oynaticilar[0].play()


func ortam(ad: String) -> void:
	if ad == "":
		ortam_oynatici.stop()
		return
	if ortam_oynatici.stream == ortam_sesleri.get(ad) and ortam_oynatici.playing:
		return
	ortam_oynatici.stream = ortam_sesleri.get(ad)
	ortam_oynatici.play()


# ---------------------------------------------------------------------
# SES ÜRETİMİ
# ---------------------------------------------------------------------
# Örnekleri (-1..1) 16 bitlik WAV akışına çevirir
func wav(ornekler: PackedFloat32Array, dongu: bool = false) -> AudioStreamWAV:
	var baytlar := PackedByteArray()
	baytlar.resize(ornekler.size() * 2)
	for i in ornekler.size():
		baytlar.encode_s16(i * 2, int(clampf(ornekler[i], -1.0, 1.0) * 30000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = ORNEK_HIZI
	s.stereo = false
	s.data = baytlar
	if dongu:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = ornekler.size()
	return s


# Tek bir ton: dalga = "sin", "ucgen", "kare"; f1 -> f2 frekans kayması
func ton(sure: float, f1: float, f2: float = -1.0, dalga: String = "sin", guc: float = 0.6, sonum: float = 6.0) -> PackedFloat32Array:
	if f2 < 0:
		f2 = f1
	var n := int(sure * ORNEK_HIZI)
	var a := PackedFloat32Array()
	a.resize(n)
	var faz := 0.0
	for i in n:
		var t := float(i) / n
		var f := lerpf(f1, f2, t)
		faz += TAU * f / ORNEK_HIZI
		var d := sin(faz)
		if dalga == "ucgen":
			d = 2.0 / PI * asin(sin(faz))
		elif dalga == "kare":
			d = 0.6 if sin(faz) > 0 else -0.6
		var zarf := minf(1.0, t * 40.0) * exp(-sonum * t)   # hızlı giriş + sönümlenme
		a[i] = d * zarf * guc
	return a


func gurultu(sure: float, guc: float = 0.4, sonum: float = 5.0, yumusak: float = 0.0) -> PackedFloat32Array:
	var n := int(sure * ORNEK_HIZI)
	var a := PackedFloat32Array()
	a.resize(n)
	var onceki := 0.0
	for i in n:
		var t := float(i) / n
		var r := randf_range(-1.0, 1.0)
		onceki = lerpf(r, onceki, yumusak)   # basit alçak geçiren süzgeç
		a[i] = onceki * guc * minf(1.0, t * 30.0) * exp(-sonum * t)
	return a


func birlestir(parcalar: Array) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	for p in parcalar:
		a.append_array(p)
	return a


func karistir(a: PackedFloat32Array, b: PackedFloat32Array) -> PackedFloat32Array:
	var n := maxi(a.size(), b.size())
	var c := PackedFloat32Array()
	c.resize(n)
	for i in n:
		c[i] = (a[i] if i < a.size() else 0.0) + (b[i] if i < b.size() else 0.0)
	return c


func sessizlik(sure: float) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	a.resize(int(sure * ORNEK_HIZI))
	return a


func sesleri_uret() -> void:
	var DO := 523.25
	var MI := 659.25
	var SOL := 783.99
	var DO2 := 1046.5
	sesler["tik"] = wav(ton(0.045, 1500, 1100, "sin", 0.35, 12.0))
	sesler["zipla"] = wav(ton(0.14, 320, 760, "ucgen", 0.5, 4.0))
	sesler["dogru"] = wav(birlestir([ton(0.09, DO, -1, "ucgen", 0.5, 3), ton(0.09, MI, -1, "ucgen", 0.5, 3), ton(0.22, SOL, -1, "ucgen", 0.55, 5)]))
	sesler["yanlis"] = wav(birlestir([ton(0.14, 300, 280, "kare", 0.28, 3), ton(0.28, 220, 170, "kare", 0.28, 4)]))
	sesler["urun"] = wav(birlestir([ton(0.07, 988, -1, "kare", 0.3, 2), ton(0.28, 1319, -1, "kare", 0.3, 6)]))
	sesler["seri"] = wav(birlestir([ton(0.07, MI, -1, "ucgen", 0.45, 2), ton(0.07, SOL, -1, "ucgen", 0.45, 2), ton(0.07, DO2, -1, "ucgen", 0.45, 2), ton(0.25, DO2 * 1.26, -1, "ucgen", 0.5, 5)]))
	sesler["kart"] = wav(gurultu(0.18, 0.35, 7.0, 0.55))
	var zar := PackedFloat32Array()
	for i in 7:
		zar.append_array(gurultu(0.035, 0.5, 9.0, 0.2))
		zar.append_array(sessizlik(0.02 + i * 0.012))
	sesler["zar"] = wav(zar)
	var gong := karistir(karistir(ton(1.3, 196, -1, "sin", 0.45, 3.0), ton(1.3, 294, -1, "sin", 0.3, 3.5)), ton(1.3, 392, -1, "sin", 0.2, 4.5))
	sesler["olay"] = wav(gong)
	sesler["adim_bitti"] = wav(birlestir([ton(0.16, 440, -1, "ucgen", 0.45, 3), ton(0.32, 330, -1, "ucgen", 0.45, 4)]))
	var cizirti := gurultu(1.0, 0.25, 2.5, 0.1)
	sesler["pisir"] = wav(karistir(cizirti, birlestir([sessizlik(0.55), ton(0.6, 1568, -1, "sin", 0.35, 5)])))
	sesler["zafer"] = wav(birlestir([ton(0.14, DO, -1, "kare", 0.3, 2), ton(0.14, MI, -1, "kare", 0.3, 2), ton(0.14, SOL, -1, "kare", 0.3, 2),
		ton(0.3, DO2, -1, "kare", 0.32, 2), ton(0.12, SOL, -1, "kare", 0.3, 2), ton(0.6, DO2, -1, "kare", 0.35, 3)]))
	# Ocak ateşi ortam sesi: yumuşak uğultu + ara ara çıtırtı (döngü)
	var ates := gurultu(3.0, 0.10, 0.0, 0.92)
	for k in 26:
		var bas := randi_range(0, ates.size() - 800)
		var cit := gurultu(0.03, randf_range(0.25, 0.5), 10.0, 0.0)
		for i in cit.size():
			ates[bas + i] += cit[i]
	ortam_sesleri["ates"] = wav(ates, true)
