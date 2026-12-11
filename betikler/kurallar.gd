# =====================================================================
# kurallar.gd  -  OYUNUN SAYILARI (AYAR DOSYASI)
# Yazan: Öğrenci __
# YZ beyanı: Bu dosyanın ilk iskeleti yapay zekâ desteğiyle hazırlandı.
#
# Oyun testinde oyun çok kolay ya da çok zor gelirse YALNIZCA
# bu sayıları değiştirin. Her değişikliği oyun testi defterine yazın.
# v0.9: SİPARİŞ KARTI -> İLİ BUL -> KAPMA -> ROTA ÇİZ akışı.
#       Öğrenme oyunun kendisi: yemeğin ilini bulmak hamlenin ta kendisi.
# =====================================================================
extends Node

const BASLANGIC_PLAKA := 52     # herkes Ordu'dan (52) yola çıkar
const TUR_SAYISI := 5           # TAM OYUN: her oyuncu kaç sipariş alır
const DERS_TUR_SAYISI := 3      # DERS MODU: 40 dakikalık ders saatine sığsın diye
const URUN_SAYISI := 4          # her ilde toplanacak ürün sayısı (her il EŞİT)
const ALAN_URUN := 2            # her miras alanında toplanacak ürün (2 alan x 2 = 4)
const ALAN_SORU_HAKKI := 3      # her miras alanında en çok kaç soru sorulur (2 alan x 3 = 6)
const IBARE_EN_HIZLI := 0.05    # sipariş alınırken kırmızı ışığın bir ilden ötekine en hızlı geçişi (sn)
const IBARE_EN_YAVAS := 0.16    # kırmızı ışığın en yavaş geçişi (sn)
const IBARE_SURESI := 1.3       # kırmızı ışık gösterisi kaç saniye sürer
const KART_SAYISI := 3          # açılan sipariş kartı sayısı

# --- İLİ BUL (sipariş edilen yemek hangi ilin?) ----------------------------
const BUL_HAKKI := 2            # sırası gelen oyuncunun tıklama hakkı
const HIZLI_SERVIS_SN := 10.0   # "Hızlı Servis" olayında bu sürede bulana bonus

# --- LEZZET PUANI -------------------------------------------------------
const PUAN_YEMEK := 10          # pişirilen her yemek
const PUAN_URUN := 1            # dolaptaki her ürün
const PUAN_BUL_ILK := 5         # yemeğin ilini ilk tıklamada bulana
const PUAN_BUL_IKINCI := 3      # ikinci tıklamada bulana
const PUAN_KAPMA := 3           # başkasının siparişini kapıp ili bulana
const PUAN_ROTA := 3            # en kısa rotayla hedefe gidene ("Kervan Ustası")
const PUAN_BOLGE_SEFI := 5      # aynı coğrafi bölgeden 2 yemek pişirene (her bölge bir kez)
const PUAN_SERI := 1            # şehirde art arda 3. doğrudan itibaren her doğru
const PUAN_GUNUN_LEZZETI := 5   # günün lezzetini pişirene

# --- OLAY KARTLARI (her turun başında biri açılır) ----------------------
# "kod" oyun.gd'de etkiyi bulan anahtardır, DEĞİŞTİRMEYİN. Başlık ve metni değiştirebilirsiniz.
const OLAYLAR := [
	{"kod": "ruzgar", "baslik": "🐪 Kervan Yolu", "metin": "Yollar açık! Bu tur en kısa rotayla giden ÇİFT Kervan Ustası puanı alır."},
	{"kod": "hizli", "baslik": "⏱ Hızlı Servis", "metin": "Lokanta kalabalık! Bu tur yemeğin ilini 10 saniyede bulan +2 PUAN kazanır."},
	{"kod": "festival", "baslik": "🎉 Lezzet Festivali", "metin": "{bolge} Bölgesi'nde festival var! Bu tur o bölgedeki şehirlerde her doğru cevap +2 PUAN; sipariş kartlarından biri de o bölgeden gelir."},
	{"kod": "bilgi", "baslik": "📚 Bilgi Şöleni", "metin": "Bu tur yemeğin ilini İLK tıklamada bulan +2 PUAN daha kazanır."},
	{"kod": "pusula", "baslik": "🧭 Usta Rehber", "metin": "Deneyimli bir rehber yanınızda! Bu tur herkes siparişin BÖLGESİNİ ipucu olarak görür."},
	{"kod": "bereket", "baslik": "🌾 Bereket Zamanı", "metin": "Hasat bol! Bu tur her miras alanında +1 SORU HAKKI var."},
]
