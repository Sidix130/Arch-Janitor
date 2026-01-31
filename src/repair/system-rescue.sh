#!/usr/bin/env bash
# system-rescue.sh - Réparation automatique pour Arch Linux avec BTRFS et systemd-boot
# Usage: sudo ./system-rescue.sh [--chroot] [--diagnostic]

set -euo pipefail

# === CONFIGURATION ===
readonly SCRIPT_NAME="System Rescue"
readonly VERSION="1.0"
readonly LOG_FILE="/tmp/system-rescue-$(date +%Y%m%d_%H%M%S).log"

# === COULEURS ===
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# === FONCTIONS ===
log() {
    echo -e "${BLUE}[$(date '+%H:%M:%S')]${NC} $1"
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" >> "$LOG_FILE"
}

success() {
    echo -e "${GREEN}✓${NC} $1"
    echo "✓ $1" >> "$LOG_FILE"
}

warning() {
    echo -e "${YELLOW}⚠${NC} $1"
    echo "⚠ $1" >> "$LOG_FILE"
}

error() {
    echo -e "${RED}✗${NC} $1"
    echo "✗ $1" >> "$LOG_FILE"
}

check_root() {
    if [[ $EUID -ne 0 ]]; then
        error "Ce script nécessite les privilèges root."
        exit 1
    fi
}

# === DIAGNOSTIC ===
diagnostic() {
    log "Exécution du diagnostic système..."

    # 1. Vérifier le système de fichiers
    if mount | grep -q "on / type btrfs"; then
        success "Système de fichiers: BTRFS détecté"
        local root_fs="btrfs"
    else
        warning "Système de fichiers: Non-BTRFS détecté"
        local root_fs="other"
    fi

    # 2. Vérifier le swap
    echo -e "\n--- ÉTAT DU SWAP ---"
    if swapon --show | grep -q swapfile; then
        success "Swapfile présent"
    else
        warning "Swapfile non actif"
    fi

    # 3. Vérifier le bootloader
    echo -e "\n--- BOOTLOADER ---"
    if command -v bootctl &>/dev/null && bootctl status &>/dev/null; then
        success "systemd-boot détecté"
    elif [[ -f /boot/grub/grub.cfg ]]; then
        warning "GRUB détecté"
    else
        error "Aucun bootloader détecté"
    fi

    # 4. Vérifier fstab
    echo -e "\n--- FSTAB ---"
    if grep -q "swapfile" /etc/fstab; then
        success "Swapfile configuré dans fstab"
    else
        warning "Swapfile non configuré dans fstab"
    fi

    # 5. Vérifier les services défaillants
    echo -e "\n--- SERVICES ---"
    local failed_services=$(systemctl --failed --no-legend | wc -l)
    if [[ $failed_services -eq 0 ]]; then
        success "Aucun service en échec"
    else
        warning "$failed_services service(s) en échec"
        systemctl --failed
    fi

    # 6. Vérifier les erreurs de démarrage
    echo -e "\n--- JOURNAL ---"
    local boot_errors=$(journalctl -xb -p err | grep -c "Failed to mount")
    if [[ $boot_errors -eq 0 ]]; then
        success "Aucune erreur de montage récente"
    else
        warning "$boot_errors erreur(s) de montage détectée(s)"
        journalctl -xb -p err | grep "Failed to mount" | tail -5
    fi
}

# === RÉPARATION SWAP BTRFS ===
repair_btrfs_swap() {
    log "Réparation du swapfile BTRFS..."

    # Désactiver le swap
    swapoff -a 2>/dev/null || true

    # Vérifier si swapfile existe
    if [[ ! -f /swapfile ]]; then
        warning "Création du swapfile (4G)..."
        fallocate -l 4G /swapfile
    fi

    # Appliquer les attributs BTRFS
    log "Application des attributs BTRFS..."
    chattr +C /swapfile 2>/dev/null || warning "Impossible de modifier les attributs"
    btrfs property set /swapfile compression none 2>/dev/null || warning "Impossible de désactiver la compression"
    chmod 600 /swapfile

    # Recréer le swap
    log "Création du système swap..."
    mkswap -f /swapfile

    # Activer le swap
    if swapon /swapfile; then
        success "Swapfile activé avec succès"
    else
        error "Échec de l'activation du swap"
        return 1
    fi

    # Mettre à jour fstab
    if grep -q "^/swapfile" /etc/fstab; then
        sed -i '/^\/swapfile/d' /etc/fstab
    fi
    echo "/swapfile none swap defaults,noatime,nofail 0 0" >> /etc/fstab
    success "fstab mis à jour"
}

