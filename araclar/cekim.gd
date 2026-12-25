# Ekran görüntüsü ve doğrulama aracı (v0.9)
extends Node

var cikti := "user://cekim/"

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and (args[0].begins_with("/") or args[0].contains(":/") or args[0].contains(":\\")):
		cikti = args[0].trim_suffix("/").trim_suffix("\\") + "/"
		args = args.slice(1)
	DirAccess.make_dir_recursive_absolute(cikti)
	var mod := "hepsi"
	if args.size() > 0:
		mod = args[0]
		args = args.slice(1)
	await get_tree().process_frame
	if mod in ["hepsi", "mutfak", "kapak"]:
		var acilis := preload("res://sahneler/mutfak.tscn").instantiate()
		add_child(acilis)
		await bekle(1.0)
		await cek("kapak")
		acilis.queue_free()
		await get_tree().process_frame
	if mod == "hepsi":
		await mutfak_cek()
		await harita_tahta_cek()
		await sehir_cek(61)
		await sehir_cek(22)
	elif mod == "sehir":
		for a in args:
			await sehir_cek(int(a))
	elif mod == "yuru":
		for a in args:
			await yuru_cek(int(a))
	elif mod == "harita":
		await harita_tahta_cek()
	elif mod == "mutfak":
		await mutfak_cek()
	elif mod == "sahne":          # ör. sahne ogretmen harita_etkinligi
		Olcme.asama = "on"
		Olcme.sube = "P"
		Olcme.aktif_kod = "P01"
		for a in args:
			var s: Node = load("res://sahneler/%s.tscn" % a).instantiate()
			add_child(s)
			await bekle(2.0)
			await cek("sahne_" + a)
			s.queue_free()
			await bekle(0.3)
	# Kayıt bittiğinde ateş döngüsünün ses tamponunu boşaltmasını bekle.
	Ses.ortam("")
	await bekle(0.35)
	get_tree().quit()


func _init() -> void:
	Engine.time_scale = 1.5


func bekle(sn: float) -> void:
	await get_tree().create_timer(sn).timeout


