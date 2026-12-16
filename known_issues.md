# Bilinen Sorunlar ve Çözümler (Known Issues)

## Issue #1: Cep Modunda Yürüyüş Kaydının ~340 Metrede Durması (Auto-Pause Kilitlenmesi)

- **Tarih:** 2026-12-14
- **Etkilenen Sürüm:** `1.0.0+1` (`com.example.sprint_tracker`)
- **Durum:** Çözüldü (`1.0.1+2`)

---

### 1. Sorun Özeti

Telefon cepteyken başlatılan uzun yürüyüş/dayanıklılık oturumunda kullanıcı yaklaşık 41 dakika boyunca uzun bir mesafe yürüdüğü hâlde, uygulama kaydı **340.38 m** ve **4 dk 53 sn** hareket süresinde donmuş şekilde gösterdi.

---

### 2. Cihaz Logları ve Veritabanı Bulguları

Cihaz: **Samsung `SM-A546E`**, **Android 17 (API 37)**, paket `com.example.sprint_tracker` (`versionCode=1`, `versionName=1.0.0`, debug build).

#### İzin, Pil ve Süreç Kontrolleri
- **İzinler:** `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_LOCATION`, `WAKE_LOCK`, `POST_NOTIFICATIONS` izinlerinin tamamı verilmiş (`granted=true`).
- **Pil Optimizasyonu:** `dumpsys deviceidle whitelist` çıktısında `user,com.example.sprint_tracker,10502` kayıtlı (uygulama pil optimizasyonundan muaf).
- **Süreç Çıkış Geçmişi (`dumpsys activity exit-info`):** Yürüyüş saatleri (`22:18:15` – `22:59:39`) içinde sistem tarafından process kill yapılmamış. Sonraki `LOW_MEMORY` çıkışı ertesi gün `2026-12-14 00:06:06.468` tarihinde gerçekleşmiş.
- **Ön Plan Servisi (`shared_prefs/com.pravera.flutter_foreground_task.prefs.FOREGROUND_SERVICE_STATUS.xml`):** Kayıt kullanıcı bitirdiğinde `api_stop` ile normal sonlanmış.

#### SQLite Veritabanı (`app_flutter/sprint_tracker.sqlite`, `runs.id = 2`)

| Alan | Değer |
|---|---|
| `profiles.auto_pause` | `1` (Açık) |
| `started_at` | `2026-12-13T22:18:15` |
| `ended_at` | `2026-12-13T22:59:39` |
| `elapsed_ms` | `2,483,661 ms` (41 dk 23.66 sn) |
| `moving_ms` | `293,524 ms` (4 dk 53.52 sn) |
| `distance_m` | `340.38 m` |
| `avg_speed_mps` | `1.16 m/s` (`4.17 km/sa`) |
| `max_speed_mps` | `1.57 m/s` (`5.65 km/sa`) |
| `track_points` sayısı | `299` nokta (`seq = 0..298`) |
| `segment` değerleri | Tümü `segment = 0` (hiç yeniden başlamamış) |
| `t_ms` aralığı | `469 ms` .. `298,529 ms` (ortalama `dt = 1000.2 ms`, sıfır GPS kopması) |
| GPS doğruluğu (`acc_m`) | `2.00 – 9.50 m` (ortalama `4.33 m`) |
| Hız doğruluğu (`speed_acc_mps`) | `0.14 – 0.54 m/s` (ortalama `0.30 m/s`) |

#### Hız Dağılımı ve Tetiklenme Anı (`track_points`)

İlk 299 ölçümün hız dağılımı:
- `[0.0, 0.5) m/s`: `1` nokta
- `[0.5, 0.8) m/s`: `10` nokta
- `[0.8, 1.0) m/s`: `45` nokta
- `[1.0, 1.2) m/s`: `136` nokta
- `[1.2, 1.4) m/s`: `89` nokta
- `[1.4, 1.5) m/s`: `12` nokta
- `[1.5, 2.0) m/s`: `6` nokta (`>= 1.5 m/s` ardışık en uzun seri: 3 nokta / `1,977 ms`)

Son 6 kayıtlı nokta:
```text
seq=293 t=293524ms (293.52s) spd=0.740m/s (2.66km/h) acc=4.00m seg=0
seq=294 t=294546ms (294.55s) spd=0.720m/s (2.59km/h) acc=4.00m seg=0
seq=295 t=295526ms (295.53s) spd=0.480m/s (1.73km/h) acc=4.50m seg=0
seq=296 t=296544ms (296.54s) spd=0.680m/s (2.45km/h) acc=4.00m seg=0
seq=297 t=297534ms (297.53s) spd=0.690m/s (2.48km/h) acc=4.00m seg=0
seq=298 t=298529ms (298.53s) spd=0.770m/s (2.77km/h) acc=4.00m seg=0
```

`seq=293` (`293,524 ms`) ile `seq=298` (`298,529 ms`) arasındaki tüm noktalar `< 0.8 m/s` olduğu ve `298,529 - 293,524 = 5,005 ms >= 5,000 ms` koşulu sağlandığı anda `_autoPauseFrom(293524)` tetiklendi. `_autoPauseFrom` son 5 saniyeyi geri düştüğü için `moving_ms = 293,524 ms` olarak kaldı. Sonrasındaki ~36 dakikada normal yürüyüş hızı (`~1.1–1.4 m/s`) `1.5 m/s` (`5.4 km/sa`) yeniden başlatma eşiğinin altında kaldığı için motor hiç devam etmedi ve `track_points` tablosuna yeni nokta yazılmadı.

---

