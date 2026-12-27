#!/usr/bin/env bash
# KDE-FluentFrost — Etkileşimli KDE Plasma 6 Tema & RICE Kurulum Aracı
# Repo: https://github.com/SIRIUS-B1T3/KDE-FluentFrost
# Lisans: GPL-3.0-only (bkz. LICENSE)

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_ROOT="${XDG_DATA_HOME:-$HOME/.local/share}/rice-backups"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}"

DRY_RUN=false
ROLLBACK_MODE=false

declare -A CAT_ENABLED=(
    [panel]=1
    [widgets]=1
    [sounds]=1
    [windows]=1
    [theme]=1
    [icons]=1
    [fonts]=1
    [wallpaper]=1
    [kwin]=1
)

CAT_ORDER=(panel widgets sounds windows theme icons fonts wallpaper kwin)

declare -A CAT_TITLES=(
    [panel]="Panel"
    [widgets]="Masaüstü Widget'ları"
    [sounds]="Ses"
    [windows]="Pencereler"
    [theme]="Renk & Tema"
    [icons]="Simgeler & İmleç"
    [fonts]="Yazı Tipleri"
    [wallpaper]="Duvar Kağıdı"
    [kwin]="KWin Efekt & Betikleri"
)

usage() {
    cat <<'EOF'
KDE-FluentFrost Kurulum Aracı
Kullanım: ./install.sh [SEÇENEKLER]

Seçenekler:
  --dry-run     Sistemde hiçbir değişiklik yapmadan denetim ve kurulum planını gösterir.
  --rollback    Son yedekten geri alma aracını (restore.sh) başlatır.
  -h, --help    Bu yardım mesajını gösterir.
EOF
}

for arg in "$@"; do
    case "$arg" in
        --dry-run) DRY_RUN=true ;;
        --rollback) ROLLBACK_MODE=true ;;
        -h|--help) usage; exit 0 ;;
        *) echo "Bilinmeyen parametre: $arg" >&2; usage; exit 1 ;;
    esac
done

if [[ "$ROLLBACK_MODE" == true ]]; then
    exec "$SCRIPT_DIR/restore.sh"
fi

# --- ADIM A: Hedef Sistem Denetimi ---
DISTRO="Bilinmiyor"
PKG_MGR="Bilinmiyor"
PLASMA_MAJOR="0"
SESSION_TYPE="${XDG_SESSION_TYPE:-bilinmiyor}"
KPACKAGETOOL=""
KWRITECONFIG=""
QDBUS_BIN=""

detect_system() {
    if [[ -r /etc/os-release ]]; then
        # shellcheck disable=SC1091
        source /etc/os-release
        DISTRO="${PRETTY_NAME:-$NAME}"
    fi

    for pm in pacman apt dnf zypper; do
        if command -v "$pm" >/dev/null 2>&1; then
            PKG_MGR="$pm"
            break
        fi
    done

    if command -v kpackagetool6 >/dev/null 2>&1; then
        PLASMA_MAJOR="6"
        KPACKAGETOOL="kpackagetool6"
        KWRITECONFIG="kwriteconfig6"
    elif command -v kpackagetool5 >/dev/null 2>&1; then
        PLASMA_MAJOR="5"
        KPACKAGETOOL="kpackagetool5"
        KWRITECONFIG="kwriteconfig5"
    fi

    for qb in qdbus6 qdbus-qt6 qdbus; do
        if command -v "$qb" >/dev/null 2>&1; then
            QDBUS_BIN="$qb"
            break
        fi
    done
}

check_plasmoid_status() {
    local pid="$1"
    if [[ -d "$DATA_DIR/plasma/plasmoids/$pid" || -d "/usr/share/plasma/plasmoids/$pid" ]]; then
        echo "KURULU (Güncellenebilir)"
    else
        echo "EKSİK"
    fi
}

check_component_status() {
    local comp_id="$1"
    case "$comp_id" in
        zayron.simple.separator|luisbocanegra.panel.colorizer|org.sirius.kontrolistasyonu|org.sirius.plasmoid.networkspeed|org.kwin6.camkart)
            check_plasmoid_status "$comp_id"
            ;;
        modern-minimal-ui-sounds-v1.2)
            [[ -d "$DATA_DIR/sounds/modern-minimal-ui-sounds-v1.2" || -d "$DATA_DIR/sounds/modern-minimal-ui-sounds" ]] && echo "KURULU" || echo "EKSİK"
            ;;
        Win11)
            [[ -d "$DATA_DIR/icons/Win11" || -d "/usr/share/icons/Win11" ]] && echo "KURULU" || echo "EKSİK"
            ;;
        WillowLight)
            [[ -d "$DATA_DIR/aurorae/themes/WillowLight" || -d "/usr/share/aurorae/themes/WillowLight" ]] && echo "KURULU" || echo "EKSİK"
            ;;
        fluentfrost-wallpaper)
            [[ -f "$SCRIPT_DIR/assets/wallpapers/fluentfrost-wallpaper.jpg" ]] && echo "PAKETTE HAZIR" || echo "EKSİK"
            ;;
        *)
            echo "DAHİLİ/ŞABLON"
            ;;
    esac
}

