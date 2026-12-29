# Cim Enerji termal analiz robotu

## Çalıştırma
1. `flutter create . --project-name cim_enerji --platforms=android,ios`
2. `android/app/src/main/AndroidManifest.xml` içine, `<application>` üstüne ekleyin:
   `<uses-permission android:name="android.permission.INTERNET"/>`
3. `flutter pub get` ve `flutter run`
4. Telefonu `ESP32_Ustoz_AP` ağına bağlayın (gerekirse mobil veriyi kapatın).

ESP32: `firmware/cim_robot/cim_robot.ino` dosyasını Arduino IDE ile yükleyin.

## Henüz yapılmayanlar
- Sensör, motor ve termal kamera sürücüleri (TODO satırları)
- Termal fotoğraf, PDF raporu, SD kart, dosyadan harita yükleme
- 2 saniye basılı tutup yön seçme
- SQLite/Hive (şimdilik shared_preferences; yalnızca son yedek tutulur)
- iOS yerel ağ izni
- Robot en fazla 600 kayıt tutar
