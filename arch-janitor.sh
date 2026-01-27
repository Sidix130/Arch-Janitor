#!/bin/bash
# ============================================================================
# Script de Maintenance Complet - Arch Linux avec Btrfs
# ============================================================================
# Usage: sudo ./maintenance.sh [--quick|--full|--auto|--debug|--help|--version]
# ============================================================================

set -euo pipefail

# Traps pour gestion des erreurs et interruptions
trap cleanup INT TERM
trap handle_error ERR

# Couleurs - version corrigée
RED_COLOR='\033[0;31m'
GREEN_COLOR='\033[0;32m'
YELLOW_COLOR='\033[1;33m'
BLUE_COLOR='\033[0;34m'
CYAN_COLOR='\033[0;36m'
BOLD_COLOR='\033[1m'
NC_COLOR='\033[0m' # No Color

# Configuration
LOG_FILE="/var/log/system-maintenance.log"
NOTIFICATION_USER="${SUDO_USER:-$USER}"
CONFIG_FILE="/etc/system-maintenance.conf"
USER_CONFIG_FILE="$HOME/.config/system-maintenance.conf"

# Variables de configuration par défaut
MAX_LOG_SIZE="100M"
ENABLE_NETWORK_CHECKS=true
SKIP_HEAVY_OPERATIONS=false
NOTIFICATION_ENABLED=true
BACKUP_BEFORE_MAINTENANCE=false
BTRFS_BALANCE_THRESHOLD=80
BTRFS_SCRUB_INTERVAL=30
KEEP_LAST_KERNELS=2
CACHE_MAX_AGE_DAYS=30
ENABLE_SECURITY_AUDIT=true
CHECK_SSH_LOGS=true

# Compteurs pour le rapport final
PACKAGES_UPDATED=0
SNAPSHOTS_CREATED=0
ERRORS_COUNT=0
SCRIPT_DURATION=0

# ============================================================================
# FONCTIONS D'AFFICHAGE ET D'UTILITÉ
# ============================================================================

show_banner() {
    echo -e "${BOLD_COLOR}${CYAN_COLOR}"
    cat << "EOF"
╔═══════════════════════════════════════════════════════════════╗
║                                                               ║
║         MAINTENANCE SYSTÈME - ARCH LINUX + BTRFS              ║
║                     Version 2.1.0                             ║
║                                                               ║
╚═══════════════════════════════════════════════════════════════╝
EOF
    echo -e "${NC_COLOR}"
}

show_completion_banner() {
    echo ""
    echo -e "${BOLD_COLOR}${GREEN_COLOR}"
    cat << "EOF"
╔═══════════════════════════════════════════════════════════════╗
║                  MAINTENANCE TERMINÉE                         ║
║                 Vérifiez le rapport ci-dessus                 ║
╚═══════════════════════════════════════════════════════════════╝
EOF
    echo -e "${NC_COLOR}"
}

print_header() {
    echo ""
    echo -e "${BOLD_COLOR}${BLUE_COLOR}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC_COLOR}"
    echo -e "${BOLD_COLOR}${CYAN_COLOR}  $1${NC_COLOR}"
    echo -e "${BOLD_COLOR}${BLUE_COLOR}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC_COLOR}"
    echo ""
}

print_section() {
    echo ""
    echo -e "${BOLD_COLOR}${GREEN_COLOR}▶ $1${NC_COLOR}"
    echo ""
}

print_info() {
    echo -e "  ${CYAN_COLOR}ℹ${NC_COLOR} $1"
}

print_success() {
    echo -e "  ${GREEN_COLOR}✓${NC_COLOR} $1"
}

print_warning() {
    echo -e "  ${YELLOW_COLOR}⚠${NC_COLOR} $1"
}

print_error() {
    echo -e "  ${RED_COLOR}✗${NC_COLOR} $1"
    ((ERRORS_COUNT++))
}

log_action() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" >> "$LOG_FILE"
}

# ============================================================================
# FONCTIONS DE GESTION D'ERREURS ET NETTOYAGE
# ============================================================================

cleanup() {
    echo ""
    print_warning "Interruption détectée. Nettoyage en cours..."
    
    # Restaurer le curseur si caché
    tput cnorm 2>/dev/null || true
    
    # Démonter les points de montage temporaires Btrfs s'ils existent
    if mountpoint -q /tmp/btrfs-maintenance 2>/dev/null; then
        umount /tmp/btrfs-maintenance 2>/dev/null || true
    fi
    
    log_action "Maintenance interrompue par l'utilisateur"
    
    echo ""
    print_info "Maintenance interrompue. Log: $LOG_FILE"
    echo ""
    
    exit 130
}

handle_error() {
    local exit_code=$?
    local command="$BASH_COMMAND"
    
    print_error "Erreur dans la commande: $command"
    print_error "Code de sortie: $exit_code"
    
    case $exit_code in
        1) print_warning "Erreur générale - Vérifiez les permissions" ;;
        2) print_warning "Usage incorrect - Utilisez --help" ;;
        130) print_info "Interruption par l'utilisateur (Ctrl+C)" ;;
        *) print_warning "Erreur inattendue - Consultez les logs" ;;
    esac
    
    log_action "ERREUR: $command (exit: $exit_code)"
    exit $exit_code
}

# ============================================================================
# FONCTIONS DE VALIDATION ET CONFIGURATION
# ============================================================================