print_panel_notice() {
    echo ""
    echo "  [UYARI — PANEL DİZİLİMİ VE VERİ KORUMA POLİTİKASI]"
    echo "  Paneliniz FluentFrost düzenine (alt yüzer panel, 52px, ortalı, içeriğe sığdır,"
    echo "  pencerelerden kaçma + Kickoff, Simple Separator, Spacer, İkon Görev Yöneticisi,"
    echo "  Spacer, Sistem Tepsisi, Saat, Panel Colorizer, Kontrol İstasyonu) geçirilecektir."
    echo "  Mevcut görev yöneticinizdeki sabitlenmiş uygulamalar (launchers) korunacaktır."
}

print_category_details() {
    local cat_id="$1"
    echo ""
    echo "================================================================"
    echo " KATEGORİ DETAYI: ${CAT_TITLES[$cat_id]}"
    echo "================================================================"
    case "$cat_id" in
        panel)
            echo " 1. Mevcut Paneli Şekillendirme (thickness=52, floating=1, center, fit, dodgewindows)"
            echo "    Kaynak: templates/shape-panel.js.tpl | Lisans: GPL-3.0-only | Durum: HAZIR"
            echo " 2. Kontrol İstasyonu (org.sirius.kontrolistasyonu)"
            echo "    Kaynak: GitHub (https://github.com/SIRIUS-B1T3/kglasscontrol) | Lisans: GPL-3.0-or-later | Durum: $(check_component_status org.sirius.kontrolistasyonu)"
            echo " 3. Simple Separator (zayron.simple.separator v1.4.4)"
            echo "    Kaynak: KDE Store (https://store.kde.org/p/2137418) | Lisans: GPL-3.0-or-later | Durum: $(check_component_status zayron.simple.separator)"
            echo " 4. Panel Colorizer + FluentFrost Preset (luisbocanegra.panel.colorizer v8.2.0)"
            echo "    Kaynak: GitHub (https://github.com/luisbocanegra/plasma-panel-colorizer) | Lisans: GPL-3.0-only | Durum: $(check_component_status luisbocanegra.panel.colorizer)"
            print_panel_notice
            ;;
        widgets)
            echo " 1. Sirius Network Speed (org.sirius.plasmoid.networkspeed)"
            echo "    Kaynak: GitHub (https://github.com/SIRIUS-B1T3/kglassnetspeed) | Lisans: GPL-3.0-only | Durum: $(check_component_status org.sirius.plasmoid.networkspeed)"
            echo " 2. Cam Saat ve Hava Kartı (org.kwin6.camkart)"
            echo "    Kaynak: GitHub (https://github.com/SIRIUS-B1T3/kglassc) | Lisans: GPL-3.0-only | Durum: $(check_component_status org.kwin6.camkart)"
            ;;
        sounds)
            echo " 1. Modern Minimal UI Sounds (modern-minimal-ui-sounds-v1.2)"
            echo "    Kaynak: GitHub (https://github.com/cadecomposer/modern-minimal-ui-sounds) | Lisans: CC-BY-SA-4.0 | Durum: $(check_component_status modern-minimal-ui-sounds-v1.2)"
            ;;
        windows)
            echo " 1. WillowLight Aurorae Pencere Dekorasyonu (doncsugar/willow-theme)"
            echo "    Kaynak: GitHub (https://github.com/doncsugar/willow-theme) | Lisans: GPL-3.0-only | Durum: $(check_component_status WillowLight)"
            echo " 2. Breeze Uygulama Stili (ButtonLarge, WD_FULL)"
            echo "    Kaynak: templates/breezerc.tpl | Lisans: GPL-3.0-only | Durum: HAZIR"
            ;;
        theme)
            echo " 1. BreezeLight Renk Şeması & Animasyon Hızı (0.707)"
            echo "    Kaynak: KDE Plasma Dahili + templates/kdeglobals.tpl | Lisans: GPL-3.0-only | Durum: HAZIR"
            ;;
        icons)
            echo " 1. Win11 Icon Theme"
            echo "    Kaynak: GitHub (https://github.com/yeyushengfan258/Win11-icon-theme) | Lisans: GPL-3.0-only | Durum: $(check_component_status Win11)"
            echo " 2. Breeze Cursors (breeze_cursors)"
            echo "    Kaynak: KDE Plasma Dahili | Lisans: GPL-2.0-or-later | Durum: DAHİLİ"
            ;;
        fonts)
            echo " 1. Noto Sans (10pt) + GTK 3/4 Senkronizasyonu"
            echo "    Kaynak: Dağıtım Deposu + templates/gtk-settings.ini.tpl | Lisans: OFL-1.1 | Durum: HAZIR"
            ;;
        wallpaper)
            echo " 1. FluentFrost Duvar Kağıdı (3841x2400, 16:10)"
            echo "    Kaynak: assets/wallpapers/fluentfrost-wallpaper.jpg | Durum: $(check_component_status fluentfrost-wallpaper)"
            ;;
        kwin)
            echo " 1. KWin 6 Dahili Efektleri (Blur, Magic Lamp, Translucency, Wobbly Windows)"
            echo "    Kaynak: templates/kwinrc.tpl | Lisans: GPL-3.0-only | Durum: $( [[ "$PLASMA_MAJOR" == "6" ]] && echo "UYUMLU" || echo "UYUMSUZ/ATLANDI" )"
            ;;
    esac
    echo "================================================================"
}

