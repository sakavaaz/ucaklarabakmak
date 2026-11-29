# Uçaklara Bak

Windows’ta Mac olmadan derilen, GitHub Actions üzerinde imzasız (unsigned) IPA üreten küçük bir SwiftUI deneme uygulaması. **Ankara Esenboğa (ESB)** ile **Stuttgart (STR)** arasındaki uçuşları, seçilen güne göre listeler (varsayılan: **cihaz tarihine göre yarın**).

## Veri kaynağı

| Kaynak | Anahtar | Kapsam |
| --- | --- | --- |
| [Asemanjoo](https://asemanjoo.ir/en/data/api) | Gerekmez | ESB/STR havalimanı panoları (`kind=dep` / `arr`, ~48 saat ileri program); ücretsiz, kart yok |
| [AeroDataBox](https://rapidapi.com/aedbx-aedbx/api/aerodatabox) (RapidAPI) | Ücretsiz Basic — uygulama içinde | Uzun vadeli tarife; isteğe bağlı |

**Varsayılan:** Asemanjoo (anahtarsız). ESB→STR uçuşları için ESB kalkış ve STR varış panoları birlikte okunur.

**İsteğe bağlı:** Ayarlar → RapidAPI anahtarı (Keychain’de saklanır; repoya gitmez).

## Sideloadly ile Windows / Surface (5 adım)

1. GitHub’da **Actions** sekmesinden son yeşil iş akışına girin; **UcaklaraBak-unsigned-ipa** yapıtını indirin, ZIP’i açın, içindeki `UcaklaraBak.ipa` dosyasını bir klasöre koyun.
2. [Sideloadly](https://sideloadly.io/) kurun. Apple’ın sitesinden **iTunes** ve **iCloud for Windows**’un klasik (Microsoft Store olmayan) sürümlerini yükleyin.
3. iPhone’u USB ile bağlayın; cihazda **Bu bilgisayara güven** deyin.
4. IPA dosyasını Sideloadly’e sürükleyin; ücretsiz Apple ID ile imzalayıp yükleyin.
5. **Geliştirici Modu**’nu açın ve profiline güvenin. Ücretsiz imza ~**7 gün** geçerlidir; süre dolunca yeniden imzalayın.

## Geliştirme ve CI

- [XcodeGen](https://github.com/yonaskolb/XcodeGen) → `project.yml`
- CI: `.github/workflows/ios.yml` — imzasız IPA artefact’ı

```bash
brew install xcodegen
xcodegen generate
open UcaklaraBak.xcodeproj
```

## Lisans

Deneme amaçlı açık kaynak. Asemanjoo verisi ODbL koşullarına tabidir; AeroDataBox / RapidAPI plan şartlarına uyun.