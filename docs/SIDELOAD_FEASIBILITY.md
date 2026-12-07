# Sideloadly (ücretsiz Apple ID) — widget ve Watch fizibilite

Cihaz hedefi: **iPhone 15 Pro**, **Apple Watch Series 6**. Kurulum: Actions’tan unsigned IPA → **Sideloadly (Windows)** → ücretsiz Apple ID.

## Özet tablo

| Konu | Sonuç | Kanıt / kaynak |
| --- | --- | --- |
| **WidgetKit `.appex` + ücretsiz ID ile Sideloadly** | **Muhtemelen evet**, 2 App ID (uygulama + extension), 7 günlük profil, gelişmiş seçenekler önemli | [Sideloadly FAQ](https://sideloadly.io/faq.html) (3 kurulu uygulama, 10 App ID / 7 gün); [Apple Personal Team](https://developer.apple.com/help/account/basics/about-your-developer-account/); [Apollo-Reborn widget PR #406](https://github.com/Apollo-Reborn/Apollo-Reborn/pull/406) (ücretsiz hesapta app + tek widget = 2 ID); [Sideloadly özellikleri](https://sideloadly.io/index.html) (“Remove Extensions” — **kapatılmamalı**) |
| **Extension = ayrı App ID** | **Evet**, widget genelde +1 App ID | [cert.fish — App IDs](https://cert.fish/guide/methods/free-apple-account); [Borel — extensions](https://borel.one/blog/maximum-app-id-limit-reached) |
| **iOS 26+ Sideloadly widget** | **Riskli / raporlu sorun** (zsign); iPhone 15 Pro tipik iOS 18–26 | [Apollo-Reborn #406 yorumu](https://github.com/Apollo-Reborn/Apollo-Reborn/pull/406) (zhlynn/zsign #396) |
| **App Groups (ücretsiz Personal Team)** | **Apple’da mümkün**; Sideloadly ücretsiz yeniden imzada App Group **sık sık düşer** — kurulum çalışır, widget **App Group + AppIntent yedek** | [Borel — yetenekler](https://borel.one/guides/free-apple-id-vs-developer-program); [Expo — App Groups free team](https://expo.dev/blog/apple-developer-program-explained-free-vs-paid) |
| **Widget veri paylaşımı** | **App Group mirror** (`tracked_flights.json`, takip sonrası `loadAll` yazar) + **AppIntent** yedek; Personal Team’de mirror yoksa widget düzenleyicisinden rota ayarla | Bu proje |
| **Live Activities (yerel başlat/güncelle)** | **Muhtemelen evet** (ücretsiz hesap) — `pushType: nil`; uygulama açıkken `Activity.update` | [Loop #2532](https://github.com/LoopKit/Loop/issues/2532) (`pushType: .token` Personal Team’de başarısız; `nil` ile çalışır); [Apple ActivityKit push doc](https://developer.apple.com/documentation/activitykit/starting-and-updating-live-activities-with-activitykit-push-notifications) |
| **Live Activities push ile güncelleme** | **Hayır (ücretsiz hesap)** — APNs / Push Notifications ücretli üyelik | [Apple capabilities](https://developer.apple.com/help/account/reference/supported-capabilities-ios/) (Push notifications yalnızca ADP); [Expo free vs paid](https://expo.dev/blog/apple-developer-program-explained-free-vs-paid) |
| **Series 6 max watchOS** | **watchOS 26.x** (27 desteklenmez) | [EveryMac Series 6](https://everymac.com/systems/apple/apple-watch/specs/apple-watch-series-6-aluminum-gps-40mm-a2291.html); [Osnivo](https://osnivo.com/devices/apple-watch-series-6) |
| **watchOS uygulamasını Sideloadly (Windows, ücretsiz ID)** | **Belirsiz / çoğu rapor: hayır veya strip** — **henüz build edilmedi** | [HermesEnabler #43](https://github.com/pookjw/HermesEnabler/issues/43) (0.72: “Watch apps will be stripped”); [onejailbreak — 0.70.1 WatchKit kept](https://onejailbreak.com/blog/sideloadly-0-70-1-rewrites-ipa-signing-from-scratch/) (eski sürüm davranışı); [HermesEnabler README](https://github.com/pookjw/HermesEnabler/blob/main/README.md) (Xcode yolu önerilir) |

## Gokberk — Sideloadly (Windows) kontrol listesi

1. **Gelişmiş seçenekler**: “Remove Extensions” / eklenti kaldırma **KAPALI**; gerekirse widget `.appex` listede kalsın ([sideloadly.io](https://sideloadly.io/index.html)).
2. **Aynı bundle ID + aynı Apple ID** ile güncelleyin (veri için; FAQ “overwrite”).
3. **Ücretsiz ID**: uygulama **7 gün** geçerli → yeniden imzala; cihazda en fazla **3 sideload uygulama** ([FAQ](https://sideloadly.io/faq.html)).
4. **App ID bütçesi**: bu IPA **2 slot** (ana uygulama + `*.widget`) — 10/7 gün içinde kalır ([Apple](https://developer.apple.com/help/account/basics/about-your-developer-account/)).
5. **Geliştirici Modu** açık (iOS 16+) ([FAQ](https://sideloadly.io/faq.html)).
6. Widget’ı ekledikten sonra: uzun bas → **Widget’ı Düzenle** → ESB/STR, uçuş no, tarih (uygulama App Group kullanmıyor).

## Live Activity (bu sürüm)

- Uygulama **ActivityKit** ile canlı aktiviteyi **cihaz üzerinden** başlatır ve günceller (`pushType: nil`). Arka planda sunucudan push **kullanılmaz**.
- **Ücretsiz Apple ID (Personal Team):** Topluluk raporları, `pushType: .token` isteyen çağrıların `aps-environment` olmadığı için düştüğünü; **`pushType: nil`** ile yerel başlatmanın çalıştığını gösteriyor ([Loop #2532](https://github.com/LoopKit/Loop/issues/2532)). Bu repoda token istenmez.
- **Sideloadly ile doğrulanmadı:** Canlı aktivite UI’si widget eklentisinde (`FlightLiveActivityWidget`); Sideloadly’nin `.appex` + extension imzasını kabul etmesi widget ile aynı risk sınıfında. Kilit ekranı / Dynamic Island davranışı cihazda test edilmelidir.
- **APNs ile uzaktan güncelleme** ücretli [Apple Developer Program](https://developer.apple.com/programs/whats-included/) ve Push Notifications yeteneği gerektirir ([ActivityKit push](https://developer.apple.com/documentation/activitykit/starting-and-updating-live-activities-with-activitykit-push-notifications)).

## Watch (Faz 2 — sadece fizibilite)

Series 6’da hedef OS **watchOS 26**; companion watch app için Windows/Sideloadly yolu **güvenilir değil** (strip raporları). Ücretsiz ID ile watch kurulumu için topluluk çoğunlukla **Mac + Xcode** veya sürüme bağlı araçlar öneriyor — bu fazda **watch hedefi eklenmedi**.