# --- ADIM B: Etkileşimli Kategorik & Drill-Down Rapor ---
interactive_menu() {
    while true; do
        echo ""
        echo "================ KDE-FluentFrost KURULUM MENÜSÜ ================"
        local idx=1
        for cid in "${CAT_ORDER[@]}"; do
            local mark="[X]"
            [[ "${CAT_ENABLED[$cid]}" -eq 0 ]] && mark="[ ]"
            printf " %d) %s %-26s\n" "$idx" "$mark" "${CAT_TITLES[$cid]}"
            idx=$((idx + 1))
        done
        echo "----------------------------------------------------------------"
        echo " Komutlar: [1-9] Detay aç (drill-down) | t<no> Aç/Kapat (örn: t2)"
        echo "           c) Kuruluma devam et        | q) Çıkış"
        echo "================================================================"
        read -r -p "Seçiminiz: " choice
        case "$choice" in
            [1-9])
                local target="${CAT_ORDER[$((choice - 1))]}"
                print_category_details "$target"
                read -r -p "Devam etmek için Enter'a basın..." _
                ;;
            t[1-9])
                local num="${choice#t}"
                local target="${CAT_ORDER[$((num - 1))]}"
                if [[ "${CAT_ENABLED[$target]}" -eq 1 ]]; then
                    CAT_ENABLED[$target]=0
                else
                    CAT_ENABLED[$target]=1
                fi
                ;;
            c|C) break ;;
            q|Q) echo "Kurulum kullanıcı tarafından iptal edildi."; exit 0 ;;
            *) echo "Geçersiz seçim: $choice" ;;
        esac
    done
}

install_plasmoid_from_git() {
    local repo_url="$1"
    local subdir="$2"
    local tmp_dir
    tmp_dir="$(mktemp -d)"
    echo "[İNDİRİLİYOR] $repo_url"
    if git clone --depth 1 "$repo_url" "$tmp_dir/repo"; then
        local pkg_path="$tmp_dir/repo"
        [[ -n "$subdir" ]] && pkg_path="$tmp_dir/repo/$subdir"
        if "$KPACKAGETOOL" -t Plasma/Applet -u "$pkg_path" >/dev/null 2>&1; then
            echo "[TAMAM] Güncellendi: $repo_url"
        elif "$KPACKAGETOOL" -t Plasma/Applet -i "$pkg_path"; then
            echo "[TAMAM] Kuruldu: $repo_url"
        else
            echo "[UYARI] Plasmoid kurulumu başarısız oldu ($repo_url), devam ediliyor." >&2
        fi
    else
        echo "[UYARI] $repo_url klonlanamadı, atlandı." >&2
    fi
    rm -rf "$tmp_dir"
}