# === RÉPARATION BOOTLOADER ===
repair_bootloader() {
    log "Réparation du bootloader..."

    # Détecter le bootloader actuel
    if command -v bootctl &>/dev/null; then
        log "Installation/configuration de systemd-boot..."

        # Installer systemd-boot
        bootctl install --graceful 2>/dev/null || {
            error "Échec de l'installation de systemd-boot"
            return 1
        }

        # Créer la configuration
        mkdir -p /boot/efi/loader/entries
        cat > /boot/efi/loader/loader.conf << 'EOF'
default arch.conf
timeout 5
console-mode keep
editor no
EOF

        # Trouver le noyau
        local kernel=$(ls /boot/vmlinuz-* 2>/dev/null | head -1)
        local initrd=$(ls /boot/initramfs-*.img 2>/dev/null | head -1)

        if [[ -n "$kernel" && -n "$initrd" ]]; then
            local kernel_name=$(basename "$kernel" | sed 's/vmlinuz-//')

            cat > /boot/efi/loader/entries/arch.conf << EOF
title   Arch Linux ($kernel_name)
linux   /vmlinuz-$kernel_name
initrd  /initramfs-$kernel_name.img
options root=$(findmnt / -o UUID -n) rw quiet
EOF

            # Copier les fichiers vers l'EFI
            cp "$kernel" /boot/efi/
            cp "$initrd" /boot/efi/

            success "systemd-boot configuré avec noyau: $kernel_name"
        else
            warning "Fichiers de noyau non trouvés, configuration minimale"
        fi
    else
        warning "bootctl non disponible, vérifiez GRUB manuellement"
    fi
}

# === RÉPARATION FSTAB ===
repair_fstab() {
    log "Nettoyage du fstab..."

    # Créer une sauvegarde
    cp /etc/fstab /etc/fstab.backup.$(date +%Y%m%d_%H%M%S)

    # Simplifier les options de montage
    sed -i 's|,fmask=0022,dmask=0022,codepage=437,iocharset=iso8859-1,shortname=mixed,utf8,errors=remount-ro||g' /etc/fstab
    sed -i 's|,errors=remount-ro||g' /etc/fstab

    # Remplacer les options complexes par defaults
    sed -i 's|rw,noatime.*subvol=|defaults,noatime,subvol=|g' /etc/fstab

    success "fstab simplifié"
}

# === RÉPARATION COMPLÈTE ===
full_repair() {
    log "Début de la réparation complète..."

    # 1. Diagnostic initial
    diagnostic

    # 2. Réparer le swap si BTRFS
    if mount | grep -q "on / type btrfs"; then
        repair_btrfs_swap
    else
        warning "Système non-BTRFS, réparation swap standard..."
        swapoff -a 2>/dev/null || true
        swapon -a
    fi

    # 3. Réparer le bootloader
    repair_bootloader

    # 4. Réparer fstab
    repair_fstab

    # 5. Reconstruire initramfs
    log "Reconstruction de l'initramfs..."
    if command -v mkinitcpio &>/dev/null; then
        mkinitcpio -P && success "initramfs reconstruit" || warning "Échec de reconstruction initramfs"
    fi

    # 6. Diagnostic final
    echo -e "\n${GREEN}=== DIAGNOSTIC FINAL ===${NC}"
    diagnostic

    log "Réparation terminée. Logs: $LOG_FILE"
    echo -e "${GREEN}✓ Système réparé avec succès${NC}"
}

# === USAGE ===
show_help() {
    cat << EOF
$SCRIPT_NAME v$VERSION - Réparation système Arch Linux

Usage: $0 [OPTIONS]

Options:
  --diagnostic    Exécuter uniquement le diagnostic
  --repair-swap   Réparer uniquement le swap
  --repair-boot   Réparer uniquement le bootloader
  --repair-fstab  Réparer uniquement fstab
  --full          Réparation complète (défaut)
  --help          Afficher cette aide

Exemples:
  sudo $0 --diagnostic
  sudo $0 --full
  sudo $0 --repair-swap

Note: Exécuter depuis un live USB avec chroot pour réparer un système non-démarrable.
EOF
}

# === MAIN ===
main() {
    check_root

    echo -e "${BLUE}=== $SCRIPT_NAME v$VERSION ===${NC}"
    log "Démarrage de la réparation. Logs: $LOG_FILE"

    # Gestion des arguments
    if [[ $# -eq 0 ]]; then
        full_repair
    else
        case "$1" in
            --diagnostic)
                diagnostic
                ;;
            --repair-swap)
                repair_btrfs_swap
                ;;
            --repair-boot)
                repair_bootloader
                ;;
            --repair-fstab)
                repair_fstab
                ;;
            --full)
                full_repair
                ;;
            --help|-h)
                show_help
                ;;
            *)
                error "Option invalide: $1"
                show_help
                exit 1
                ;;
        esac
    fi
}

# === EXÉCUTION ===
main "$@"
