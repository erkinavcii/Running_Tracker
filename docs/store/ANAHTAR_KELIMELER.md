# Sprint Tracker: mağaza anahtar kelimeleri (App Store ve Google Play, TR ve EN)

20 Aralık 2026. Parantez içindeki sayı karakter sayısı; hepsi betikle sayıldı ve sınırın altında.

## Nasıl okunmalı

- **App Store:** Ad (30), alt başlık (30) ve anahtar kelime alanı (100) aramada sayılır. Anahtar kelimeler virgülle, boşluksuz yazılır; ad ve alt başlıktaki kelimeler tekrar edilmez (çoğul hâli de tekrar sayılır). Tanıtım metni (promotional text) aramayı etkilemez. Metin ülkeye göre değil dile göre değişir.
- **Google Play:** Ayrı anahtar kelime alanı yok. Başlık (30), kısa açıklama (80) ve tam açıklama (4000) kullanılır. "Play açıklama kelimeleri" listesi tam açıklamaya doğal cümleler içinde, her biri bir iki kez geçecek şekilde serpiştirilmeli; liste hâlinde yapıştırmak Google'ın anahtar kelime doldurma kuralına takılır. Başlıkta ve kısa açıklamada "ücretsiz", "en iyi", "#1", emoji ve fiyat olmamalı.
- **Ülkeye özel liste:** Play'de Özel mağaza listesi ile bir ülkeye ayrı başlık ve kısa açıklama verebilirsin; TR listesi Türkiye'ye, EN listesi diğer ülkelere gider.
- **Hiçbir alanda** rakip uygulama, site, kurum ya da marka adı yok.
- **Tahmin uyarısı:** Arama hacmini ölçen bir ASO aracına erişimim yok. Kelimeleri uygulamanın gerçekten yaptığı işe ve insanların bu işi günlük dilde nasıl aradığına göre seçtim. Mağazaya girdikten birkaç hafta sonra Play Console'daki "Mağaza girişi arama terimleri" ve App Store Connect'teki arama kaynaklarına bakıp zayıf kelimeleri değiştirmeni öneririm.

Repo: `Running_Tracker` · Platform: Android

Mevcut durum: Mağaza metni yok; README ve stüdyo sitesindeki tanıtım kullanıldı.

### Türkçe

| Alan | Öneri |
|---|---|
| App Store adı | `Sprint Tracker: 100 m Koşu` (26) |
| App Store alt başlık | `Koşu Takibi, Tempo ve Rota` (26) |
| App Store anahtar kelimeler | `atletizm,hız,kronometre,süre,gps,mesafe,kalori,antrenman,koşucu,split,pace,running,rekor,parkur` (95) |
| Play başlık | `Sprint Tracker: 100 m Koşu` (26) |
| Play kısa açıklama | `100 m sprintini ve uzun koşularını telefon cebindeyken ölç: hız, tempo, rota.` (77) |
| Play açıklama kelimeleri | koşu takibi, 100 metre, sprint süresi, koşu uygulaması, tempo, GPS hız, mesafe ölçer, kalori, kişisel rekor |

### İngilizce

| Alan | Öneri |
|---|---|
| App Store adı | `Sprint Tracker: 100m Timer` (26) |
| App Store alt başlık | `Run Tracker, Pace & GPS Speed` (29) |
| App Store anahtar kelimeler | `running,runner,stopwatch,dash,athletics,track,distance,splits,calories,route,jogging,training` (93) |
| Play başlık | `Sprint Tracker: 100m Timer` (26) |
| Play kısa açıklama | `Time 100 m sprints and track longer runs with the phone in your pocket.` (71) |
| Play açıklama kelimeleri | 100m sprint timer, run tracker, running app, pace, GPS speed, splits, distance tracker, personal records |

**Notlar**

- Repo adı Running Tracker, stüdyo sitesinde Sprint Tracker. Mağazada hangisini kullanacaksan ilk kelimeyi ona göre değiştir.

## Kaynaklar

- Apple, App Store search: https://developer.apple.com/app-store/search/
- Google Play, Best practice for your store listing: https://support.google.com/googleplay/android-developer/answer/13393723