install_simple_separator_from_store() {
    if ! command -v curl >/dev/null 2>&1 || ! command -v python3 >/dev/null 2>&1; then
        echo "[UYARI] Simple Separator için curl/python3 bulunamadı; manuel kurulum: https://store.kde.org/p/2137418"
        return 0
    fi
    local dl_url
    dl_url="$(curl -fsSL "https://api.kde-look.org/ocs/v1/content/data/2137418?format=json" 2>/dev/null | python3 -c '
import json, sys
try:
    d = json.load(sys.stdin)["data"][0]
    for k in sorted(d.keys()):
        if k.startswith("downloadlink") and d[k]:
            print(d[k]); break
except Exception:
    pass
' || true)"
    if [[ -n "$dl_url" ]]; then
        local tmp_dir
        tmp_dir="$(mktemp -d)"
        echo "[İNDİRİLİYOR] Simple Separator (KDE Store #2137418)"
        if curl -fsSL "$dl_url" -o "$tmp_dir/pkg_archive"; then
            mkdir -p "$tmp_dir/extracted"
            if tar -xf "$tmp_dir/pkg_archive" -C "$tmp_dir/extracted" 2>/dev/null || unzip -q "$tmp_dir/pkg_archive" -d "$tmp_dir/extracted" 2>/dev/null; then
                local meta_file pkg_dir
                meta_file="$(find "$tmp_dir/extracted" -maxdepth 3 \( -name "metadata.json" -o -name "metadata.desktop" \) -print -quit)"
                if [[ -n "$meta_file" ]]; then
                    pkg_dir="$(dirname "$meta_file")"
                    if "$KPACKAGETOOL" -t Plasma/Applet -u "$pkg_dir" >/dev/null 2>&1; then
                        echo "[TAMAM] Simple Separator güncellendi."
                    elif "$KPACKAGETOOL" -t Plasma/Applet -i "$pkg_dir"; then
                        echo "[TAMAM] Simple Separator kuruldu."
                    else
                        echo "[UYARI] Simple Separator kurulamadı; manuel kurulum: https://store.kde.org/p/2137418" >&2
                    fi
                else
                    echo "[UYARI] Simple Separator arşivi içinde metadata.json bulunamadı; manuel kurulum: https://store.kde.org/p/2137418" >&2
                fi
            else
                echo "[UYARI] Simple Separator arşivi açılamadı; manuel kurulum: https://store.kde.org/p/2137418" >&2
            fi
        else
            echo "[UYARI] Simple Separator indirilemedi; manuel kurulum: https://store.kde.org/p/2137418" >&2
        fi
        rm -rf "$tmp_dir"
    else
        echo "[UYARI] KDE Store indirme bağlantısı alınamadı; manuel kurulum: https://store.kde.org/p/2137418"
    fi
}

# --- ADIM C: Bağımlılık ve GitHub İndirme Onayı ---
confirm_and_install_deps() {
    local actions=()

    if [[ "${CAT_ENABLED[panel]}" -eq 1 ]]; then
        actions+=("GitHub -> https://github.com/SIRIUS-B1T3/kglasscontrol (org.sirius.kontrolistasyonu -> $KPACKAGETOOL)")
        if [[ "$(check_component_status luisbocanegra.panel.colorizer)" == "EKSİK" ]]; then
            actions+=("GitHub -> https://github.com/luisbocanegra/plasma-panel-colorizer (package/ -> $KPACKAGETOOL)")
        fi
        if [[ "$(check_component_status zayron.simple.separator)" == "EKSİK" ]]; then
            actions+=("KDE Store #2137418 -> https://store.kde.org/p/2137418 (Simple Separator -> $KPACKAGETOOL)")
        fi
    fi

    if [[ "${CAT_ENABLED[widgets]}" -eq 1 ]]; then
        actions+=("GitHub -> https://github.com/SIRIUS-B1T3/kglassnetspeed (org.sirius.plasmoid.networkspeed -> $KPACKAGETOOL)")
        actions+=("GitHub -> https://github.com/SIRIUS-B1T3/kglassc (org.kwin6.camkart -> $KPACKAGETOOL)")
    fi

    if [[ "${CAT_ENABLED[sounds]}" -eq 1 && "$(check_component_status modern-minimal-ui-sounds-v1.2)" == "EKSİK" ]]; then
        actions+=("GitHub -> https://github.com/cadecomposer/modern-minimal-ui-sounds.git -> $DATA_DIR/sounds/modern-minimal-ui-sounds-v1.2")
    fi

    if [[ "${CAT_ENABLED[icons]}" -eq 1 && "$(check_component_status Win11)" == "EKSİK" ]]; then
        actions+=("GitHub -> https://github.com/yeyushengfan258/Win11-icon-theme.git -> $DATA_DIR/icons")
    fi

    if [[ "${CAT_ENABLED[windows]}" -eq 1 && "$(check_component_status WillowLight)" == "EKSİK" ]]; then
        actions+=("GitHub -> https://github.com/doncsugar/willow-theme.git (aurorae-themes/WillowLight -> $DATA_DIR/aurorae/themes/WillowLight)")
    fi

    if [[ "${#actions[@]}" -eq 0 ]]; then
        echo "[BİLGİ] Harici GitHub/KDE Store indirmesi gerekmiyor."
        return 0
    fi

    echo ""
    echo "================ BAĞIMLILIK & GITHUB İNDİRME ONAYI ================"
    for act in "${actions[@]}"; do
        echo "  -> $act"
    done
    echo "==================================================================="

    if [[ "$DRY_RUN" == true ]]; then
        echo "[DRY-RUN] Yukarıdaki indirme/kurulum işlemleri gerçek kurulumda onayınızla çalıştırılacaktır."
        return 0
    fi

    read -r -p "Yukarıdaki GitHub/KDE Store indirmelerini onaylıyor musunuz? [e/H]: " ans
    if [[ ! "$ans" =~ ^[eEyY]$ ]]; then
        echo "[BİLGİ] Harici indirmeler kullanıcı tarafından atlandı."
        return 0
    fi

    if [[ -z "$KPACKAGETOOL" ]]; then
        echo "[UYARI] kpackagetool6 bulunamadı; plasmoid kurulumları atlandı."
    else
        if [[ "${CAT_ENABLED[panel]}" -eq 1 ]]; then
            install_plasmoid_from_git "https://github.com/SIRIUS-B1T3/kglasscontrol.git" "org.sirius.kontrolistasyonu"
            if [[ "$(check_component_status luisbocanegra.panel.colorizer)" == "EKSİK" ]]; then
                install_plasmoid_from_git "https://github.com/luisbocanegra/plasma-panel-colorizer.git" "package"
            fi
            if [[ "$(check_component_status zayron.simple.separator)" == "EKSİK" ]]; then
                install_simple_separator_from_store
            fi
        fi
        if [[ "${CAT_ENABLED[widgets]}" -eq 1 ]]; then
            install_plasmoid_from_git "https://github.com/SIRIUS-B1T3/kglassnetspeed.git" ""
            install_plasmoid_from_git "https://github.com/SIRIUS-B1T3/kglassc.git" ""
        fi
    fi

    if [[ "${CAT_ENABLED[sounds]}" -eq 1 && "$(check_component_status modern-minimal-ui-sounds-v1.2)" == "EKSİK" ]]; then
        mkdir -p "$DATA_DIR/sounds"
        git clone --depth 1 https://github.com/cadecomposer/modern-minimal-ui-sounds.git "$DATA_DIR/sounds/modern-minimal-ui-sounds-v1.2"
    fi

    if [[ "${CAT_ENABLED[icons]}" -eq 1 && "$(check_component_status Win11)" == "EKSİK" ]]; then
        local tmp_dir
        tmp_dir="$(mktemp -d)"
        git clone --depth 1 https://github.com/yeyushengfan258/Win11-icon-theme.git "$tmp_dir/Win11-icon-theme"
        mkdir -p "$DATA_DIR/icons"
        "$tmp_dir/Win11-icon-theme/install.sh" -d "$DATA_DIR/icons"
        rm -rf "$tmp_dir"
    fi

    if [[ "${CAT_ENABLED[windows]}" -eq 1 && "$(check_component_status WillowLight)" == "EKSİK" ]]; then
        local tmp_dir
        tmp_dir="$(mktemp -d)"
        echo "[İNDİRİLİYOR] https://github.com/doncsugar/willow-theme.git (WillowLight Aurorae)"
        if git clone --depth 1 https://github.com/doncsugar/willow-theme.git "$tmp_dir/willow-theme"; then
            mkdir -p "$DATA_DIR/aurorae/themes"
            cp -r "$tmp_dir/willow-theme/aurorae-themes/WillowLight" "$DATA_DIR/aurorae/themes/WillowLight"
            echo "[TAMAM] WillowLight pencere dekorasyonu kuruldu."
        else
            echo "[UYARI] WillowLight pencere dekorasyonu indirilemedi." >&2
        fi
        rm -rf "$tmp_dir"
    fi
}

