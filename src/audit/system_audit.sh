#!/usr/bin/env bash
# ============================================
# AUDIT COMPLET - Système Arch Linux
# Génère un rapport détaillé avant migration
# ============================================

set -euo pipefail
IFS=$'\n\t'

# === CONFIGURATION ===
REPORT_DIR="${HOME}/audit_migration"
mkdir -p "$REPORT_DIR"
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
REPORT_FILE="${REPORT_DIR}/audit_complet_${TIMESTAMP}.txt"
LOG_FILE="${REPORT_DIR}/audit_${TIMESTAMP}.log"

# Couleurs pour la sortie console
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# === FONCTIONS UTILITAIRES ===
log() {
    echo -e "${BLUE}[INFO]${NC} $1" | tee -a "$LOG_FILE"
}

success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1" | tee -a "$LOG_FILE"
}

warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1" | tee -a "$LOG_FILE"
}

error() {
    echo -e "${RED}[ERROR]${NC} $1" | tee -a "$LOG_FILE"
}

section() {
    echo -e "\n${CYAN}=== $1 ===${NC}" | tee -a "$LOG_FILE"
}

check_root() {
    if [[ $EUID -eq 0 ]]; then
        warning "Le script est exécuté en root. Certaines sections utilisateur seront limitées."
        USER_HOME="/home/$(logname 2>/dev/null || echo "$SUDO_USER")"
    else
        USER_HOME="$HOME"
    fi
}

# === INITIALISATION ===
init_audit() {
    log "Initialisation de l'audit système..."
    
    # En-tête du rapport
    {
        echo "==========================================="
        echo "AUDIT COMPLET - SYSTÈME ARCH LINUX"
        echo "Date : $(date '+%Y-%m-%d %H:%M:%S')"
        echo "Hôte : $(uname -n)"
        echo "Utilisateur : $(whoami)"
        echo "==========================================="
        echo ""
    } > "$REPORT_FILE"
    
    success "Répertoire de rapport prêt : $REPORT_DIR"
}

# === COLLECTE DES DONNÉES ===
collect_system_info() {
    section "1. INFORMATIONS SYSTÈME GÉNÉRALES" | tee -a "$REPORT_FILE"
    
    {
        echo "Système d'exploitation :"
        if [[ -f /etc/os-release ]]; then
            cat /etc/os-release | grep -E "^(NAME|VERSION|ID)="
        fi
        echo ""
        
        echo "Noyau : $(uname -r)"
        echo "Architecture : $(uname -m)"
        echo "Uptime : $(uptime -p)"
        echo ""
        
        echo "=== CPU ==="
        if command -v lscpu &> /dev/null; then
            lscpu | grep -E "(Model name|Core\(s\)|CPU\(s\))"
        else
            echo "lscpu non disponible"
        fi
        echo ""
        
        echo "=== MÉMOIRE ==="
        free -h
        echo ""
        
        echo "=== DISQUES ==="
        lsblk -f
        echo ""
        
        echo "=== ESPACE DISPONIBLE ==="
        df -h
        echo ""
    } >> "$REPORT_FILE"
}

collect_package_info() {
    section "2. PAQUETS ET DÉPENDANCES" | tee -a "$REPORT_FILE"
    
    {
        echo "=== PAQUETS EXPLICITEMENT INSTALLÉS ==="
        if command -v pacman &> /dev/null; then
            pacman -Qqe | sort > "${REPORT_DIR}/packages_explicit.txt"
            echo "Liste sauvegardée dans: ${REPORT_DIR}/packages_explicit.txt"
            echo "Nombre total: $(pacman -Qqe | wc -l)"
        else
            echo "pacman non disponible"
        fi
        echo ""
        
        echo "=== PAQUETS AUR ==="
        if command -v pacman &> /dev/null; then
            pacman -Qqm 2>/dev/null | sort > "${REPORT_DIR}/packages_aur.txt" || true
            echo "Liste sauvegardée dans: ${REPORT_DIR}/packages_aur.txt"
            echo "Nombre AUR: $(cat "${REPORT_DIR}/packages_aur.txt" | wc -l)"
        else
            echo "pacman non disponible"
        fi
        echo ""
        
        echo "=== PAQUETS ORPHELINS ==="
        if command -v pacman &> /dev/null; then
            pacman -Qtdq 2>/dev/null | sort > "${REPORT_DIR}/packages_orphans.txt" || true
            echo "Liste sauvegardée dans: ${REPORT_DIR}/packages_orphans.txt"
            echo "Nombre orphelins: $(cat "${REPORT_DIR}/packages_orphans.txt" | wc -l)"
        else
            echo "pacman non disponible"
        fi
        echo ""
        
        echo "=== FICHIERS .pacnew ET .pacsave ==="
        find /etc -name "*.pacnew" -o -name "*.pacsave" 2>/dev/null | sort > "${REPORT_DIR}/pacnew_files.txt" || true
        echo "Liste sauvegardée dans: ${REPORT_DIR}/pacnew_files.txt"
        echo "Nombre trouvé: $(cat "${REPORT_DIR}/pacnew_files.txt" | wc -l)"
        echo ""
    } >> "$REPORT_FILE"
}

