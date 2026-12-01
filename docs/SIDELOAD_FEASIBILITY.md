# Sideloadly (ücretsiz Apple ID) — widget ve Watch fizibilite

Cihaz hedefi: **iPhone 15 Pro**, **Apple Watch Series 6**. Kurulum: Actions’tan unsigned IPA → **Sideloadly (Windows)** → ücretsiz Apple ID.

## Özet tablo

| Konu | Sonuç | Kanıt / kaynak |
| --- | --- | --- |
| **WidgetKit `.appex` + ücretsiz ID ile Sideloadly** | **Muhtemelen evet**, 2 App ID (uygulama + extension), 7 günlük profil, gelişmiş seçenekler önemli | [Sideloadly FAQ](https://sideloadly.io/faq.html) (3 kurulu uygulama, 10 App ID / 7 gün); [Apple Personal Team](https://developer.apple.com/help/account/basics/about-your-developer-account/); [Apollo-Reborn widget PR #406](https://github.com/Apollo-Reborn/Apollo-Reborn/pull/406) (ücretsiz hesapta app + tek widget = 2 ID); [Sideloadly özellikleri](https://sideloadly.io/index.html) (“Remove Extensions” — **kapatılmamalı**) |
| **Extension = ayrı App ID** | **Evet**, widget genelde +1 App ID | [cert.fish — App IDs](https://cert.fish/guide/methods/free-apple-account); [Borel — extensions](https://borel.one/blog/maximum-app-id-limit-reached) |
| **iOS 26+ Sideloadly widget** | **Riskli / raporlu sorun** (zsign); iPhone 15 Pro tipik iOS 18–26 | [Apollo-Reborn #406 yorumu](https://github.com/Apollo-Reborn/Apollo-Reborn/pull/406) (zhlynn/zsign #396) |
| **App Groups (ücretsiz Personal Team)** | **Apple’da mümkün**; Sideloadly’de profil/entitlement bazen güvenilmez — **bu repoda kullanılmıyor** | [Borel — yetenekler](https://borel.one/guides/free-apple-id-vs-developer-program); [Expo — App Groups free team](https://expo.dev/blog/apple-developer-program-explained-free-vs-paid) |
| **Widget veri paylaşımı** | **App Group yok**: widget **Asemanjoo**’yu kendi çeker; yapılandırma **AppIntent** (widget düzenle) | Bu proje |
| **Series 6 max watchOS** | **watchOS 26.x** (27 desteklenmez) | [EveryMac Series 6](https://everymac.com/systems/apple/apple-watch/specs/apple-watch-series-6-aluminum-gps-40mm-a2291.html); [Osnivo](https://osnivo.com/devices/apple-watch-series-6) |
| **watchOS uygulamasını Sideloadly (Windows, ücretsiz ID)** | **Belirsiz / çoğu rapor: hayır veya strip** — **henüz build edilmedi** | [HermesEnabler #43](https://github.com/pookjw/HermesEnabler/issues/43) (0.72: “Watch apps will be stripped”); [onejailbreak — 0.70.1 WatchKit kept](https://onejailbreak.com/blog/sideloadly-0-70-1-rewrites-ipa-signing-from-scratch/) (eski sürüm davranışı); [HermesEnabler README](https://github.com/pookjw/HermesEnabler/blob/main/README.md) (Xcode yolu önerilir) |

## Gokberk — Sideloadly (Windows) kontrol listesi

1. **Gelişmiş seçenekler**: “Remove Extensions” / eklenti kaldırma **KAPALI**; gerekirse widget `.appex` listede kalsın ([sideloadly.io](https://sideloadly.io/index.html)).
2. **Aynı bundle ID + aynı Apple ID** ile güncelleyin (veri için; FAQ “overwrite”).
3. **Ücretsiz ID**: uygulama **7 gün** geçerli → yeniden imzala; cihazda en fazla **3 sideload uygulama** ([FAQ](https://sideloadly.io/faq.html)).
4. **App ID bütçesi**: bu IPA **2 slot** (ana uygulama + `*.widget`) — 10/7 gün içinde kalır ([Apple](https://developer.apple.com/help/account/basics/about-your-developer-account/)).
5. **Geliştirici Modu** açık (iOS 16+) ([FAQ](https://sideloadly.io/faq.html)).
6. Widget’ı ekledikten sonra: uzun bas → **Widget’ı Düzenle** → ESB/STR, uçuş no, tarih (uygulama App Group kullanmıyor).

## Watch (Faz 2 — sadece fizibilite)

Series 6’da hedef OS **watchOS 26**; companion watch app için Windows/Sideloadly yolu **güvenilir değil** (strip raporları). Ücretsiz ID ile watch kurulumu için topluluk çoğunlukla **Mac + Xcode** veya sürüme bağlı araçlar öneriyor — bu fazda **watch hedefi eklenmedi**.