# --- ADIM D: Zaman Damgalı Yedekleme ---
create_backup() {
    local ts
    ts="$(date +%Y%m%d-%H%M%S)"
    local bdir="$BACKUP_ROOT/$ts"

    if [[ "$DRY_RUN" == true ]]; then
        echo "[DRY-RUN] Yedek oluşturulacak konum: $bdir"
        return 0
    fi

    mkdir -p "$bdir/config"
    local files=(kdeglobals plasmarc plasmashellrc kwinrc breezerc kscreenlockerrc kcminputrc plasma-org.kde.plasma.desktop-appletsrc gtk-3.0/settings.ini gtk-4.0/settings.ini)
    : > "$bdir/manifest.txt"
    for f in "${files[@]}"; do
        if [[ -f "$CONFIG_DIR/$f" ]]; then
            mkdir -p "$bdir/config/$(dirname "$f")"
            cp -a "$CONFIG_DIR/$f" "$bdir/config/$f"
            echo "$f" >> "$bdir/manifest.txt"
        fi
    done
    echo "[TAMAM] Mevcut yapılandırma yedeklendi: $bdir"
}

# --- ADIM E: Şablon Uygulama, Panel Şekillendirme ve Canlı Yenileme ---
apply_panel_shape() {
    local preset_dir="$CONFIG_DIR/panel-colorizer/presets/FluentFrost"
    local settings_file="$SCRIPT_DIR/templates/panel-colorizer/FluentFrost/settings.json"
    local overrides_file="$SCRIPT_DIR/templates/panel-colorizer/FluentFrost/overrides.json"
    if [[ -f "$settings_file" ]]; then
        mkdir -p "$preset_dir"
        cp "$settings_file" "$preset_dir/settings.json"
    fi

    print_panel_notice

    if [[ -z "$QDBUS_BIN" ]]; then
        echo "[UYARI] qdbus6/qdbus bulunamadı; mevcut panel canlı olarak şekillendirilemedi." >&2
        return 0
    fi

    # 1. Hafif (~1.5 KB) JS betiği ile paneli FluentFrost düzenine geçir (Linux MAX_ARG_STRLEN sınırına takılmaz)
    local js_script
    js_script="$(python3 - "$SCRIPT_DIR/templates/shape-panel.js.tpl" "$preset_dir" <<'PYEOF'
import json, sys
tpl_path, preset_dir = sys.argv[1:3]
tpl = open(tpl_path, "r", encoding="utf-8").read()
sys.stdout.write(tpl.replace("__PRESET_DIR_JSON__", json.dumps(preset_dir)))
PYEOF
)"

    if ! "$QDBUS_BIN" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$js_script"; then
        echo "[UYARI] PlasmaShell D-Bus çağrısı başarısız oldu (aktif grafik oturumu gerekir)." >&2
        return 0
    fi

    echo "[TAMAM] Panel FluentFrost dizilimine ve geometrisine geçirildi (görev yöneticisi kısayolları korundu)."

    # 2. Büyük Panel Colorizer JSON ayarlarını (globalSettings + configurationOverrides) doğrudan appletsrc içine yaz ve PlasmaShell'i yenile
    local appletsrc="$CONFIG_DIR/plasma-org.kde.plasma.desktop-appletsrc"
    if [[ -f "$appletsrc" && -f "$settings_file" && -f "$overrides_file" ]]; then
        echo "[BİLGİ] Panel Colorizer (FluentFrost) cam ada ayarları uygulanıyor..."
        local used_systemd=false
        if command -v systemctl >/dev/null 2>&1 && systemctl --user is-active --quiet plasma-plasmashell.service 2>/dev/null; then
            used_systemd=true
            systemctl --user stop plasma-plasmashell.service || true
        elif command -v kquitapp6 >/dev/null 2>&1; then
            kquitapp6 plasmashell >/dev/null 2>&1 || true
        fi
        sleep 1

        python3 - "$appletsrc" "$preset_dir" "$settings_file" "$overrides_file" <<'PYEOF'