func cek(ad: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(cikti + ad + ".jpg", 0.90)
	print("CEKILDI: ", ad)


func vardi_mi(s: Node, durak: String) -> void:
	for i in 60:
		if s.bulundugu_durak == durak:
			break
		await bekle(0.25)
	await bekle(1.4)


func mutfak_cek() -> void:
	Oyun.yeni_oyun(3)
	Oyun.aktif()["dolap"] = {
		38: ["Un", "Kıyma", "Yoğurt", "Sarımsak"],
		61: ["Dana kıyma", "Bayat ekmek", "Sarımsak", "Tuz"],
		45: ["Şeker", "Tarçın", "Zencefil", "Karanfil"],
		65: ["Koyun sütü", "Peynir mayası", "Sirmo otu", "Tuz"],
		32: ["Pirinç", "Kuzu eti", "Nohut"],
		16: ["Döner eti", "Pide"],
	}
	Oyun.pisir()
	Oyun.aktif()["dolap"][32] = ["Pirinç", "Kuzu eti", "Nohut", "Tereyağı"]
	var m: Node = load("res://sahneler/mutfak.tscn").instantiate()
	add_child(m)
	await bekle(1.5)
	m.guncelle()
	m.kameraya_git("Genel", 0.0)
	await bekle(3.1)
	await cek("v09_01_mutfak_genel")
	m.kameraya_git("Masa", 0.0)
	await bekle(1.0)
	await cek("v09_02_masa_seffaf_tabaklar")
	m.kameraya_git("Dolap", 0.0)
	await bekle(1.0)
	await cek("v09_03_dolap_21_il")
	m.kameraya_git("Genel", 0.0)
	Oyun.aktif()["damgalar"] = ["38_0", "38_1", "61_0", "61_1", "60_0", "55_1", "45_0", "65_0", "27_0", "27_1", "21_0"]
	m.pasaportu_ac()
	await bekle(0.8)
	await cek("v09_03b_pasaport")
	m.pasaport_paneli.queue_free()
	m.queue_free()
	await bekle(0.3)


func harita_tahta_cek() -> void:
	Oyun.yeni_oyun(3)
	Oyun.oyuncular[0]["yemekler"] = [61, 35, 27]
	Oyun.oyuncular[1]["yemekler"] = [16]
	Oyun.oyuncular[1]["konum"] = 55
	Oyun.olay = {"kod": "hizli", "baslik": "⏱ Hızlı Servis", "metin": ""}
	Oyun.olay_gosterilecek = false   # olay kartı düğme bekler; çekimde atla
	Oyun.sira_gosterilecek = false
	var h: Node = load("res://sahneler/harita_ekrani.tscn").instantiate()
	add_child(h)
	h.get_node("Kamera").make_current()
	await bekle(1.5)
	await cek("v09_04_lezzet_haritasi")
	h._on_siparis_al()
	await bekle(0.5)
	h.harita.ibare = 38
	h.harita.yenile()
	await bekle(0.25)
	await cek("v09_05_kirmizi_isik")
	await bekle(1.6)
	await cek("v09_06_siparis_kartlari")
	h.siparis_secildi(38)
	await bekle(0.8)
	h._on_il_tiklandi(42)       # yanlış: Konya
	await bekle(0.5)
	await cek("v09_07_ili_bul_sicak_soguk")
	await bekle(1.0)
	h._on_il_tiklandi(38)       # doğru: Kayseri
	await bekle(0.45)
	await cek("v09_08_bulundu_konfeti")
	await bekle(2.8)
	h._on_il_tiklandi(60)       # Ordu -> Tokat (en kısa yol değil: pusula açılır)
	await bekle(1.4)
	await cek("v09_09_rota_pusula")
	h.queue_free()
	await bekle(0.3)

func sehir_cek(plaka: int) -> void:
	Oyun.yeni_oyun(2)
	Oyun.hedef = plaka
	Oyun.aktif()["konum"] = Veri.iller[plaka]["komsular"][0]
	Oyun.ilerle(plaka)
	var s: Node = load("res://sahneler/sehir.tscn").instantiate()
	add_child(s)
	s.get_node("Kamera").make_current()
	await bekle(1.8)
	s.duraga_git("lokanta")
	await vardi_mi(s, "lokanta")
	await cek("v09_sehir_%d_lokanta" % plaka)
	s._on_devam()
	await vardi_mi(s, "bati")
	await cek("v09_sehir_%d_alan" % plaka)
	s._on_devam()
	await bekle(0.8)
	if s.soru.has("dogru"):
		s._on_secenek(s.soru["dogru"])
	await bekle(0.6)
	await cek("v09_sehir_%d_soru" % plaka)
	s.queue_free()
	await bekle(0.3)


# Şehirde yürürken görünen 3B dünya (durak sayfaları kapalı)
func yuru_cek(plaka: int) -> void:
	Oyun.yeni_oyun(2)
	Oyun.hedef = plaka
	Oyun.aktif()["konum"] = Veri.iller[plaka]["komsular"][0]
	Oyun.ilerle(plaka)
	Oyun.lokanta_goruldu = true
	var s: Node = load("res://sahneler/sehir.tscn").instantiate()
	add_child(s)
	s.get_node("Kamera").make_current()
	await bekle(1.6)
	await cek("yuru_%d_1_giris" % plaka)
	var yerler := {"2_sokak": Vector3(0, 0, 24), "3_meydan": Vector3(0, 0, 5.5), "4_bati": Vector3(-14, 0, 0), "5_dogu": Vector3(14, 0, 0)}
	for ad in yerler:
		s.karakter.isinla(yerler[ad] + (Vector3(0, 0, 3) if yerler[ad].x == 0 else Vector3(-signf(yerler[ad].x) * 3, 0, 0)))
		s.kamera_yonu = PI if yerler[ad].x == 0 else signf(yerler[ad].x) * PI / 2
		s.karakter.yuru(yerler[ad])
		await bekle(2.2)
		await cek("yuru_%d_%s" % [plaka, ad])
	s.queue_free()
	await bekle(0.3)
