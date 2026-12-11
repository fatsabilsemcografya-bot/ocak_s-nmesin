# =====================================================================
# kavanoz.gd  -  MALZEME KAVANOZU (kodla yapılan küçük 3D model)
# Yazan: Öğrenci __
# YZ beyanı: Bu dosyanın ilk iskeleti yapay zekâ desteğiyle hazırlandı.
#
# Godot'nun hazır şekilleriyle (silindir) bir kavanoz yapar:
#   cam gövde + içindeki renkli malzeme + tahta kapak
# Her malzemenin rengi adından hesaplanır; aynı malzeme hep aynı renktir.
# Kullanım:  var k := Kavanoz.yap("Tereyağı")
# =====================================================================
class_name Kavanoz


static func yap(malzeme: String) -> Node3D:
	var kavanoz := Node3D.new()
	kavanoz.name = "Kavanoz"
	# Malzemenin rengi: adından üretilen bir sayı -> renk tonu (0-1)
	var ton := float(malzeme.hash() % 1000) / 1000.0
	var ic_rengi := Color.from_hsv(ton, 0.75, 0.8)

	# 1) İçindeki malzeme (renkli silindir)
	kavanoz.add_child(silindir(0.028, 0.06, ic_rengi, 0.03))
	# 2) Cam gövde (yarı saydam)
	var cam := silindir(0.032, 0.085, Color(0.85, 0.95, 1.0, 0.3), 0.0425)
	cam.mesh.material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cam.mesh.material.roughness = 0.1
	kavanoz.add_child(cam)
	# 3) Tahta kapak
	kavanoz.add_child(silindir(0.034, 0.015, Color(0.45, 0.28, 0.12), 0.092))
	return kavanoz


# Yarıçapı, boyu, rengi ve yüksekliği verilen bir silindir yapar.
static func silindir(yaricap: float, boy: float, renk: Color, yukseklik: float) -> MeshInstance3D:
	var parca := MeshInstance3D.new()
	var sekil := CylinderMesh.new()
	sekil.top_radius = yaricap
	sekil.bottom_radius = yaricap
	sekil.height = boy
	sekil.radial_segments = 16
	sekil.material = StandardMaterial3D.new()
	sekil.material.albedo_color = renk
	parca.mesh = sekil
	parca.position.y = yukseklik
	return parca
