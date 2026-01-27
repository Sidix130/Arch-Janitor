#!/bin/bash
# Script de vérification de la configuration backup/snapshot
# Usage: ./verify-backup-system.sh

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo "=========================================="
echo "  Vérification du Système de Résilience"
echo "=========================================="
echo ""

# Fonction de vérification
check() {
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✓${NC} $1"
        return 0
    else
        echo -e "${RED}✗${NC} $1"
        return 1
    fi
}

warn() {
    echo -e "${YELLOW}⚠${NC} $1"
}

# 1. Vérifier Btrfs
echo "=== Couche 3: Système (Btrfs + Snapper) ==="
echo ""

echo -n "Filesystem Btrfs: "
mount | grep -q "type btrfs"
check "Btrfs détecté"

echo -n "Sous-volume par défaut: "
DEFAULT_SUBVOL=$(sudo btrfs subvolume get-default / 2>/dev/null | grep -o "ID [0-9]*" | awk '{print $2}')
if [ "$DEFAULT_SUBVOL" = "256" ]; then
    check "Sous-volume @ (ID 256) configuré"
elif [ "$DEFAULT_SUBVOL" = "5" ]; then
    warn "Sous-volume par défaut = FS_TREE (ID 5) - rollback snapper ne fonctionnera pas"
    echo "   → Correction: sudo btrfs subvolume set-default 256 /"
else
    warn "Sous-volume par défaut inattendu: ID $DEFAULT_SUBVOL"
fi

echo -n "Snapper installé: "
which snapper > /dev/null 2>&1
check "snapper trouvé"

echo -n "Configuration snapper 'root': "
sudo snapper -c root list > /dev/null 2>&1
check "Config 'root' existe"

echo ""
echo -n "Nombre de snapshots: "
SNAPSHOT_COUNT=$(sudo snapper -c root list | tail -n +3 | wc -l)
echo "$SNAPSHOT_COUNT snapshots"

echo ""
echo "Timers snapper:"
systemctl is-active --quiet snapper-timeline.timer
check "  snapper-timeline.timer actif"

systemctl is-active --quiet snapper-cleanup.timer
check "  snapper-cleanup.timer actif"

echo ""
echo "=== Intégration GRUB ==="
echo ""

echo -n "grub-btrfs installé: "
pacman -Q grub-btrfs > /dev/null 2>&1
check "grub-btrfs trouvé"

echo -n "grub-btrfsd (daemon): "
systemctl is-active --quiet grub-btrfsd.service
if check "grub-btrfsd.service actif"; then
    systemctl is-enabled --quiet grub-btrfsd.service
    check "  grub-btrfsd.service enabled"
fi

echo -n "inotify-tools installé: "
which inotifywait > /dev/null 2>&1
check "inotify-tools trouvé"

echo -n "GRUB_CFG configuré: "
GRUB_CFG=$(sudo snapper -c root get-config | grep GRUB_CFG | awk '{print $3}')
if [ -n "$GRUB_CFG" ]; then
    check "GRUB_CFG = $GRUB_CFG"
else
    warn "GRUB_CFG non configuré"
    echo "   → Correction: sudo snapper -c root set-config 'GRUB_CFG=/boot/grub/grub.cfg'"
fi

echo -n "Snapshots dans GRUB: "
if [ -f /boot/grub/grub-btrfs.cfg ]; then
    GRUB_SNAP_COUNT=$(grep -c "^submenu.*snapshot" /boot/grub/grub-btrfs.cfg 2>/dev/null || echo "0")
    MENU_COUNT=$(grep -c "^menuentry" /boot/grub/grub-btrfs.cfg 2>/dev/null || echo "0")
    if [ "$GRUB_SNAP_COUNT" -gt 0 ]; then
        check "$GRUB_SNAP_COUNT snapshots avec $MENU_COUNT entrées de boot"
        FILE_SIZE=$(du -h /boot/grub/grub-btrfs.cfg | cut -f1)
        echo "  Fichier: /boot/grub/grub-btrfs.cfg ($FILE_SIZE)"
    else
        warn "Fichier grub-btrfs.cfg existe mais est vide"
    fi
else
    warn "Fichier grub-btrfs.cfg non trouvé"
    echo "   → Correction: sudo grub-mkconfig -o /boot/grub/grub.cfg"
fi

