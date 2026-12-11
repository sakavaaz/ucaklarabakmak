# Uçaklara Bak

Windows’ta Mac olmadan derilen, GitHub Actions üzerinde imzasız (IPA) üreten SwiftUI uygulaması. **Kalkış / varış havalimanı** seçin (çevrimdışı liste), **tek yön** veya **gidiş-dönüş** arayın; varsayılan rota **ESB → STR**, gidiş tarihi **yarın**, dönüş **+7 gün**. Son arama cihazda saklanır.

## Tasarım (HIG)

Uygulama arayüzü **[Apple Human Interface Guidelines](https://developer.apple.com/design/human-interface-guidelines)** ile uyumludur (sistem renkleri, SF Symbols, `NavigationStack` / `List` / `ContentUnavailableView`, Dynamic Type).

Repoda, yapay zekâ destekli geliştirme için ücretsiz bir rehber paketi vardır:

| Paket | Bağlantı | Lisans |
| --- | --- | --- |
| **swifty** — HIG odaklı SwiftUI tasarım / inceleme skill dosyaları | https://github.com/DuncanScu/swifty | [MIT](design/swifty/LICENSE) (kopya: `design/swifty/`) |

*Değerlendirilen ama eklenmeyenler:* `HIGDesign` (tam SPM bileşen kütüphanesi — kapsam dışı), `hig-mcp` (MCP sunucusu — repoya gömülmez). Bunlar yerine yukarıdaki skill + resmi HIG kullanılıyor.

## Özellikler

- Havalimanı arama (IATA, şehir, ad, ülke; Türkçe diakritiksiz arama) — `Resources/airports.json` (~4000 IATA, çevrimdışı)
- **Ana ekran widget’ı** (küçük / orta / büyük, Türkçe): rota + durum + hava (büyük); veri widget içinde Asemanjoo + Open-Meteo
- **Canlı Aktivite** (yerel güncelleme): uçuş detayından başlatılır; push/APNs yok
- **Son güncelleme** etiketi (HH:mm) liste, detay ve widget’ta
- Gidiş ve dönüş için ayrı tarih seçimi; sonuçlar **Gidiş / Dönüş** sekmelerinde
- Uçuş kartları: havayolu rozeti, saatler (yerel), süre, terminal / kapı / durum; karta dokununca detay
- Karanlık mod, aşağı çekerek yenileme, Türkçe boş / yükleme / hata mesajları

## Veri kaynağı

| Kaynak | Anahtar | Kapsam |
| --- | --- | --- |
| [Asemanjoo](https://asemanjoo.ir/en/data/api) | Gerekmez | Havalimanı panoları (`kind=dep` / `arr`, yaklaşık 48 saat); ücretsiz |
| [AeroDataBox](https://rapidapi.com/aedbx-aedbx/api/aerodatabox) (RapidAPI) | Ücretsiz Basic — uygulama içi | Uzun vadeli tarife; yedek |
| [Open-Meteo](https://open-meteo.com/) | Gerekmez | Havalimanı koordinatında saatlik hava; [CC BY 4.0](https://open-meteo.com/en/license) |

**Varsayılan:** Asemanjoo (anahtarsız). Liste desteklenen rotalar ve yakın tarihler için en iyidir.

**İsteğe bağlı:** Ayarlar → RapidAPI anahtarı (Keychain; repoda yok).

## Sideloadly ile Windows / Surface (5 adım)

1. GitHub **Actions** → son yeşil iş → **UcaklaraBak-unsigned-ipa** yapıtını indirin; `UcaklaraBak.ipa` dosyasını çıkarın.
2. [Sideloadly](https://sideloadly.io/) + klasik iTunes / iCloud for Windows.
3. iPhone USB; **Bu bilgisayara güven**.
4. IPA’yı Sideloadly ile Apple ID ile yükleyin.
5. **Geliştirici Modu** ve profile güvenin (~7 gün ücretsiz imza).

## Sideloadly: widget ve Watch

Ücretsiz Apple ID ile widget’lı IPA için fizibilite tablosu ve kurulum uyarıları: [`docs/SIDELOAD_FEASIBILITY.md`](docs/SIDELOAD_FEASIBILITY.md).

Kısa özet: widget eklentisi muhtemelen kurulur (ana app + widget = 2 App ID); Sideloadly’de **eklentileri kaldırma** seçeneğini kapatın. App Groups kullanılmaz; widget yapılandırmasını ana ekrandan düzenleyin. Apple Watch Series 6 (max watchOS 26) + Windows Sideloadly ile watch app kurulumu **doğrulanmadı** — çoğu rapor watch bundle’ının strip edildiğini söylüyor.

## Geliştirme ve CI

- [XcodeGen](https://github.com/yonaskolb/XcodeGen) → `project.yml`
- CI: `.github/workflows/ios.yml` — unsigned IPA artefact

```bash
brew install xcodegen
xcodegen generate
open UcaklaraBak.xcodeproj
```

## Havalimanı verisi

`Resources/airports.json`, [OurAirports](https://ourairports.com/data/) `airports.csv` dosyasından üretilir (filtre: IATA kodu olan large/medium/small havalimanı, `scheduled_service=yes`). **Lisans:** veri kümesi [Public Domain](https://ourairports.com/data/) (OurAirports). Yeniden üretim: `pip install timezonefinder` → `python3 Scripts/build_airports.py`.

## Lisans

Deneme amaçlı açık kaynak. Asemanjoo verisi ODbL koşullarına tabidir; AeroDataBox / RapidAPI plan şartlarına uyun. OurAirports havalimanı listesi Public Domain’dır.