show_usage() {
    cat << EOF
Usage: $0 [OPTION]

Options:
  --quick     Maintenance rapide (5 min) - Paquets seulement
  --full      Maintenance complète (20 min) - Tous les modules
  --auto      Mode automatique sans interaction (pour cron)
  --debug     Mode debug avec sortie verbose
  --help      Affiche cette aide
  --version   Affiche la version

Maintenance système pour Arch Linux avec Btrfs.
Inclut: Paquets, Btrfs, Snapshots, Sécurité, Optimisations
EOF
}

show_version() {
    echo "System Maintenance Script v2.1.0"
    echo "Compatibilité: Arch Linux avec Btrfs"
    echo "License: MIT"
}

parse_arguments() {
    case "${1:-}" in
        --quick|--full|--auto)
            MODE="$1"
            ;;
        --debug)
            MODE="--full"
            set -x
            ;;
        --help)
            show_usage
            exit 0
            ;;
        --version)
            show_version
            exit 0
            ;;
        "")
            MODE="--full"
            ;;
        *)
            print_error "Option invalide: $1"
            show_usage
            exit 1
            ;;
    esac
}

load_config() {
    if [ -f "$CONFIG_FILE" ] && [ -r "$CONFIG_FILE" ]; then
        source "$CONFIG_FILE"
        print_success "Configuration système chargée: $CONFIG_FILE"
    elif [ -f "$USER_CONFIG_FILE" ] && [ -r "$USER_CONFIG_FILE" ]; then
        source "$USER_CONFIG_FILE" 
        print_success "Configuration utilisateur chargée: $USER_CONFIG_FILE"
    else
        print_info "Utilisation de la configuration par défaut"
    fi
}

ask_confirmation() {
    if [ "$MODE" = "--auto" ]; then
        return 0
    fi
    
    local question="$1"
    local default="${2:-y}"
    
    if [ "$default" = "y" ]; then
        read -p "$(echo -e ${YELLOW_COLOR}"$question [O/n]: "${NC_COLOR})" response
        response=${response:-y}
    else
        read -p "$(echo -e ${YELLOW_COLOR}"$question [o/N]: "${NC_COLOR})" response
        response=${response:-n}
    fi
    
    [[ "$response" =~ ^[yYoO]$ ]]
}

notify_user() {
    local message="$1"
    if [ "$NOTIFICATION_ENABLED" = true ] && [ -n "$NOTIFICATION_USER" ] && [ "$NOTIFICATION_USER" != "root" ]; then
        # Notification graphique
        sudo -u "$NOTIFICATION_USER" DISPLAY=:0 notify-send "Maintenance Système" "$message" 2>/dev/null || true
    fi
    # Notification pour tous les utilisateurs (mode texte)
    wall "Maintenance Système: $message" 2>/dev/null || true
}

# ============================================================================
# VÉRIFICATIONS SYSTÈME AVANCÉES
# ============================================================================

check_requirements() {
    print_section "Vérifications préliminaires"
    
    # Vérifier root
    if [ "$EUID" -ne 0 ]; then
        print_error "Ce script doit être exécuté en tant que root"
        exit 1
    fi
    print_success "Privilèges root OK"
    
    # Vérifier Btrfs
    if ! mountpoint -q / || ! findmnt -n -o FSTYPE / | grep -q btrfs; then
        print_warning "Le système racine n'est pas sur Btrfs"
        BTRFS_ENABLED=false
    else
        BTRFS_ENABLED=true
        print_success "Système de fichiers Btrfs détecté"
    fi
    
    # Vérifier les dépendances
    check_dependencies
    
    # Créer le fichier de log si nécessaire
    touch "$LOG_FILE"
    chmod 644 "$LOG_FILE"
}

