// Cim Enerji robot kontrolcusu (ESP32, Arduino cekirdegi)
// DIKKAT: Sensor, motor ve termal kamera fonksiyonlari donaniminiza gore doldurulmalidir.
// Doldurulana kadar sensor "gecersiz" doner ve robot HAREKET ETMEZ.
#include <WiFi.h>
#include <WebServer.h>

const char* AG_ADI = "ESP32_Ustoz_AP";
const char* AG_SIFRESI = "degistir123";  // en az 8 karakter; degistirin

const int MAKS_KAYIT = 600;
const unsigned long BAGLANTI_SURESI_MS = 5000;

struct Kayit { int sira; int no; bool hatali; float sicaklik; };

WebServer sunucu(80);
Kayit kayitlar[MAKS_KAYIT];
int kayitSayisi = 0;
int sira = 1, adet = 0, sayac = 0;
bool calisiyor = false;
bool boslukta = false;
unsigned long sonIstek = 0;
const char* durum = "Hazir";

// ---- Donanima ozel kisim ----
int sayimMesafesiMm() { return -1; }       // TODO: 1. lazer sensor
int guvenlikMesafesiMm() { return -1; }    // TODO: 2. lazer sensor
void motor(bool ileri) { (void)ileri; }    // TODO: motor surucu
float panelSicakligi() { return 0.0f; }    // TODO: termal kamera
const float HOTSPOT_C = 75.0f;             // TODO: sahaya gore belirleyin
// -----------------------------

void durdur(const char* neden) {
  calisiyor = false;
  motor(false);
  durum = neden;
}

bool kenarGuvenli() {
  int mm = guvenlikMesafesiMm();
  return mm >= 0 && mm < 25;
}

void baslat() {
  sonIstek = millis();
  int s = sunucu.arg("sira").toInt();
  int a = sunucu.arg("adet").toInt();
  if (calisiyor || s < 1 || a < 1) { sunucu.send(400, "text/plain", "Gecersiz istek"); return; }
  if (!kenarGuvenli()) { sunucu.send(409, "text/plain", "Guvenlik sensoru izin vermiyor"); return; }
  sira = s; adet = a; sayac = 0; boslukta = false;
  calisiyor = true;
  durum = "Tariyor";
  motor(true);
  sunucu.send(200, "text/plain", "OK");
}

void sonuclar() {
  sonIstek = millis();
  String j = "{\"durum\":\"";
  j += durum;
  j += "\",\"paneller\":[";
  for (int i = 0; i < kayitSayisi; i++) {
    if (i) j += ',';
    j += "{\"sira\":" + String(kayitlar[i].sira) +
         ",\"no\":" + String(kayitlar[i].no) +
         ",\"hatali\":" + (kayitlar[i].hatali ? "true" : "false") +
         ",\"sicaklik\":" + String(kayitlar[i].sicaklik, 1) + "}";
  }
  j += "]}";
  sunucu.send(200, "application/json", j);
}

void panelKaydet() {
  if (kayitSayisi >= MAKS_KAYIT) { durdur("Hafiza dolu"); return; }
  float c = panelSicakligi();
  sayac++;
  kayitlar[kayitSayisi++] = { sira, sayac, c >= HOTSPOT_C, c };
  if (sayac >= adet) durdur("Sira tamamlandi");
}

void setup() {
  motor(false);
  WiFi.softAP(AG_ADI, AG_SIFRESI);
  sunucu.on("/start", baslat);
  sunucu.on("/results", sonuclar);
  sunucu.on("/stop", []() { durdur("Durduruldu"); sunucu.send(200, "text/plain", "OK"); });
  sunucu.on("/reset", []() {
    if (calisiyor) { sunucu.send(409, "text/plain", "Once durdurun"); return; }
    kayitSayisi = 0;
    sunucu.send(200, "text/plain", "OK");
  });
  sunucu.begin();
}

void loop() {
  sunucu.handleClient();
  if (!calisiyor) return;
  if (!kenarGuvenli()) { durdur("Kenar veya sensor hatasi"); return; }
  if (millis() - sonIstek > BAGLANTI_SURESI_MS) { durdur("Baglanti koptu"); return; }
  int mm = sayimMesafesiMm();
  bool bosluk = mm >= 10 && mm <= 20;
  if (bosluk && !boslukta) panelKaydet();
  boslukta = bosluk;
}
