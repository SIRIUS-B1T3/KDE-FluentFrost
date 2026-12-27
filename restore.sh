#!/usr/bin/env bash
# KDE-FluentFrost — Yedekten Geri Alma Aracı (Rollback)
# Lisans: GPL-3.0-only (bkz. LICENSE)

set -euo pipefail

BACKUP_ROOT="${XDG_DATA_HOME:-$HOME/.local/share}/rice-backups"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"

if [[ ! -d "$BACKUP_ROOT" ]]; then
    echo "[HATA] Yedek dizini bulunamadı: $BACKUP_ROOT" >&2
    exit 1
fi

mapfile -t BACKUPS < <(find "$BACKUP_ROOT" -mindepth 1 -maxdepth 1 -type d | sort -r)

if [[ "${#BACKUPS[@]}" -eq 0 ]]; then
    echo "[HATA] Geri yüklenecek yedek bulunamadı." >&2
    exit 1
fi

echo "Mevcut Yedekler:"
for i in "${!BACKUPS[@]}"; do
    printf " %d) %s\n" "$((i + 1))" "$(basename "${BACKUPS[$i]}")"
done

read -r -p "Geri yüklenecek yedek numarası [1]: " sel
sel="${sel:-1}"

if ! [[ "$sel" =~ ^[0-9]+$ ]] || (( sel < 1 || sel > ${#BACKUPS[@]} )); then
    echo "[HATA] Geçersiz seçim." >&2
    exit 1
fi

TARGET_BACKUP="${BACKUPS[$((sel - 1))]}"
if [[ ! -f "$TARGET_BACKUP/manifest.txt" ]]; then
    echo "[HATA] Yedek manifest dosyası eksik: $TARGET_BACKUP/manifest.txt" >&2
    exit 1
fi

read -r -p "'$(basename "$TARGET_BACKUP")' yedeğini geri yüklemek istiyor musunuz? [e/H]: " confirm
if [[ ! "$confirm" =~ ^[eEyY]$ ]]; then
    echo "Geri alma iptal edildi."
    exit 0
fi

while IFS= read -r relpath; do
    [[ -z "$relpath" ]] && continue
    if [[ -f "$TARGET_BACKUP/config/$relpath" ]]; then
        mkdir -p "$CONFIG_DIR/$(dirname "$relpath")"
        cp -a "$TARGET_BACKUP/config/$relpath" "$CONFIG_DIR/$relpath"
        echo "[GERİ YÜKLENDİ] $relpath"
    fi
done < "$TARGET_BACKUP/manifest.txt"

echo "[TAMAM] Yapılandırma geri yüklendi. Değişiklikler için Plasma oturumunu yenileyin."