# Vérifier grub-btrfs.path (ancien système)
echo -n "grub-btrfs.path (ancien): "
if systemctl is-enabled --quiet grub-btrfs.path 2>/dev/null; then
    warn "grub-btrfs.path est enabled (conflit avec grub-btrfsd)"
    echo "   → Correction: sudo systemctl disable grub-btrfs.path"
    echo "                  sudo systemctl mask grub-btrfs.service"
else
    check "grub-btrfs.path désactivé (bon)"
fi

echo ""
echo "=== snap-pac (Snapshots auto pacman) ==="
echo ""

echo -n "snap-pac installé: "
pacman -Q snap-pac > /dev/null 2>&1
check "snap-pac trouvé"

echo -n "Hooks pacman: "
HOOK_COUNT=$(ls /usr/share/libalpm/hooks/ 2>/dev/null | grep -c snap-pac)
if [ "$HOOK_COUNT" -gt 0 ]; then
    check "$HOOK_COUNT hooks snap-pac trouvés"
    ls /usr/share/libalpm/hooks/snap-pac* | sed 's/^/   - /'
else
    warn "Aucun hook snap-pac trouvé"
fi

echo ""
echo "=== Couche 2: Configuration (Git) ==="
echo ""

echo -n "Dépôt dotfiles: "
if [ -d "$HOME/dotfiles/.git" ]; then
    check "~/dotfiles/ est un dépôt Git"
    echo -n "  Derniers commits: "
    cd ~/dotfiles
    COMMIT_COUNT=$(git rev-list --count HEAD 2>/dev/null)
    echo "$COMMIT_COUNT commits"
    
    echo -n "  Remote configuré: "
    REMOTE=$(git remote -v 2>/dev/null | head -1 | awk '{print $2}')
    if [ -n "$REMOTE" ]; then
        echo "$REMOTE"
    else
        warn "Pas de remote Git configuré"
    fi
else
    warn "~/dotfiles/ n'est pas un dépôt Git"
    echo "   → Voir guide Couche 2 dans l'artifact"
fi

echo ""
echo "=== Couche 1: Données (Backup Externe) ==="
echo ""

echo -n "btrbk installé: "
if which btrbk > /dev/null 2>&1; then
    check "btrbk trouvé"
    
    echo -n "Configuration btrbk: "
    if [ -f /etc/btrbk/btrbk.conf ]; then
        check "/etc/btrbk/btrbk.conf existe"
    else
        warn "/etc/btrbk/btrbk.conf non trouvé"
    fi
else
    warn "btrbk non installé"
    echo "   → Installation: sudo pacman -S btrbk"
fi

echo -n "Backup externe monté: "
if mount | grep -q "/mnt/backup"; then
    BACKUP_DEV=$(mount | grep "/mnt/backup" | awk '{print $1}')
    check "$BACKUP_DEV monté sur /mnt/backup"
else
    warn "Aucun backup externe monté"
fi

echo ""
echo "=========================================="
echo "  Résumé"
echo "=========================================="
echo ""

# Compter les problèmes
ISSUES=0

# Vérifications critiques
sudo btrfs subvolume get-default / 2>/dev/null | grep -q "ID 256" || ((ISSUES++))
systemctl is-active --quiet snapper-timeline.timer || ((ISSUES++))
systemctl is-active --quiet grub-btrfsd.service || ((ISSUES++))
pacman -Q snap-pac > /dev/null 2>&1 || ((ISSUES++))

if [ $ISSUES -eq 0 ]; then
    echo -e "${GREEN}✓ Système de base correctement configuré${NC}"
    echo ""
    echo "Recommandations:"
    echo "  1. Configurer Git pour vos dotfiles (Couche 2)"
    echo "  2. Installer et configurer btrbk (Couche 1)"
    echo "  3. Tester un rollback via GRUB"
else
    echo -e "${RED}✗ $ISSUES problème(s) détecté(s)${NC}"
    echo ""
    echo "Suivez les corrections suggérées ci-dessus."
fi

echo ""
echo "=== Commandes utiles ==="
echo "sudo snapper list                    # Voir les snapshots"
echo "sudo snapper create -d 'Description' # Créer un snapshot manuel"
echo "sudo grub-mkconfig -o /boot/grub/grub.cfg  # Regénérer GRUB"
echo "systemctl status grub-btrfsd         # Vérifier le daemon GRUB"
echo "ls -lh /boot/grub/grub-btrfs.cfg     # Voir le fichier de snapshots GRUB"
echo "grep -c menuentry /boot/grub/grub-btrfs.cfg  # Compter les entrées"
