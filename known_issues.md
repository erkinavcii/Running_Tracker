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
- **Etkilenen Sürüm:** `1.0.1+2`, `1.0.2+3`
- **Durum:** Düzeltildi (2026-12-27). Release derlemesiyle cihazda deneme henüz yapılmadı.

`android.permission.INTERNET` yalnızca `android/app/src/debug/AndroidManifest.xml` ve
`android/app/src/profile/AndroidManifest.xml` içinde vardı; release derlemesinde `flutter_map`
OpenStreetMap karolarını (`tile.openstreetmap.org`) indiremez ve rota haritası boş kalırdı. İzin
`android/app/src/main/AndroidManifest.xml`'e eklendi, `test/app_identity_test.dart` yerinde olduğunu
kontrol ediyor.

**Kalan:** `flutter run --release` ile kurup bir koşunun haritasına bakmak.

Gizlilik metni (project-configs `SprintTracker/privacy.html`, Bölüm 6) `INTERNET` iznini harita
için zaten listeliyor.

---

## Issue #3: Paket Adı `com.example.sprint_tracker` İdi

- **Tarih:** 2026-12-16
- **Etkilenen Sürüm:** `1.0.1+2`, `1.0.2+3`
- **Durum:** Düzeltildi (2026-12-27): `com.arkintech.sprinttracker`. Cihazda deneme henüz yapılmadı.

Google Play `com.example` ile başlayan paket adlarını kabul etmiyor. Kimlik Android'de
(`namespace`, `applicationId`, Kotlin paketi), iOS'ta (`PRODUCT_BUNDLE_IDENTIFIER`), masaüstü
projelerinde ve OpenStreetMap'e giden kullanıcı aracısında (`_userAgentPackage`,
`lib/features/map/route_map.dart`) birlikte değişti. **Play'e ya da App Store'a ilk yüklemeden sonra
bir daha değiştirilemez.** O zamana kadar başka bir ad seçilirse `test/app_identity_test.dart`
unutulan yeri gösterir.

**Telefonda:** yeni sürüm eskisinin yanına ayrı bir uygulama olarak kurulur ve boş başlar. Bütün
koşular yalnızca telefondaki `app_flutter/sprint_tracker.sqlite` içinde; eski uygulama silinirse
onlar da gider. GPX dışa aktarma koşu başına bir kopya verir, geri yükleme yok.

Eski koşuları taşımak için (iki uygulama da `flutter run` ile, yani debug olarak kurulmuşsa çalışır;
**cihazda denenmedi**, önce eski uygulamayı silme):

```
adb shell am force-stop com.example.sprint_tracker
adb shell am force-stop com.arkintech.sprinttracker
adb shell "run-as com.arkintech.sprinttracker sh -c 'mkdir -p app_flutter; rm -f app_flutter/sprint_tracker.sqlite*'"
adb shell "run-as com.example.sprint_tracker cat app_flutter/sprint_tracker.sqlite | run-as com.arkintech.sprinttracker sh -c 'cat > app_flutter/sprint_tracker.sqlite'"
adb shell "run-as com.example.sprint_tracker cat app_flutter/sprint_tracker.sqlite-wal | run-as com.arkintech.sprinttracker sh -c 'cat > app_flutter/sprint_tracker.sqlite-wal'"
```

Üçüncü satır yeni uygulamanın kendi veritabanını siler; yeni uygulamada koşu kaydettiysen önce
taşı. Son satır "No such file" derse sorun değil, bekleyen kayıt yok demektir.

---

## Issue #4: Açık Havada Mesafenin Kısa, Markette Hızın Hatalı Ölçülmesi

- **Tarih:** 2026-12-17
- **Etkilenen Sürüm:** `1.0.1+2`
- **Durum:** Kayıtlı veriyle düzeltildi ve doğrulandı (`1.0.2+3`). Yeni sürümle dışarıda deneme henüz yapılmadı.

---

### 1. Ne Oldu?

15 Aralık 2026'da telefon cepteyken, arada marketlere girilen 53 dakikalık bir yürüyüş kaydedildi (`runs.id = 3`). Uygulamanın yazdığı mesafe haritadaki çizgiden ve Google Fit'ten kısaydı.