check_dependencies() {
    local required_tools=("btrfs" "pacman" "systemctl")
    local recommended_tools=("snapper" "reflector" "arch-audit" "smartctl" "paccache" "notify-send")
    local missing_required=()
    local missing_recommended=()
    
    for tool in "${required_tools[@]}"; do
        if ! command -v "$tool" &> /dev/null; then
            missing_required+=("$tool")
        fi
    done
    
    for tool in "${recommended_tools[@]}"; do
        if ! command -v "$tool" &> /dev/null; then
            missing_recommended+=("$tool")
        fi
    done
    
    if [ ${#missing_required[@]} -gt 0 ]; then
        print_error "Outils manquants requis: ${missing_required[*]}"
        exit 1
    fi
    
    if [ ${#missing_recommended[@]} -gt 0 ]; then
        print_warning "Outils recommandés manquants: ${missing_recommended[*]}"
    fi
}

check_disk_space() {
    local threshold_gb=2 # Votre seuil de 2GB
    
    # Extraire l'espace disponible en KB pour une analyse robuste
    local available_kb=$(df / | awk 'NR==2 {print $4}' 2>/dev/null || true)
    
    # Vérifier si la valeur est un nombre entier valide
    if [[ -z "$available_kb" || ! "$available_kb" =~ ^[0-9]+$ ]]; then
        print_error "Impossible de déterminer l'espace disque disponible de manière fiable."
        return 1
    fi

    # Convertir en GB avec deux décimales pour la comparaison
    local available_gb=$(echo "scale=2; $available_kb / 1024 / 1024" | bc -l)
    
    print_info "Espace disque disponible: ${available_gb}GB"
    print_info "Seuil minimum recommandé: ${threshold_gb}GB"
    
    # Comparaison numérique
    if (( $(echo "$available_gb < $threshold_gb" | bc -l) )); then
        print_error "Espace disque insuffisant: ${available_gb}GB disponibles"
        print_warning "Minimum recommandé: ${threshold_gb}GB"
        return 1
    fi
    print_success "Espace disque suffisant."
    return 0
}

check_network() {
    if [ "$ENABLE_NETWORK_CHECKS" = false ]; then
        return 0
    fi
    
    print_info "Vérification de la connectivité réseau..."
    if ping -c 1 -W 5 archlinux.org &> /dev/null; then
        print_success "Réseau disponible"
        return 0
    else
        print_warning "Pas de connectivité réseau"
        return 1
    fi
}

check_battery() {
    if [ -d /sys/class/power_supply/ ]; then
        for battery in /sys/class/power_supply/BAT*; do
            [ -e "$battery" ] || continue
            status=$(< "$battery/status")
            if [ "$status" = "Discharging" ]; then
                print_warning "Le système est sur batterie. Évitez les opérations lourdes."
                return 1
            fi
        done
    fi
    return 0
}

system_health_check() {
    print_section "Vérification de santé du système"
    
    # Charge CPU
    local load=$(awk '{print $1}' /proc/loadavg)
    local cores=$(nproc)
    if (( $(echo "$load > $cores" | bc -l) )); then
        print_warning "Charge CPU élevée: $load"
    else
        print_success "Charge CPU normale: $load"
    fi
    
    # Mémoire
    local mem_free=$(awk '/MemAvailable/ {print $2}' /proc/meminfo)
    if [ "$mem_free" -lt 524288 ]; then  # 512MB
        print_warning "Mémoire faible: $((mem_free/1024))MB disponibles"
    else
        print_success "Mémoire disponible: $((mem_free/1024))MB"
    fi
    
    # Inodes
    # Extraire l'utilisation des inodes et s'assurer que c'est un nombre valide
    local inode_usage=$(df -i / | awk 'NR==2 {print $5}' 2>/dev/null | sed 's/%//' || true)

    if [[ -z "$inode_usage" || ! "$inode_usage" =~ ^[0-9]+$ ]]; then
        print_warning "Impossible de déterminer l'utilisation des inodes de manière fiable."
        # Si nous ne pouvons pas obtenir un nombre, ne pas essayer de le comparer
        print_info "Utilisation des inodes: N/A"
    else
        # Comparaison numérique uniquement si inode_usage est valide
        if [ "$inode_usage" -gt 90 ]; then
            print_warning "Utilisation des inodes élevée: ${inode_usage}%"
        else
            print_success "Utilisation des inodes: ${inode_usage}%"
        fi
    fi
    
    # Température (si disponible)
    if command -v sensors &> /dev/null; then
        local temp=$(sensors | grep -E "Core 0|Package id 0" | head -1 | grep -oE '[0-9]+\.[0-9]+°C' | head -1)
        if [ -n "$temp" ]; then
            print_info "Température CPU: $temp"
        fi
    fi
}

# ============================================================================
# MODULE 1: GESTION DES PAQUETS AMÉLIORÉE
# ============================================================================

maintain_packages() {
    print_header "MODULE 1: GESTION DES PAQUETS"
    
    # Vérifier le réseau avant de mettre à jour
    if check_network; then
        # Mise à jour des miroirs
        if command -v reflector &> /dev/null && [ "$MODE" != "--quick" ]; then
            print_section "Optimisation des miroirs"
            print_info "Sélection des meilleurs miroirs..."
            
            cp /etc/pacman.d/mirrorlist /etc/pacman.d/mirrorlist.backup
            reflector --country France,Germany --age 12 --protocol https --sort rate --save /etc/pacman.d/mirrorlist
            print_success "Miroirs optimisés"
            log_action "Miroirs mis à jour avec reflector"
        fi
        
        # Mise à jour système
        print_section "Mise à jour du système"
        print_info "Vérification des mises à jour disponibles..."
        
        if [ "$MODE" = "--auto" ]; then
            pacman -Syu --noconfirm
        else
            pacman -Syu
        fi
        print_success "Système mis à jour"
        log_action "Mise à jour système effectuée"
        ((PACKAGES_UPDATED++))
    else
        print_warning "Pas de réseau, skip des mises à jour"
    fi
    
    # Nettoyage du cache pacman
    print_section "Nettoyage du cache pacman"
    
    if command -v paccache &> /dev/null; then
        print_info "Conservation des 3 dernières versions de chaque paquet..."
        paccache -r
        paccache -ruk0  # Supprimer les paquets désinstallés
        print_success "Cache pacman nettoyé"
        log_action "Cache pacman nettoyé (paccache)"
    else
        print_warning "paccache non installé (paquet: pacman-contrib)"
    fi
    
    # Paquets orphelins - VERSION CORRIGÉE
    remove_orphans
    
    # Nettoyage des anciens noyaux (uniquement en mode full)
    if [ "$MODE" = "--full" ]; then
        remove_old_kernels
    fi
    
    # Fichiers .pacnew et .pacsave
    print_section "Fichiers de configuration (.pacnew, .pacsave)"
    
    PAC_FILES=$(find /etc -regextype posix-extended -regex ".+\.pac(new|save)" 2>/dev/null || true)
    if [ -n "$PAC_FILES" ]; then
        echo "$PAC_FILES"
        print_warning "Fichiers .pacnew/.pacsave trouvés"
        print_info "Utilisez 'pacdiff' pour les fusionner"
        log_action "Fichiers pacnew/pacsave détectés"
    else
        print_success "Aucun fichier .pacnew/.pacsave"
    fi
}

remove_orphans() {
    print_section "Gestion des paquets orphelins"
    
    local orphans_array=()
    mapfile -t orphans_array < <(pacman -Qtdq 2>/dev/null || true)
    
    if [ ${#orphans_array[@]} -gt 0 ]; then
        printf '%s\n' "${orphans_array[@]}" | head -10
        local orphan_count=${#orphans_array[@]}
        print_warning "$orphan_count paquet(s) orphelin(s) détecté(s)"
        
        if ask_confirmation "Supprimer les paquets orphelins?" "n"; then
            # CORRECTION: utiliser le tableau pour éviter le word splitting
            pacman -Rns --noconfirm "${orphans_array[@]}"
            print_success "Paquets orphelins supprimés"
            log_action "Paquets orphelins supprimés: $orphan_count"
        fi
    else
        print_success "Aucun paquet orphelin"
    fi
}

remove_old_kernels() {
    print_section "Nettoyage des anciens noyaux"
    
    # Méthode plus fiable pour Arch Linux
    local current_kernel=$(uname -r | sed 's/-ARCH//')
    local installed_kernels=$(pacman -Q | grep -E '^linux[0-9]*-[0-9]|^linux-lts|^linux-zen|^linux-hardened' | awk '{print $1}')
    
    local removed_count=0
    for kernel in $installed_kernels; do
        local kernel_version=$(pacman -Q "$kernel" | awk '{print $2}' | sed 's/-[0-9]*//')
        if [[ ! "$current_kernel" =~ $kernel_version ]]; then
            print_info "Suppression du noyau: $kernel"
            if pacman -R --noconfirm "$kernel" 2>/dev/null; then
                ((removed_count++))
            fi
        fi
    done
    
    if [ $removed_count -gt 0 ]; then
        print_success "$removed_count ancien(s) noyau(x) supprimé(s)"
    else
        print_success "Aucun ancien noyau à supprimer"
    fi
    
    # Nettoyage des fichiers résiduels
    local old_vmlinuz=$(find /boot -name "vmlinuz-*" ! -name "*$current_kernel*" 2>/dev/null || true)
    if [ -n "$old_vmlinuz" ]; then
        print_info "Nettoyage des fichiers de boot anciens"
        rm -f $old_vmlinuz
    fi
}

# ============================================================================
# MODULE 2: GESTION BTRFS ET SNAPSHOTS AMÉLIORÉE
# ============================================================================

maintain_btrfs() {
    if [ "$BTRFS_ENABLED" = false ]; then
        print_header "MODULE 2: BTRFS (Ignoré - système non-Btrfs)"
        print_info "Ce module nécessite Btrfs sur /"
        return
    fi
    
    print_header "MODULE 2: GESTION BTRFS ET SNAPSHOTS"
    
    # Vérifier la batterie avant les opérations lourdes
    if [ "$SKIP_HEAVY_OPERATIONS" = false ] && ! check_battery; then
        if [ "$MODE" != "--auto" ]; then
            if ! ask_confirmation "Continuer malgré la batterie?"; then
                print_warning "Opérations Btrfs skipped"
                return
            fi
        else
            print_warning "Mode auto: skip des opérations Btrfs lourdes sur batterie"
            return
        fi
    fi
    
    # Balance Btrfs (seulement en mode full)
    if [ "$MODE" = "--full" ]; then
        balance_btrfs
    fi
    
    # Scrub Btrfs
    if [ "$MODE" = "--full" ]; then
        scrub_btrfs
    else
        print_info "Scrub ignoré en mode rapide (utilisez --full)"
    fi
    
    # Gestion des snapshots Snapper
    manage_snapshots_advanced
}

balance_btrfs() {
    print_section "Balance Btrfs"
    print_info "Analyse de l'utilisation du système de fichiers..."
    
    btrfs filesystem usage / | head -15
    
    # Balance si nécessaire (seuil configurable)
    local usage=$(btrfs filesystem usage / | grep "Used:" | head -1 | awk '{print $2}' | sed 's/%//' || echo "0")
    
    if ! [[ "$usage" =~ ^[0-9]+$ ]]; then
        print_warning "Impossible de déterminer l'utilisation du système de fichiers"
        usage=0
    fi
    
    if [ "$usage" -gt "$BTRFS_BALANCE_THRESHOLD" ]; then
        print_warning "Utilisation > ${BTRFS_BALANCE_THRESHOLD}%, balance recommandé"
        if ask_confirmation "Lancer un balance Btrfs? (peut être long)" "n"; then
            print_info "Balance en cours (mode filtré pour performance)..."
            btrfs balance start -dusage=50 -musage=50 / || print_warning "Balance partiellement échoué (peut être normal)"
            print_success "Balance terminé"
            log_action "Balance Btrfs effectué (usage: $usage%)"
        fi
    else
        print_success "Utilisation à ${usage}%, balance non nécessaire"
    fi
}

scrub_btrfs() {
    print_section "Vérification de l'intégrité (Scrub)"
    
    # Vérifier si un scrub n'est pas déjà en cours
    if btrfs scrub status / 2>/dev/null | grep -q "running"; then
        print_warning "Un scrub est déjà en cours"
        btrfs scrub status /
    else
        print_info "Vérification de l'intégrité des données..."
        
        if btrfs scrub start -B -q / 2>/dev/null; then
            local scrub_status=$(btrfs scrub status / | grep -E "Status:|errors" || echo "Status: completed")
            echo "  $scrub_status"
            
            # Vérifier s'il y a eu des erreurs
            if btrfs scrub status / | grep -q "errors"; then
                print_warning "Erreurs détectées pendant le scrub - Vérifiez 'btrfs scrub status /'"
                log_action "Scrub Btrfs: ERREURS DÉTECTÉES"
            else
                print_success "Scrub terminé - Aucune erreur"
                log_action "Scrub Btrfs effectué avec succès"
            fi
        else
            print_warning "Échec du scrub (peut nécessiter plus d'espace libre)"
        fi
    fi
}

manage_snapshots_advanced() {
    if ! command -v snapper &> /dev/null; then
        print_warning "Snapper non installé"
        return
    fi
    
    print_section "Gestion Avancée des Snapshots"
    
    # Analyser l'utilisation des snapshots
    local snapshot_info=$(sudo snapper -c root list 2>/dev/null | tail -n +3)
    local total_snapshots=$(echo "$snapshot_info" | wc -l)
    local pre_post_pairs=0
    
    if [ "$total_snapshots" -gt 0 ]; then
        pre_post_pairs=$(echo "$snapshot_info" | grep -c "pre.*post" || true)
    fi
    
    print_info "Statistiques snapshots:"
    echo "  Total: $total_snapshots"
    echo "  Paires pre/post: $pre_post_pairs"
    
    # Nettoyage automatique
    print_info "Nettoyage automatique des snapshots..."
    snapper cleanup timeline
    snapper cleanup number
    
    local new_count=$(snapper list | tail -n +3 | wc -l)
    local deleted=$((total_snapshots - new_count))
    
    if [ $deleted -gt 0 ]; then
        print_success "$deleted snapshot(s) nettoyé(s)"
        log_action "Snapshots nettoyés: $deleted"
    else
        print_success "Aucun snapshot à nettoyer"
    fi
    
    # Créer un snapshot manuel si demandé
    if [ "$MODE" != "--auto" ]; then
        if ask_confirmation "Créer un snapshot manuel de maintenance?" "y"; then
            local snap_num=$(snapper create -d "Maintenance $(date '+%Y-%m-%d %H:%M')" --print-number)
            print_success "Snapshot #$snap_num créé"
            log_action "Snapshot manuel créé: #$snap_num"
            ((SNAPSHOTS_CREATED++))
        fi
    fi
    
    # Vérifier GRUB
    print_info "Vérification de l'intégration GRUB..."
    if [ -f /boot/grub/grub-btrfs.cfg ]; then
        local grub_snaps=$(grep -c "^submenu.*snapshot" /boot/grub/grub-btrfs.cfg 2>/dev/null || echo "0")
        print_success "$grub_snaps snapshots disponibles au boot"
    else
        print_warning "Fichier grub-btrfs.cfg non trouvé"
    fi
}

# ============================================================================
# MODULE 3: OPTIMISATION SYSTÈME AMÉLIORÉE
# ============================================================================

maintain_system() {
    print_header "MODULE 3: OPTIMISATION SYSTÈME"
    
    # Journaux systemd
    manage_systemd_journals
    
    # Cache utilisateur
    clean_user_cache
    
    # Fichiers temporaires
    clean_temp_files
    
    # Vérifier les services en échec
    check_failed_services
    
    # Optimisation SSD (TRIM)
    if [ "$MODE" = "--full" ]; then
        optimize_ssd
    fi
    
    # Optimisations supplémentaires
    if [ "$MODE" = "--full" ]; then
        perform_system_optimizations
    fi
}

manage_systemd_journals() {
    print_section "Gestion des journaux systemd"
    
    local journal_size=$(journalctl --disk-usage | grep -oP '\d+\.\d+[GM]')
    print_info "Taille actuelle des journaux: $journal_size"
    
    if ask_confirmation "Limiter les journaux à $MAX_LOG_SIZE?" "y"; then
        journalctl --vacuum-size="$MAX_LOG_SIZE"
        local new_size=$(journalctl --disk-usage | grep -oP '\d+\.\d+[GM]')
        print_success "Journaux réduits à $new_size"
        log_action "Journaux nettoyés: $journal_size -> $new_size"
    fi
}

clean_user_cache() {
    print_section "Nettoyage des caches utilisateur"
    
    if [ -n "$NOTIFICATION_USER" ] && [ "$NOTIFICATION_USER" != "root" ]; then
        local user_cache="/home/$NOTIFICATION_USER/.cache"
        if [ -d "$user_cache" ]; then
            local cache_size=$(du -sh "$user_cache" 2>/dev/null | cut -f1)
            print_info "Taille du cache utilisateur: $cache_size"
            
            # Nettoyer les caches spécifiques
            print_info "Nettoyage des caches temporaires..."
            
            # Yay cache - Nettoyer seulement les vieux builds
            if [ -d "$user_cache/yay" ]; then
                local yay_old=$(find "$user_cache/yay" -type f -mtime +$CACHE_MAX_AGE_DAYS 2>/dev/null | wc -l)
                if [ "$yay_old" -gt 0 ]; then
                    find "$user_cache/yay" -type f -mtime +$CACHE_MAX_AGE_DAYS -delete 2>/dev/null || true
                    print_success "Cache yay nettoyé ($yay_old anciens fichiers)"
                else
                    print_success "Cache yay déjà propre"
                fi
            fi
            
            # Paru cache (alternative à yay)
            if [ -d "$user_cache/paru" ]; then
                find "$user_cache/paru" -type f -mtime +$CACHE_MAX_AGE_DAYS -delete 2>/dev/null || true
            fi
            
            # Thumbnails
            if [ -d "$user_cache/thumbnails" ]; then
                local thumb_old=$(find "$user_cache/thumbnails" -type f -atime +$CACHE_MAX_AGE_DAYS 2>/dev/null | wc -l)
                if [ "$thumb_old" -gt 0 ]; then
                    find "$user_cache/thumbnails" -type f -atime +$CACHE_MAX_AGE_DAYS -delete 2>/dev/null || true
                    print_success "Vignettes anciennes supprimées ($thumb_old fichiers)"
                else
                    print_success "Vignettes déjà à jour"
                fi
            fi
            
            log_action "Caches utilisateur nettoyés"
        fi
    fi
}

clean_temp_files() {
    print_section "Nettoyage des fichiers temporaires"
    
    print_info "Nettoyage de /tmp et /var/tmp..."
    find /tmp -type f -atime +7 -delete 2>/dev/null || true
    find /var/tmp -type f -atime +30 -delete 2>/dev/null || true
    print_success "Fichiers temporaires nettoyés"
}

check_failed_services() {
    print_section "Vérification des services système"
    
    local failed_services=$(systemctl --failed --no-pager --no-legend | wc -l)
    if [ "$failed_services" -gt 0 ]; then
        print_warning "$failed_services service(s) en échec"
        systemctl --failed --no-pager
        log_action "Services en échec: $failed_services"
    else
        print_success "Tous les services fonctionnent correctement"
    fi
}

optimize_ssd() {
    print_section "Optimisation SSD (TRIM)"
    
    if systemctl is-enabled fstrim.timer &>/dev/null; then
        print_info "Service fstrim.timer activé"
        if ask_confirmation "Exécuter TRIM maintenant?" "y"; then
            fstrim -av
            print_success "TRIM exécuté"
            log_action "TRIM SSD exécuté"
        fi
    else
        print_warning "fstrim.timer non activé"
        print_info "Activez-le avec: systemctl enable --now fstrim.timer"
    fi
}

perform_system_optimizations() {
    print_section "Optimisations Système Avancées"
    
    # Optimisation de la mémoire
    print_info "Nettoyage de la mémoire cache..."
    sync
    echo 3 > /proc/sys/vm/drop_caches 2>/dev/null || true
    
    # Recharger sysctl
    if [ -f /etc/sysctl.conf ]; then
        print_info "Application de la configuration sysctl..."
        sysctl -p 2>/dev/null || true
    fi
}

# ============================================================================
# MODULE 4: SÉCURITÉ ET AUDIT AMÉLIORÉ
# ============================================================================

maintain_security() {
    if [ "$ENABLE_SECURITY_AUDIT" = false ]; then
        print_header "MODULE 4: SÉCURITÉ (Ignoré - désactivé dans la configuration)"
        return
    fi
    
    print_header "MODULE 4: SÉCURITÉ ET AUDIT"
    
    # Vérifier les mises à jour de sécurité
    check_security_updates
    
    # Vérification SMART (seulement en mode full)
    if [ "$MODE" = "--full" ]; then
        check_smart
    fi
    
    # Vérifier les permissions critiques
    check_system_permissions
    
    # Vérifier les connexions SSH suspectes
    if [ "$CHECK_SSH_LOGS" = true ]; then
        check_ssh_security
    fi
    
    # Audit de sécurité supplémentaire
    if [ "$MODE" = "--full" ]; then
        additional_security_checks
    fi
}

check_security_updates() {
    print_section "Mises à jour de sécurité"
    
    if command -v arch-audit &> /dev/null; then
        print_info "Vérification des vulnérabilités connues..."
        local vulns=$(arch-audit -q | wc -l)
        if [ "$vulns" -gt 0 ]; then
            print_warning "$vulns vulnérabilité(s) détectée(s)"
            arch-audit
            log_action "Vulnérabilités détectées: $vulns"
        else
            print_success "Aucune vulnérabilité connue"
        fi
    else
        print_info "arch-audit non installé (recommandé)"
    fi
}

check_smart() {
    local disk
    disk=$(findmnt -n -o SOURCE /)
    # Si le disque est /dev/sdX ou /dev/nvmeXn1
    if [[ $disk =~ /dev/sd[a-z] ]]; then
        disk=${disk%%[0-9]*}
    elif [[ $disk =~ /dev/nvme[0-9]n[0-9] ]]; then
        disk=${disk%%p[0-9]*}
    fi
    
    if command -v smartctl &> /dev/null; then
        print_section "Vérification santé du disque (SMART)"
        print_info "Vérification SMART de $disk"
        if smartctl -H "$disk" | grep -q "PASSED"; then
            print_success "SMART: disque en bonne santé"
        else
            print_warning "SMART: disque en erreur"
        fi
    else
        print_warning "smartctl non installé"
    fi
}

check_system_permissions() {
    print_section "Vérification des permissions système"
    
    local issues=0
    
    # /etc/passwd et /etc/shadow
    if [ "$(stat -c %a /etc/passwd)" != "644" ]; then
        print_warning "/etc/passwd a des permissions incorrectes"
        ((issues++))
    fi
    
    if [ "$(stat -c %a /etc/shadow)" != "640" ] && [ "$(stat -c %a /etc/shadow)" != "600" ]; then
        print_warning "/etc/shadow a des permissions incorrectes"
        ((issues++))
    fi
    
    # Répertoires sensibles
    local sensitive_dirs=("/boot" "/etc" "/root")
    for dir in "${sensitive_dirs[@]}"; do
        if [ -d "$dir" ]; then
            local perms=$(stat -c %a "$dir")
            if [ "$perms" -gt 755 ]; then
                print_warning "$dir a des permissions trop permissives: $perms"
                ((issues++))
            fi
        fi
    done
    
    if [ $issues -eq 0 ]; then
        print_success "Permissions système correctes"
    else
        log_action "Problèmes de permissions détectés: $issues"
    fi
}

check_ssh_security() {
    if [ -f /var/log/auth.log ] || [ -f /var/log/secure ]; then
        print_section "Audit des connexions SSH"
        
        local auth_log=$([ -f /var/log/auth.log ] && echo "/var/log/auth.log" || echo "/var/log/secure")
        local failed_ssh=$(grep -c "Failed password" "$auth_log" 2>/dev/null || echo "0")
        
        if [ "$failed_ssh" -gt 10 ]; then
            print_warning "$failed_ssh tentatives de connexion SSH échouées (possible brute force)"
            log_action "Tentatives SSH suspectes: $failed_ssh"
        else
            print_success "Pas d'activité SSH suspecte"
        fi
    fi
}

additional_security_checks() {
    print_section "Vérifications de sécurité avancées"
    
    # Utilisateurs avec shell login
    print_info "Utilisateurs avec shell de connexion:"
    grep -v "nologin\|false" /etc/passwd | cut -d: -f1 | sed 's/^/  /'
    
    # Services réseau ouverts
    print_info "Services réseau en écoute:"
    ss -tuln | grep LISTEN | head -10 | sed 's/^/  /'
    
    # Processus suspects
    print_info "Recherche de processus suspects..."
    local suspicious=$(ps aux | awk '{if($3>50.0) print $2":"$11}' | head -5)
    if [ -n "$suspicious" ]; then
        print_warning "Processus consommateurs détectés:"
        echo "$suspicious" | sed 's/^/  /'
    fi
}

# ============================================================================
# MODULE 5: RAPPORTS AVANCÉS
# ============================================================================

generate_comprehensive_report() {
    print_header "RAPPORT DE MAINTENANCE COMPLET"
    
    # Métriques de performance
    print_section "Métriques de Performance"
    generate_performance_metrics
    
    # Résumé des actions
    print_section "Actions Effectuées"
    generate_action_summary
    
    # Recommandations personnalisées
    print_section "Recommandations"
    generate_recommendations
    
    # Planning de maintenance
    print_section "Planning"
    show_maintenance_schedule
    
    # Informations de diagnostic
    print_section "Informations de Diagnostic"
    show_diagnostic_info
}

generate_performance_metrics() {
    echo -e "${BOLD_COLOR}Charge système:${NC_COLOR}"
    uptime
    echo -e "${BOLD_COLOR}Utilisation mémoire:${NC_COLOR}" 
    free -h
    echo -e "${BOLD_COLOR}Espace disque:${NC_COLOR}"
    df -h / /home /boot
    echo -e "${BOLD_COLOR}Espace Btrfs:${NC_COLOR}"
    if [ "$BTRFS_ENABLED" = true ]; then
        btrfs filesystem usage / 2>/dev/null | head -10 || true
    fi
}

generate_action_summary() {
    echo "✅ Paquets mis à jour: $PACKAGES_UPDATED"
    echo "📸 Snapshots créés: $SNAPSHOTS_CREATED"
    echo "❌ Erreurs rencontrées: $ERRORS_COUNT"
    echo "⏱️  Durée d'exécution: ${SCRIPT_DURATION}s"
    
    if [ -f /var/log/pacman.log ]; then
        local last_updates=$(grep "upgraded" /var/log/pacman.log | tail -3)
        if [ -n "$last_updates" ]; then
            echo -e "${BOLD_COLOR}Dernières mises à jour:${NC_COLOR}"
            echo "$last_updates" | sed 's/^/  /'
        fi
    fi
}

generate_recommendations() {
    local recommendations=()
    
    # Vérifier l'espace disque
    local root_usage=$(df / | tail -1 | awk '{print $5}' | sed 's/%//')
    if [ "$root_usage" -gt 80 ]; then
        recommendations+=("⚠ Espace disque racine > 80% - Nettoyage recommandé")
    fi
    
    # Vérifier la dernière mise à jour
    if [ -f /var/log/pacman.log ]; then
        local last_update=$(grep "starting full system upgrade" /var/log/pacman.log | tail -1 | cut -d' ' -f1-2 | tr -d '[]')
        if [ -n "$last_update" ]; then
            local last_update_days=$(( ($(date +%s) - $(date -d "$last_update" +%s)) / 86400 ))
            if [ "$last_update_days" -gt 7 ]; then
                recommendations+=("⚠ Dernière mise à jour il y a $last_update_days jours")
            fi
        fi
    fi
    
    # Vérifier les services en échec
    local failed_services=$(systemctl --failed --no-pager --no-legend | wc -l)
    if [ "$failed_services" -gt 0 ]; then
        recommendations+=("⚠ $failed_services service(s) en échec - Vérifiez 'systemctl --failed'")
    fi
    
    # Vérifier les snapshots
    if command -v snapper &> /dev/null; then
        local snapshot_count=$(snapper list | tail -n +3 | wc -l)
        if [ "$snapshot_count" -lt 2 ]; then
            recommendations+=("⚠ Peu de snapshots ($snapshot_count) - Vérifiez la configuration Snapper")
        fi
    fi
    
    # Afficher les recommandations
    if [ ${#recommendations[@]} -gt 0 ]; then
        for rec in "${recommendations[@]}"; do
            echo "  $rec"
        done
    else
        print_success "Aucune recommandation urgente - système en bon état"
    fi
}

show_maintenance_schedule() {
    echo "🔹 Maintenance rapide: Tous les 2-3 jours"
    echo "🔹 Maintenance complète: Hebdomadaire"
    echo "🔹 Nettoyage profond: Mensuel"
    echo ""
    echo "Prochaine maintenance recommandée:"
    local next_quick=$(date -d "+2 days" '+%Y-%m-%d')
    local next_full=$(date -d "+7 days" '+%Y-%m-%d')
    echo "  - Rapide: $next_quick"
    echo "  - Complète: $next_full"
}

show_diagnostic_info() {
    echo -e "${BOLD_COLOR}Informations système:${NC_COLOR}"
    echo "  Distribution: $(source /etc/os-release && echo $PRETTY_NAME)"
    echo "  Noyau: $(uname -r)"
    echo "  Uptime: $(uptime -p)"
    echo "  Shell: $SHELL"
    
    echo -e "${BOLD_COLOR}Ressources:${NC_COLOR}"
    echo "  CPU: $(nproc) cores"
    echo "  RAM: $(free -h | awk '/^Mem:/ {print $2}')"
    echo "  Disk: $(df -h / | awk 'NR==2 {print $2}') total"
    
    echo -e "${BOLD_COLOR}Logs:${NC_COLOR}"
    echo "  Maintenance: $LOG_FILE"
    echo "  Système: /var/log/syslog"
    echo "  Paquets: /var/log/pacman.log"
}

check_kernel_update() {
    if [ -f /var/run/reboot-required ] || [ -f /var/run/reboot-required.pkgs ]; then
        print_warning "Un redémarrage est nécessaire pour terminer la mise à jour du noyau."
        if [ "$MODE" = "--auto" ]; then
            print_info "Mode auto: redémarrage programmé dans 1 minute"
            shutdown -r +1 "Maintenance système - Redémarrage pour mise à jour du noyau"
        else
            if ask_confirmation "Redémarrer maintenant?" "n"; then
                reboot
            else
                print_info "Vous pouvez redémarrer plus tard avec: sudo reboot"
            fi
        fi
    fi
}

# ============================================================================
# PROGRAMME PRINCIPAL
# ============================================================================

run_quick_maintenance() {
    print_info "Mode rapide activé - maintenance essentielle uniquement"
    maintain_packages
    quick_system_cleanup
}

run_full_maintenance() {
    maintain_packages
    maintain_btrfs
    maintain_system
    maintain_security
}

run_auto_maintenance() {
    print_info "Mode automatique activé - aucune interaction"
    maintain_packages
    maintain_btrfs
    quick_system_cleanup
}

quick_system_cleanup() {
    print_section "Nettoyage système rapide"
    
    # Nettoyage de base seulement
    clean_temp_files
    check_failed_services
    
    if command -v paccache &> /dev/null; then
        paccache -rk1  # Garder seulement la dernière version
    fi
}

main() {
    local start_time=$(date +%s)
    clear
    
    show_banner
    
    # Initialisation
    log_action "=== Début de la maintenance (mode: $MODE) ==="
    check_requirements
    load_config
    system_health_check
    
    # Vérifications critiques
    if ! check_disk_space; then
        print_error "Maintenance annulée - Espace disque insuffisant"
        exit 1
    fi
    
    # Notification de début
    notify_user "Début de la maintenance système (Mode: $MODE)"
    
    # Exécution selon le mode
    case "$MODE" in
        "--quick")
            run_quick_maintenance
            ;;
        "--full") 
            run_full_maintenance
            ;;
        "--auto")
            run_auto_maintenance
            ;;
    esac
    
    # Calcul du temps d'exécution
    SCRIPT_DURATION=$(( $(date +%s) - start_time ))
    
    # Rapports finaux
    generate_comprehensive_report
    
    # Vérification des mises à jour du noyau
    check_kernel_update
    
    log_action "=== Fin de la maintenance (durée: ${SCRIPT_DURATION}s) ==="
    
    # Notification de fin
    notify_user "Maintenance terminée en ${SCRIPT_DURATION}s - Vérifiez le rapport"
    
    show_completion_banner
}

# Point d'entrée principal
parse_arguments "${1:-}"
main
