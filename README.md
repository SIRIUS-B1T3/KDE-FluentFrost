# KDE-FluentFrost

KDE Plasma 6 için geliştirilmiş, taşınabilir, şablon tabanlı ve etkileşimli kurulum aracına sahip **FluentFrost** tema ve masaüstü özelleştirme paketi.

- **Repo:** [SIRIUS-B1T3/KDE-FluentFrost](https://github.com/SIRIUS-B1T3/KDE-FluentFrost)
- **Hedef Ortam:** KDE Plasma 6 (Wayland / X11)
- **Lisans:** `GPL-3.0-only` (üçüncü taraf bileşenlerin kendi lisansları korunur; bkz. [CREDITS.md](CREDITS.md))

## İçerik
- **Panel & Widget'lar:** Alt yüzer panel (`thickness=52`, `floating=1`, `dodgewindows`), `Simple Separator`, `Panel Colorizer` (+ `FluentFrost` preset), `Kontrol İstasyonu` (`kglasscontrol`), temiz boş şablonlu `Simgesel Görev Yöneticisi` (`icontasks`)
- **Masaüstü Widget'ları:** `Sirius Network Speed` (`kglassnetspeed`), `Cam Saat ve Hava Kartı` (`kglassc`) — kurulumda GitHub depolarından en güncel sürümleri çekilir
- **Görünüm & Ses:** `BreezeLight` renk şeması, `Breeze` pencere dekorasyonu (`ButtonLarge`, `WD_FULL`), `Win11` simge paketi, `breeze_cursors`, `Modern Minimal UI` sistem sesleri, `Noto Sans 10pt` (GTK 3/4 senkronlu)
- **KWin 6 Efektleri:** Blur, Magic Lamp, Translucency, Wobbly Windows
- **Duvar Kağıdı:** `assets/wallpapers/fluentfrost-wallpaper.jpg` (`3841x2400`, 16:10) — dinamik `$HOME` yoluna kopyalanarak masaüstü ve kilit ekranına uygulanır

## Kurulum
```bash
git clone https://github.com/SIRIUS-B1T3/KDE-FluentFrost.git
cd KDE-FluentFrost

# Kuru çalışma (sistemde hiçbir değişiklik yapmaz)
./install.sh --dry-run

# Etkileşimli kurulum (kategori/detay seçimi, bağımlılık onayı, otomatik yedekleme)
./install.sh

# Yedekten geri alma
./install.sh --rollback
# veya:
./restore.sh
```