import json, re, sys

appletsrc_path, preset_dir, settings_path, overrides_path = sys.argv[1:5]
preset_data = json.load(open(settings_path, "r", encoding="utf-8"))
global_settings = preset_data.get("globalSettings", preset_data)
global_overrides = json.load(open(overrides_path, "r", encoding="utf-8"))
lines = open(appletsrc_path, "r", encoding="utf-8").read().splitlines()

# 1. luisbocanegra.panel.colorizer eklentisinin containment ve applet ID'sini bul
target_prefix = None
target_containment = None
cur_header = None
containment_widgets = {}  # containment_id -> list of (applet_id_int, plugin_name)

applet_re = re.compile(r"^\[Containments\]\[(\d+)\]\[Applets\]\[(\d+)\]$")
for line in lines:
    s = line.strip()
    if s.startswith("[") and s.endswith("]"):
        cur_header = s
    elif cur_header and s.startswith("plugin="):
        m = applet_re.match(cur_header)
        if m:
            cid, aid = m.group(1), int(m.group(2))
            pname = s.split("=", 1)[1]
            containment_widgets.setdefault(cid, []).append((aid, pname))
            if pname == "luisbocanegra.panel.colorizer":
                target_prefix = cur_header
                target_containment = cid

if not target_prefix or not target_containment:
    print("[UYARI] appletsrc içinde luisbocanegra.panel.colorizer bulunamadı.", file=sys.stderr)
    sys.exit(0)

# 2. Hedef paneldeki gerçek widget ID'leriyle preset ve global override eşleştirmelerini dinamik oluştur
panel_widgets = containment_widgets.get(target_containment, [])

# Preset Override 1 -> yeni paneldeki org.kde.plasma.icontasks ID'sine bağla
preset_co = global_settings.setdefault("configurationOverrides", {})
preset_co["associations"] = [
    {"id": aid, "name": pname, "presets": ["Preset Override 1"]}
    for aid, pname in panel_widgets
    if pname == "org.kde.plasma.icontasks"
]

# Global Overrides -> yeni paneldeki aktif widget ID'lerine bağla
global_map = {
    "org.kde.plasma.icontasks": ["Global Override 1"],
    "org.kde.plasma.kickoff": ["Global Override 1"],
    "org.kde.plasma.panelspacer": ["Global Override 1"],
    "zayron.simple.separator": ["Global Override 1"],
    "org.kde.plasma.systemtray": ["Sistem Tepsisi"],
    "org.kde.plasma.digitalclock": ["saat"],
}
global_overrides["associations"] = [
    {"id": aid, "name": pname, "presets": global_map[pname]}
    for aid, pname in panel_widgets
    if pname in global_map
]

# Güncel ID'lerle preset dosyasını da kaydet (manuel yüklemelerde de birebir tutsun)
if "globalSettings" in preset_data:
    preset_data["globalSettings"] = global_settings
    open(f"{preset_dir}/settings.json", "w", encoding="utf-8").write(json.dumps(preset_data, indent=2))

