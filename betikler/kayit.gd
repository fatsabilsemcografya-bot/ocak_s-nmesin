# =====================================================================
# kayit.gd  -  ANONİM OYUN KAYDI
# Yazan: Öğrenci __
# YZ beyanı: Bu dosyanın ilk iskeleti yapay zekâ desteğiyle hazırlandı.
#
# Her hamleyi bir CSV dosyasına yazar. İSİM YAZILMAZ: oyuncular
# "Oyuncu 1, 2..." diye, oyun da rastgele bir oturum koduyla kaydedilir.
# Mutfaktaki "Kayıt klasörü" düğmesi dosyaların olduğu klasörü açar.
# =====================================================================
extends Node

var oturum_kodu: String = ""
var dosya_yolu: String = ""


func _ready() -> void:
	oturum_kodu = "T%d" % randi_range(1000, 9999)
	var zaman := Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	dosya_yolu = "user://kayit_%s_%s.csv" % [zaman, oturum_kodu]
	var dosya := FileAccess.open(dosya_yolu, FileAccess.WRITE)
	if dosya == null:
		return
	dosya.store_string("﻿")  # Excel Türkçe harfleri doğru göstersin
	dosya.store_line("oturum;saat;sure_sn;oyuncu;eylem;il;sonuc")


# Örnek: Kayit.yaz(1, "yol_sinavi", "Kayseri", "3/4 -> 5 adim")
# sure_sn: oyun açıldıktan beri geçen saniye (oyun testinde süre ölçümü için)
func yaz(oyuncu: int, eylem: String, il: String, sonuc: String) -> void:
	var dosya := FileAccess.open(dosya_yolu, FileAccess.READ_WRITE)
	if dosya == null:
		return
	dosya.seek_end()
	dosya.store_line("%s;%s;%d;%d;%s;%s;%s" % [oturum_kodu, Time.get_time_string_from_system(),
		Time.get_ticks_msec() / 1000, oyuncu, eylem, il, sonuc])


func klasoru_ac() -> void:
	OS.shell_open(ProjectSettings.globalize_path("user://"))
