<div align="center">

<img src="Resources/icon.png" width="128" alt="Pegboard">

# Pegboard

**macOS için ücretsiz, açık kaynaklı ve hafif pano yöneticisi. Gizli ve çevrimdışı.**

<a href="https://github.com/oguzcicekdal/pegboard/releases/download/v1.3.0/Pegboard-1.3.0.dmg"><img src="Resources/download-tr.png" height="56" alt="macOS için indir"></a>

macOS 13 veya üstü · Apple silicon ve Intel · [İlk açılış](#kurulum)

[![Sürüm](https://img.shields.io/github/v/release/oguzcicekdal/pegboard?label=s%C3%BCr%C3%BCm&color=ffcc00)](https://github.com/oguzcicekdal/pegboard/releases/latest)
![macOS 13+](https://img.shields.io/badge/macOS-13%2B-1a1a1a)
[![MIT lisansı](https://img.shields.io/github/license/oguzcicekdal/pegboard?label=lisans&color=1a1a1a)](LICENSE)
[![İndirme](https://img.shields.io/github/downloads/oguzcicekdal/pegboard/total?label=indirme&color=1a1a1a)](https://github.com/oguzcicekdal/pegboard/releases)
[![Testler](https://github.com/oguzcicekdal/pegboard/actions/workflows/tests.yml/badge.svg)](https://github.com/oguzcicekdal/pegboard/actions/workflows/tests.yml)

[English](README.md) · **Türkçe**

<img src="Resources/demo-tr.gif" width="760" alt="Komut tuşuna iki kez basıp geçmişi açma, yazarak arama, Return ile yapıştırma">

</div>

macOS için küçük bir pano geçmişi uygulaması. Menü çubuğunda durur, kopyaladıklarını saklar ve klavyeden geri yapıştırır.

- Metin, görsel ve dosyaları saklar: varsayılan olarak son 300 öğe (30 ile 1.000 arası) ve sabitlediklerin
- Büyük/küçük harf ve aksan ayırmayan arama
- Parola yöneticilerinin gizli olarak işaretlediği öğeleri ve seçtiğin uygulamalardan kopyalananları kaydetmez
- Değiştirilebilir kısayollar
- Türkçe ve İngilizce arayüz
- Şifrelenmiş ve yalnızca Mac'inde duran geçmiş; uygulama internete bağlanmaz

## Kurulum

macOS 13 veya üstü gerekir; Apple silicon ve Intel Mac'lerde çalışır.

### Tek komutla

**Terminal**'i aç, bu satırı yapıştır ve Return'e bas:

```sh
curl -fsSL https://raw.githubusercontent.com/oguzcicekdal/pegboard/main/install.sh | sh
```

Son sürümü indirir, imzasını denetler, kurar ve açar. Aşağıda anlatılan macOS uyarısı çıkmaz. Sonra karşılama penceresinde **İzin Ver…** düğmesine tıkla ve Pegboard'u aç. Güncellemek için aynı satırı yeniden çalıştır. İstersen önce [betiği](install.sh) okuyabilirsin.

### Disk görüntüsüyle

1. [Pegboard'u indir](https://github.com/oguzcicekdal/pegboard/releases/download/v1.3.0/Pegboard-1.3.0.dmg).
2. Dosyayı aç ve **Pegboard**'a çift tıkla.
3. Uygulama Apple tarafından onaylanmadığı (notarization) için macOS ilk açılışta engeller. **Bitti**'ye bas. Sonra **Sistem Ayarları > Gizlilik ve Güvenlik** bölümünde en alta kaydırıp **Yine de Aç**'a tıkla.

   <img src="Resources/open-anyway-tr.png" width="600" alt="Bitti'ye bas, sonra Gizlilik ve Güvenlik sayfasının en altında Yine de Aç'a tıkla">

4. **Install** (Kur) düğmesine tıkla. Pegboard kendini Uygulamalar klasörüne kopyalar, açılır ve diski çıkarır. İstersen **Applications** klasörüne kendin de sürükleyebilirsin; o zaman uyarıda **Çöp Sepeti'ne Taşı** düğmesi de çıkar, ona değil **Bitti**'ye bas.
5. Karşılama penceresi açılır. Dili oradan Türkçe yapabilirsin. **İzin Ver…** düğmesine tıkla ve **Erişilebilirlik** listesinde Pegboard'u aç. Çift basışla açılması ve otomatik yapıştırma için gereklidir.

Pegboard menü çubuğunda çalışır, Dock'ta simgesi yoktur. Erişilebilirlik izni vermezsen geçmişi ⌃⌘V ile açıp seçtiğin öğeyi ⌘V ile yapıştırabilirsin.

Arayüz dilini sonradan değiştirmek için menü çubuğu simgesinden **Settings… > Language** yolunu izle.

Güncellemek için Pegboard'dan çık, yeni sürümü indir ve aynı şekilde kur. Geçmişin ve ayarların korunur. macOS yeniden **Yine de Aç**'a tıklamanı isteyebilir.

### Homebrew

```sh
brew tap oguzcicekdal/pegboard https://github.com/oguzcicekdal/pegboard
brew trust --cask oguzcicekdal/pegboard/pegboard
brew install --cask oguzcicekdal/pegboard/pegboard
```

Ardından Pegboard'u Uygulamalar klasöründen aç, yukarıdaki 3. ve 5. adımları izle. Güncellemek için: `brew upgrade --cask pegboard`.

## Kısayollar

| İşlem | Varsayılan |
|---|---|
| Geçmişi aç veya kapat | Çift ⌘ ya da ⌃⌘V |
| Seçili öğeyi yapıştır | Return |
| İlk dokuz öğeden birini yapıştır | ⌘1–9 |
| Sabitle veya sabitlemeyi kaldır | ⌘P |
| Sil | ⌘⌫ |
| Ayarları aç (geçmiş açıkken) | ⌘, |
| Kapat | Esc |

Fareyle sabitlemek veya silmek için öğenin üzerine gel ya da sağ tıkla.

Geçmişi açma, hızlı seçme, sabitleme ve silme kısayollarını menü çubuğundaki **Ayarlar…** bölümünden değiştirebilirsin. Dil, geçmiş ve disk sınırı ayarları da oradadır.

## Gizlilik

Geçmiş, `~/Library/Application Support/Pegboard` klasöründe AES-GCM ile şifrelenmiş olarak durur. Anahtar, Mac'inin Anahtar Zinciri'nde saklanır. 1.1.0 ve önceki sürümler geçmişi şifresiz saklıyordu; yeni sürüm ilk açılışta bu geçmişi şifreler ve eski dosyaları siler. Daha önce alınmış yedeklerde (örneğin Time Machine) eski dosyalar kalmış olabilir.

Banka uygulaması gibi belirli uygulamalardan kopyalananların kaydedilmemesi için onları Ayarlar'daki **Şu uygulamalardan kaydetme** bölümüne ekle. Menü çubuğundan kaydı duraklatabilir, sabitlenmemiş öğeleri temizleyebilir veya tüm geçmişi silebilirsin.

## Sürümler

Her sürümde nelerin değiştiği [CHANGELOG.md](CHANGELOG.md) dosyasında (İngilizce).

## Kaynaktan derleme

Xcode Command Line Tools gerekir (`xcode-select --install`).

`./build.sh install` uygulamayı derler ve `~/Applications` klasörüne kurar.

## Lisans

MIT lisansı; bkz. [LICENSE](LICENSE).