gen_header = f"{target_prefix}[Configuration][General]"
new_kv = {
    "configurationOverrides": json.dumps(global_overrides, separators=(",", ":")),
    "globalSettings": json.dumps(global_settings, separators=(",", ":")),
    "hideWidget": "true",
    "isEnabled": "true",
    "islandSeparatorWidget": "zayron.simple.separator",
    "islandsEnabled": "true",
    "lastPreset": preset_dir,
}

out = []
in_gen = False
found_gen = False
written_keys = set()

for line in lines:
    s = line.strip()
    if s.startswith("[") and s.endswith("]"):
        if in_gen:
            for k, v in new_kv.items():
                if k not in written_keys:
                    out.append(f"{k}={v}")
            in_gen = False
        if s == gen_header:
            in_gen = True
            found_gen = True
            written_keys = set()
        out.append(line)
    elif in_gen and "=" in line:
        k = line.split("=", 1)[0]
        if k in new_kv:
            out.append(f"{k}={new_kv[k]}")
            written_keys.add(k)
        else:
            out.append(line)
    else:
        out.append(line)

if in_gen:
    for k, v in new_kv.items():
        if k not in written_keys:
            out.append(f"{k}={v}")

if not found_gen:
    out.append("")
    out.append(gen_header)
    for k, v in new_kv.items():
        out.append(f"{k}={v}")

open(appletsrc_path, "w", encoding="utf-8").write("\n".join(out) + "\n")
print(f"[TAMAM] Panel Colorizer FluentFrost preset + global override ({len(global_overrides['associations'])} widget) doğrudan uygulandı.")
PYEOF

        if [[ "$used_systemd" == true ]]; then
            systemctl --user start plasma-plasmashell.service || true
        elif command -v kstart >/dev/null 2>&1; then
            nohup kstart plasmashell >/dev/null 2>&1 &
        else
            nohup plasmashell >/dev/null 2>&1 &
        fi
    fi
}