### 3. Kök Nedenler (`lib/features/tracking/tracking_engine.dart`)

1. **`autoPauseBelowMps = 0.8` (`2.88 km/sa`):** Yavaş yürüyüş veya kısa tempo düşüşlerinde yanlışlıkla otomatik duraklatma başlatabiliyordu.
2. **`autoResumeAboveMps = 1.5` (`5.40 km/sa`):** Koşuya göre seçilmiş bu eşik normal yürüyüş hızının (`1.1–1.4 m/s`) üzerindeydi; yürüyüş sırasında otomatik duraklama tetiklenince bir daha devam etmiyordu.
3. **`autoResumeAfterMs = 2000` + tek düşüşte sıfırlama:** 1 Hz GPS zamanlaması hafif kaydığında (`dt ≈ 980–995 ms`) 3 ardışık nokta `1,977 ms` gibi 2 saniyenin altında kalabiliyor, tek bir `< 1.5 m/s` ölçümü ise `_resumeBuf.clear()` ile sayacı sıfırlıyordu.
4. **Konum yer değiştirmesi kontrolü yok:** `_watchForResume` yalnızca anlık Doppler hızına bakıyordu; kullanıcı duraklatıldığı koordinattan metrelerce uzaklaşsa bile devam ettirmiyordu.

---

### 4. Uygulanan Çözümler (`1.0.1+2`)

1. **Yürüyüş dostu hız eşikleri (`TrackingEngine`):**
   - `autoPauseBelowMps`: `0.8` → `0.5 m/s` (`1.8 km/sa`, gerçek durma/bekleme eşiği)
   - `autoResumeAboveMps`: `1.5` → `0.9 m/s` (`3.24 km/sa`, rahat yürüyüş ve üzeri)
   - `autoResumeAfterMs`: `2000 ms` → `1800 ms` (1 Hz GPS zamanlama jitter'ına karşı tolerans)
2. **Yer değiştirme tabanlı emniyet ağı (`autoResumeDistanceM = 15.0 m`):**
   - Otomatik duraklatma anında son kabul edilen konum `_autoPauseAnchor` olarak saklanır.
   - Duraklama noktasından Haversine mesafesi `>= 15.0 m` olduğunda ve anlık hız `>= autoPauseBelowMps` (`0.5 m/s`) ise (durağan GPS sıçramalarını elemek için), hız `0.9 m/s` altında kalsa dahi otomatik devam eder.
3. **Arayüz metni güncellemesi (`app_en.arb`, `app_tr.arb`):**
   - `resumesWhenRunning` metni koşu yerine genel hareketi ifade edecek şekilde güncellendi (`Hareket etmeye başlayınca devam eder` / `Resumes when you start moving`).
4. **Regresyon testleri (`test/phase_d_test.dart`):**
   - `runs.id = 2` yavaşlama dizisinin (`[0.74, 0.72, 0.48, 0.68, 0.69, 0.77]`) yanlışlıkla duraklatmadığı,
   - 1 Hz jitter (`950 ms` aralık) ile `1.1 m/s` yürüyüşte 3 noktada devam ettiği,
   - Durağan GPS sıçramasının devam ettirmediği, ancak `0.7 m/s` yavaş yürüyüşle `>= 15 m` uzaklaşıldığında devam ettiği doğrulandı.

---

## Issue #2: Release Sürümünde `INTERNET` İzni Yok (Harita Yüklenmeyebilir)

- **Tarih:** 2026-12-16
- **Etkilenen Sürüm:** `1.0.1+2`
- **Durum:** Açık — yayından önce düzeltilecek

`android.permission.INTERNET` yalnızca `android/app/src/debug/AndroidManifest.xml` ve
`android/app/src/profile/AndroidManifest.xml` içinde var; `android/app/src/main/AndroidManifest.xml`
içinde yok. Debug ve profile derlemelerinde harita çalışır, ama release derlemesinde
`flutter_map` OpenStreetMap karolarını (`tile.openstreetmap.org`) indiremez ve rota haritası boş
kalabilir. Ölçüm (GPS, sprint, koşu) internetsiz çalıştığı için başka bir şey etkilenmez.

**Yapılacak:** `main/AndroidManifest.xml`'e `<uses-permission android:name="android.permission.INTERNET"/>`
eklemek ve release APK/AAB ile haritayı cihazda denemek.

Gizlilik metni (project-configs `SprintTracker/privacy.html`, Bölüm 6) `INTERNET` iznini harita
için zaten listeliyor.

---

## Issue #3: Paket Adı Hâlâ `com.example.sprint_tracker`

- **Tarih:** 2026-12-16
- **Etkilenen Sürüm:** `1.0.1+2`
- **Durum:** Açık — yayından önce düzeltilecek

`android/app/build.gradle.kts` içinde `namespace` ve `applicationId` `com.example.sprint_tracker`.
Google Play `com.example` ile başlayan paket adlarını kabul etmez. Aynı ad
`lib/features/map/route_map.dart` içindeki `_userAgentPackage` olarak OpenStreetMap karo
isteklerinde de gönderiliyor; OpenStreetMap'in karo kullanım kuralları uygulamayı tanıtan
gerçek bir User-Agent istiyor.

**Yapılacak:** kalıcı bir paket adı seçmek, `namespace`, `applicationId`, Kotlin paket klasörü
(`MainActivity`) ve `_userAgentPackage`'ı birlikte değiştirmek. Paket adı değişince cihazdaki eski
kurulum ayrı bir uygulama sayılır; eski koşular yeni pakete taşınmaz. Play'e ilk yüklemeden sonra
paket adı bir daha değiştirilemez.
