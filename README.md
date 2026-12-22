# Klasör Adı

macOS için AppKit uygulaması. Bir klasördeki dosyaların adlarını klasörün adıyla değiştirir; önce eski ve yeni adları gösterir.

Örnek: `Tatil/a.jpg` → `Tatil/Tatil_001.jpg`, `Tatil/b.png` → `Tatil/Tatil_002.png`.
Tek dosya varsa numara eklenmez: `Tatil/a.jpg` → `Tatil/Tatil.jpg`.

## Hazır uygulama

[Apple Silicon Mac uygulamasını indir](https://github.com/rosenhomee/klasor-adi/raw/refs/heads/main/Klasor-Adi-macOS.zip). ZIP dosyasını açıp uygulamayı çalıştırın. Intel Mac için aşağıdaki betikle derleyin. İndirilen sürüm Apple noter onayı içermez.

## Kullanım

1. Uygulamayı açın ve **Klasör Seç…** düğmesine basın.
2. Yeni adları önizlemede kontrol edin.
3. **Dosyayı Yeniden Adlandır** düğmesine basıp onaylayın.
4. Gerekirse aynı oturumda **Geri Al** düğmesini kullanın.

Uzantılar korunur; numaralar dosya adlarının sayısal sırasına göre verilir. Alt klasörler, gizli dosyalar, paketler ve sembolik bağlantılar işlenmez. Mevcut hedeflerin üzerine yazılmaz. Seçilen klasörde işlem sırasında başka uygulamalarla değişiklik yapmayın. Geri alma bilgisi yalnızca bellektedir; uygulama kapanınca veya başka klasör seçilince silinir. Önemli dosyalar için yedek bulundurun.

## Derleme

macOS 13+ ve Swift 5.9+ (Xcode Command Line Tools) gerekir. XCTest testleri için tam Xcode kurulumu gerekir. Harici bağımlılık yoktur.

```sh
swift test
bash build-app.sh
open "dist/Klasör Adı.app"
```

Derleme mevcut Mac mimarisi içindir. `dist` klasöründeki uygulamayı Uygulamalar klasörünüze taşıyabilirsiniz. Yerel paket ad hoc imzalanır; Apple noter onayı içermez. Başka Mac'lere dağıtım için Developer ID ile imzalama ve noter onayı gerekir.

## Testler

Dosya içeriğinin korunması, geri alma, uzantısız dosyalar, atlanan öğeler, hedef çakışmaları ve karşılıklı ad değişimi XCTest ile doğrulanır.