apply_templates() {
    if [[ "$DRY_RUN" == true ]]; then
        echo "[DRY-RUN] Seçili kategorilerin şablonları uygulanacak ve panel/KWin canlı olarak yenilenecektir (değişiklik yapılmadı)."
        if [[ "${CAT_ENABLED[panel]}" -eq 1 ]]; then
            print_panel_notice
        fi
        return 0
    fi

    if [[ -z "$KWRITECONFIG" ]]; then
        echo "[UYARI] kwriteconfig6/5 bulunamadı; KDE yapılandırma yazımı atlandı."
        return 0
    fi

    if [[ "${CAT_ENABLED[theme]}" -eq 1 ]]; then
        "$KWRITECONFIG" --file kdeglobals --group General --key ColorScheme BreezeLight
        "$KWRITECONFIG" --file kdeglobals --group KDE --key AnimationDurationFactor 0.7071067811865475
        "$KWRITECONFIG" --file kdeglobals --group KDE --key widgetStyle Breeze
        if command -v plasma-apply-colorscheme >/dev/null 2>&1; then
            plasma-apply-colorscheme BreezeLight >/dev/null 2>&1 || true
        fi
    fi

    if [[ "${CAT_ENABLED[icons]}" -eq 1 ]]; then
        "$KWRITECONFIG" --file kdeglobals --group Icons --key Theme Win11
        "$KWRITECONFIG" --file kcminputrc --group Mouse --key cursorTheme breeze_cursors
        if command -v plasma-apply-cursortheme >/dev/null 2>&1; then
            plasma-apply-cursortheme breeze_cursors >/dev/null 2>&1 || true
        fi
    fi

    if [[ "${CAT_ENABLED[sounds]}" -eq 1 ]]; then
        "$KWRITECONFIG" --file kdeglobals --group Sounds --key Theme modern-minimal-ui-sounds-v1.2
    fi

    if [[ "${CAT_ENABLED[windows]}" -eq 1 ]]; then
        if [[ -d "$DATA_DIR/aurorae/themes/WillowLight" || -d "/usr/share/aurorae/themes/WillowLight" ]]; then
            "$KWRITECONFIG" --file kwinrc --group org.kde.kdecoration2 --key library org.kde.kwin.aurorae.v2
            "$KWRITECONFIG" --file kwinrc --group org.kde.kdecoration2 --key theme __aurorae__svg__WillowLight
            echo "[TAMAM] Pencere dekorasyonu (WillowLight Aurorae) yapılandırıldı."
        else
            "$KWRITECONFIG" --file kwinrc --group org.kde.kdecoration2 --key library org.kde.breeze
            "$KWRITECONFIG" --file kwinrc --group org.kde.kdecoration2 --key theme Breeze
            echo "[TAMAM] Pencere dekorasyonu (Breeze fallback) yapılandırıldı."
        fi
        "$KWRITECONFIG" --file breezerc --group Style --key MenuItemDrawStrongFocus false
        "$KWRITECONFIG" --file breezerc --group Style --key WindowDragMode WD_FULL
        "$KWRITECONFIG" --file breezerc --group Windeco --key ButtonSize ButtonLarge
    fi

    if [[ "${CAT_ENABLED[kwin]}" -eq 1 && "$PLASMA_MAJOR" == "6" ]]; then
        "$KWRITECONFIG" --file kwinrc --group Plugins --key blurEnabled true
        "$KWRITECONFIG" --file kwinrc --group Plugins --key magiclampEnabled true
        "$KWRITECONFIG" --file kwinrc --group Plugins --key squashEnabled false
        "$KWRITECONFIG" --file kwinrc --group Plugins --key translucencyEnabled true
        "$KWRITECONFIG" --file kwinrc --group Plugins --key wobblywindowsEnabled true
    fi

    if [[ "${CAT_ENABLED[fonts]}" -eq 1 ]]; then
        mkdir -p "$CONFIG_DIR/gtk-3.0" "$CONFIG_DIR/gtk-4.0"
        cp "$SCRIPT_DIR/templates/gtk-settings.ini.tpl" "$CONFIG_DIR/gtk-3.0/settings.ini"
        cp "$SCRIPT_DIR/templates/gtk-settings.ini.tpl" "$CONFIG_DIR/gtk-4.0/settings.ini"
    fi

    if [[ "${CAT_ENABLED[wallpaper]}" -eq 1 && -f "$SCRIPT_DIR/assets/wallpapers/fluentfrost-wallpaper.jpg" ]]; then
        mkdir -p "$DATA_DIR/wallpapers"
        cp "$SCRIPT_DIR/assets/wallpapers/fluentfrost-wallpaper.jpg" "$DATA_DIR/wallpapers/fluentfrost-wallpaper.jpg"
        "$KWRITECONFIG" --file kscreenlockerrc --group Greeter --group Wallpaper --group org.kde.image --group General --key Image "$DATA_DIR/wallpapers/fluentfrost-wallpaper.jpg"
        if command -v plasma-apply-wallpaperimage >/dev/null 2>&1; then
            plasma-apply-wallpaperimage "$DATA_DIR/wallpapers/fluentfrost-wallpaper.jpg" >/dev/null 2>&1 || true
        fi
    fi

    if [[ "${CAT_ENABLED[panel]}" -eq 1 ]]; then
        apply_panel_shape
    fi

    # KWin ve Plasma önbelleklerini canlı yenile
    if [[ -n "$QDBUS_BIN" && ( "${CAT_ENABLED[windows]}" -eq 1 || "${CAT_ENABLED[kwin]}" -eq 1 ) ]]; then
        "$QDBUS_BIN" org.kde.KWin /KWin reconfigure >/dev/null 2>&1 && echo "[TAMAM] KWin pencere dekorasyonu ve efektleri canlı yenilendi." || true
    fi

    if command -v kbuildsycoca6 >/dev/null 2>&1; then
        kbuildsycoca6 --noincremental >/dev/null 2>&1 || true
    fi

    echo ""
    echo "[TAMAM] KDE-FluentFrost kurulumu tamamlandı."
    echo "[BİLGİ] Panel Colorizer preset konumu: $CONFIG_DIR/panel-colorizer/presets/FluentFrost"
    echo "[BİLGİ] Geri almak için: ./restore.sh veya ./install.sh --rollback"
}

main() {
    detect_system
    echo "================ HEDEF SİSTEM DENETİM ÖZETİ ================"
    echo " Paket          : KDE-FluentFrost (v1.0.0)"
    echo " Dağıtım        : $DISTRO"
    echo " Paket Yöneticisi: $PKG_MGR"
    echo " Plasma Sürümü  : Plasma ${PLASMA_MAJOR} (Hedef: Plasma 6)"
    echo " Oturum Tipi    : $SESSION_TYPE"
    echo " D-Bus Aracı    : ${QDBUS_BIN:-bulunamadı}"
    echo " Çalışma Modu   : $( [[ "$DRY_RUN" == true ]] && echo "DRY-RUN (Salt Okunur)" || echo "ETKİLEŞİMLİ KURULUM" )"
    echo "============================================================"

    if [[ "$PLASMA_MAJOR" != "6" ]]; then
        echo "[UYARI] Bu paket KDE Plasma 6 için tasarlanmıştır. Uyumsuz KWin/Plasma 6 ayarları atlanacaktır."
    fi

    if [[ "$DRY_RUN" == true ]]; then
        for cid in "${CAT_ORDER[@]}"; do
            print_category_details "$cid"
        done
        confirm_and_install_deps
        create_backup
        apply_templates
        exit 0
    fi

    interactive_menu
    confirm_and_install_deps
    create_backup
    apply_templates
}

main