| Bölüm | Uygulama (eski) | GPS izi | Google Fit (adım) |
|---|---|---|---|
| İlk 7 dk, açık hava | 495 m | 656 m | ~620 m |
| 20–23. dk, açık hava | 243 m | 286 m | ~300 m |
| 41–49. dk, açık hava | 556 m | ~605 m | ~610 m |
| Tüm kayıt | 2,39 km | – | ~2,66 km |

Fit'in değerleri dakikalık ve yuvarlanmış kayıtlardan toplandı, kısa bölümlerde birkaç on metre oynayabilir.

Aynı kayıttaki diğer hatalar:
- En yüksek hız `34,6 km/sa` görünüyordu. Değer market içindeki bir sıçramadan geliyordu (`acc ≈ 20 m`, `speedAcc ≈ 2,7 m/s`).
- Aynı yerde 68 saniyede 140 m hayali mesafe eklendi. Fit o dakikalarda hiç adım saymamıştı.
- Tırmanış `185 m` görünüyordu.
- Birkaç saniyelik gerçek koşu `21,2 km/sa` ölçüldü, konum izi ise 23 km/sa civarını gösteriyor.

---

### 2. Kök Nedenler

1. **Mesafe yalnızca Doppler hızından hesaplanıyordu (`track_math.dart`):** Çipin hızı az gürültülü, ama telefon cepteyken düşük okuyor. Bu kayıtta açık havada toplam ~%16, ilk 7 dakikada ~%25 eksikti. İlk 7 dakikanın başı ile sonu arası kuş uçuşu 649 m iken uygulama 495 m yazdı, yani fark konum gürültüsüyle açıklanamaz. Hızın neden düşük okunduğu bilinmiyor.
2. **Zayıf GPS'teki hız olduğu gibi kullanılıyordu:** Kapalı alanda gelen 30+ km/sa'lik sıçramalar hem mesafeye hem en yüksek hıza giriyordu.
3. **Yükseklik doğruluğa bakılmadan toplanıyordu:** Kapalı alanda yükseklik onlarca metre oynuyor.

---

### 3. Uygulanan Çözümler (`1.0.2+3`)

1. **Mesafe, tempo ve kalori konumdan (`MotionEstimator`):** GPS iyiyken (`acc ≤ 10 m`, `speedAcc ≤ 1 m/s`) hız, son 4 saniyedeki yer değiştirmeden hesaplanır.
2. **Doppler artık kontrol için kullanılır:** Konum, Doppler hızına göre çok hızlı kayarsa (sıçrama) ya da Doppler durduğunu söylerse (`< 0,3 m/s`) konum yerine Doppler alınır.
3. **Zayıf GPS'te hız sınırı:** Doppler kullanılır, ama son güvenilir hızın en fazla 1,2 katı kabul edilir.
4. **En yüksek hız ve tırmanış:** Yalnızca `acc ≤ 5 m` noktalardan hesaplanır. Hiç yoksa en yüksek hız için `acc ≤ 10 m` noktalara bakılır.
5. **Eski kayıtlar:** `runs.calcVersion` alanı eklendi (veritabanı sürümü 3). Eski dayanıklılık kayıtları uygulama açılınca ham GPS noktalarından bir kez yeniden hesaplanır. Ham noktalar değişmez.

Aynı kaydın yeni hesapla sonucu:

| | Eski | Yeni | Karşılaştırma |
|---|---|---|---|
| Mesafe | 2,39 km | 2,61 km | Fit ~2,66 km |
| Hayali 140 m'lik bölüm | 140 m | ~40 m | Fit 0 m |
| En yüksek hız | 34,6 km/sa | 23,3 km/sa | Konum izi ~23 km/sa |
| Tırmanış | 185 m | 79 m | Bağımsız ölçüm yok |

Testler: `test/motion_estimator_test.dart`, `test/tracking_engine_test.dart`, `test/run_repository_test.dart`.

---

### 4. Açık Kalanlar

- Kapalı alandaki mesafe hâlâ tahmin. Otomatik duraklatma sırasında GPS'siz atılan adımlar sayılmıyor. Olası çözüm, zayıf GPS'te telefonun adım sayarını kullanmak.
- Ayarlar tek bir yürüyüşe ve tek bir telefona (SM-A546E) dayanıyor, düzgün bir koşu kaydıyla da denenmeli.
- Sprint modu ayrı bir hesap kullanıyor ve değiştirilmedi. Orada da hızın düşük okunup okunmadığı ölçülmedi.