collect_user_configs() {
    section "3. CONFIGURATIONS UTILISATEUR" | tee -a "$REPORT_FILE"
    
    {
        echo "=== RÉPERTOIRES CONFIGURATION IMPORTANTS ==="
        echo "Taille du répertoire .config: $(du -sh "${USER_HOME}/.config" 2>/dev/null | cut -f1 || echo 'Non trouvé')"
        echo "Taille du répertoire .local: $(du -sh "${USER_HOME}/.local" 2>/dev/null | cut -f1 || echo 'Non trouvé')"
        echo ""
        
        echo "=== APPLICATIONS AVEC CONFIGURATIONS VOLUMINEUSES ==="
        local config_dirs=("${USER_HOME}/.config"/*)
        for dir in "${config_dirs[@]}"; do
            if [[ -d "$dir" ]]; then
                size=$(du -sh "$dir" 2>/dev/null | cut -f1 || echo "0")
                echo "$(basename "$dir"): $size"
            fi
        done
        echo ""
        
        echo "=== FICHIERS DOTFILES CRITIQUES ==="
        important_dotfiles=(
            ".bashrc" ".zshrc" ".profile" ".vimrc" ".gitconfig"
            ".ssh/config" ".gnupg/gpg.conf"
        )
        for file in "${important_dotfiles[@]}"; do
            if [[ -f "${USER_HOME}/${file}" ]]; then
                echo "✓ ${file}"
            fi
        done
        echo ""
        
        echo "=== SCRIPT PERSONNELS ==="
        # Disable pipefail for find | head to avoid SIGPIPE (exit code 141)
        (set +o pipefail; find "${USER_HOME}" -name "*.sh" -o -name "*.bash" -o -name "*.py" 2>/dev/null | head -20) | while read -r script; do
            echo "- ${script#$USER_HOME/}"
        done
        echo ""
    } >> "$REPORT_FILE"
}

collect_system_configs() {
    section "4. CONFIGURATIONS SYSTÈME" | tee -a "$REPORT_FILE"
    
    {
        echo "=== SERVICES SYSTEMD PERSONNALISÉS ==="
        if command -v systemctl &> /dev/null; then
            systemctl list-unit-files --type=service --state=enabled | grep -v "@" | grep -v "systemd-" > "${REPORT_DIR}/services_enabled.txt"
            echo "Liste sauvegardée dans: ${REPORT_DIR}/services_enabled.txt"
        else
            echo "systemctl non disponible"
        fi
        echo ""
        
        echo "=== SERVICES EN ÉCHEC ==="
        if command -v systemctl &> /dev/null; then
            systemctl --failed 2>/dev/null || echo "Aucun service en échec"
        else
            echo "systemctl non disponible"
        fi
        echo ""
        
        echo "=== CONFIGURATIONS FICHIERS IMPORTANTS ==="
        important_configs=(
            "/etc/fstab"
            "/etc/hosts"
            "/etc/pacman.conf"
            "/etc/mkinitcpio.conf"
            "/etc/sudoers"
        )
        for config in "${important_configs[@]}"; do
            if [[ -r "$config" ]]; then
                cp "$config" "${REPORT_DIR}/$(basename "$config").backup"
                echo "✓ $config (sauvegardé)"
            else
                echo "⚠ $config (non lisible)"
            fi
        done
        echo ""
        
        echo "=== VARIABLES D'ENVIRONNEMENT GLOBALES ==="
        (set +o pipefail; env | sort | head -30)
        echo ""
    } >> "$REPORT_FILE"
}

collect_btrfs_info() {
    section "5. INFORMATIONS BTRFS" | tee -a "$REPORT_FILE"
    
    {
        if command -v btrfs &> /dev/null && mount | grep -q "type btrfs"; then
            echo "=== VOLUMES BTRFS ==="
            btrfs filesystem show
            echo ""
            
            echo "=== UTILISATION ESPACE ==="
            btrfs filesystem usage / 2>/dev/null || echo "Btrfs non monté sur /"
            echo ""
            
            echo "=== SNAPSHOTS SNAPPER ==="
            if command -v snapper &> /dev/null; then
                (set +o pipefail; snapper list 2>/dev/null | head -10)
            else
                echo "Snapper non installé"
            fi
            echo ""
            
            echo "=== SUBVOLUMES ==="
            (set +o pipefail; btrfs subvolume list / 2>/dev/null | head -20)
        else
            echo "Btrfs non détecté ou non utilisé sur ce système."
        fi
        echo ""
    } >> "$REPORT_FILE"
}

collect_network_info() {
    section "6. CONFIGURATION RÉSEAU" | tee -a "$REPORT_FILE"
    
    {
        echo "=== INTERFACES RÉSEAU ==="
        ip -br addr show
        echo ""
        
        echo "=== ROUTES ==="
        ip route show
        echo ""
        
        echo "=== RÈGLES FIREWALL ==="
        if command -v firewall-cmd &> /dev/null; then
            firewall-cmd --list-all 2>/dev/null || echo "FirewallD non actif"
        elif command -v ufw &> /dev/null; then
            ufw status verbose 2>/dev/null || echo "UFW non actif"
        else
            echo "Aucun firewall géré détecté"
        fi
        echo ""
    } >> "$REPORT_FILE"
}

collect_desktop_info() {
    section "7. ENVIRONNEMENT DE BUREAU" | tee -a "$REPORT_FILE"
    
    {
        echo "=== SESSION GRAPHIQUE ==="
        echo "DESKTOP_SESSION: ${DESKTOP_SESSION:-Non défini}"
        echo "XDG_CURRENT_DESKTOP: ${XDG_CURRENT_DESKTOP:-Non défini}"
        echo ""
        
        echo "=== APPLICATIONS GRAPHIQUES FRÉQUEMMENT UTILISÉES ==="
        if [[ -f "${USER_HOME}/.local/share/applications" ]]; then
            (set +o pipefail; ls "${USER_HOME}/.local/share/applications" | head -10)
        fi
        echo ""
        
        echo "=== THÈMES ET ICÔNES ==="
        if [[ -d "${USER_HOME}/.themes" ]]; then
            echo "Thèmes personnels: $(ls "${USER_HOME}/.themes" | wc -l)"
        fi
        if [[ -d "${USER_HOME}/.icons" ]]; then
            echo "Icônes personnelles: $(ls "${USER_HOME}/.icons" | wc -l)"
        fi
        echo ""
    } >> "$REPORT_FILE"
}

collect_gaming_info() {
    section "8. CONFIGURATION GAMING" | tee -a "$REPORT_FILE"
    
    {
        echo "=== PILOTES GRAPHIQUES ==="
        if lspci | grep -i vga | grep -qi nvidia; then
            echo "NVIDIA détecté"
            if command -v nvidia-smi &> /dev/null; then
                nvidia-smi --query-gpu=driver_version,name --format=csv,noheader
            fi
        elif lspci | grep -i vga | grep -qi amd; then
            echo "AMD détecté"
            glxinfo 2>/dev/null | grep "OpenGL renderer" || true
        fi
        echo ""
        
        echo "=== APPLICATIONS GAMING ==="
        gaming_apps=("steam" "lutris" "wine" "proton" "heroic" "gamescope")
        for app in "${gaming_apps[@]}"; do
            if command -v "$app" &> /dev/null || pacman -Qq "$app" &> /dev/null; then
                echo "✓ $app installé"
            fi
        done
        echo ""
    } >> "$REPORT_FILE"
}

generate_summary() {
    section "9. RÉSUMÉ ET RECOMMANDATIONS" | tee -a "$REPORT_FILE"
    
    {
        echo "=== POINTS CRITIQUES POUR SAUVEGARDE ==="
        echo "1. Projets GitHub: Vérifier que tout est pushé"
        echo "2. Configurations: ${USER_HOME}/.config/ et ${USER_HOME}/.local/"
        echo "3. Données utilisateur: Documents, Téléchargements, etc."
        echo "4. Clés SSH: ${USER_HOME}/.ssh/"
        echo "5. Scripts personnels"
        echo ""
        
        echo "=== ESTIMATION ESPACE DE SAUVEGARDE ==="
        total_size=$(du -sh "${USER_HOME}/.config" "${USER_HOME}/.local" 2>/dev/null | awk '{sum+=$1} END {print sum}' || echo "0")
        echo "Configurations (~): ${total_size:-?}"
        echo ""
        
        echo "=== PROCHAINES ÉTAPES ==="
        echo "1. Exécuter le script de sauvegarde"
        echo "2. Vérifier les projets sur GitHub"
        echo "3. Sauvegarder les données sur HDD externe"
        echo "4. Installer Fedora"
        echo "5. Restaurer configurations"
        echo ""
    } >> "$REPORT_FILE"
}

# === EXÉCUTION PRINCIPALE ===
main() {
    log "Démarrage de l'audit système complet..."
    check_root
    init_audit
    
    # Collecte des informations
    collect_system_info
    collect_package_info
    collect_user_configs
    collect_system_configs
    collect_btrfs_info
    collect_network_info
    collect_desktop_info
    collect_gaming_info
    generate_summary
    
    # Résumé final
    success "Audit terminé avec succès!"
    echo -e "\n${GREEN}=== RAPPORT GÉNÉRÉ ===${NC}"
    echo "Fichier principal: $REPORT_FILE"
    echo "Log d'exécution: $LOG_FILE"
    echo "Répertoire complet: $REPORT_DIR"
    echo -e "\n${YELLOW}Contenu du répertoire:${NC}"
    ls -la "$REPORT_DIR"
    
    echo -e "\n${CYAN}=== RECOMMANDATIONS IMMÉDIATES ===${NC}"
    echo "1. Consulter le rapport complet: less $REPORT_FILE"
    echo "2. Vérifier les paquets orphelins: cat ${REPORT_DIR}/packages_orphans.txt"
    echo "3. Sauvegarder le répertoire d'audit sur votre HDD externe"
}

# Point d'entrée
main "$@"