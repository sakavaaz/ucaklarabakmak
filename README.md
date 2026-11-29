# Uçaklara Bak

Windows’ta Mac olmadan derlenen, GitHub Actions üzerinde imzasız (unsigned) IPA üreten küçük bir SwiftUI deneme uygulaması. **12 Aralık 2026** için **Ankara Esenboğa (ESB)** ile **Stuttgart (STR)** arasındaki uçuşları listeler.

## Veri kaynağı

| Kaynak | Anahtar | Gelecek tarih | Bu rota |
| --- | --- | --- | --- |
| [Navo24](https://flight.navo24.com/docs) | Gerekmez (günde 1 deneme) | ~7 gün | ESB tam kapsamda değil; 12.12.2026 için genelde boş |
| [AeroDataBox](https://rapidapi.com/aedbx-aedbx/api/aerodatabox) (RapidAPI) | Ücretsiz Basic — anahtarı uygulama içinde | Aylar öncesine kadar (plana bağlı) | ESB kalkışları FIDS ile; STR filtresi uygulama içinde |

**Öneri:** 12 Aralık 2026 için uygulamada **Ayarlar → RapidAPI anahtarı** alanına, RapidAPI’de ücretsiz abone olduğunuz AeroDataBox uygulama anahtarını yapıştırın. Anahtar yalnızca cihaz Keychain’inde saklanır; repoya veya sunucuya gitmez.

## Sideloadly ile Windows / Surface (5 adım)

1. GitHub’da **Actions** sekmesinden son yeşil iş akışına girin; **UcaklaraBak-unsigned-ipa** yapıtını indirin, ZIP’i açın, içindeki `UcaklaraBak.ipa` dosyasını bir klasöre koyun.
2. [Sideloadly](https://sideloadly.io/) kurun. Apple’ın sitesinden **iTunes** ve **iCloud for Windows**’un klasik (Microsoft Store olmayan) sürümlerini yükleyin — Sideloadly bunlara ihtiyaç duyar.
3. iPhone’u USB ile bağlayın; cihazda **Bu bilgisayara güven** deyin. Sideloadly cihazı görmelidir.
4. IPA dosyasını Sideloadly penceresine sürükleyin; **Apple ID** olarak ücretsiz kişisel Apple hesabınızı girin (şifre yine cihazınıza özgü oturumla işlenir). İmzalayıp yüklemeyi başlatın.
5. Telefonda **Ayarlar → Gizlilik ve Güvenlik → Geliştirici Modu**’nu açın (iOS 17+). Ardından **Ayarlar → Genel → VPN ve Cihaz Yönetimi** altında geliştirici profiline güvenin. **Not:** Ücretsiz Apple ID ile imza yaklaşık **7 gün** geçerlidir; süre dolunca Windows’ta aynı adımlarla yeniden imzalamanız gerekir.

## Geliştirme ve CI

- Proje [XcodeGen](https://github.com/yonaskolb/XcodeGen) ile `project.yml` dosyasından üretilir.
- CI: `.github/workflows/ios.yml` — `push` (main), `pull_request`, `workflow_dispatch` tetikler; macOS koşucuda imzasız `.ipa` yapıtı yükler.

Mac’iniz varsa yerelde:

```bash
brew install xcodegen
xcodegen generate
open UcaklaraBak.xcodeproj
```

## Lisans

Deneme amaçlı açık kaynak; üçüncü taraf API kullanım koşullarına uyun (özellikle AeroDataBox / RapidAPI ücretsiz planının ticari olmayan kullanım şartları).