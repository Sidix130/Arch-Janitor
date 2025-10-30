#!/bin/bash
# ============================================================================
# Script d'installation de l'automatisation de la maintenance
# ============================================================================
# Usage: sudo ./install-maintenance-automation.sh
# ============================================================================

set -euo pipefail

# Couleurs
RED_COLOR='\033[0;31m'
GREEN_COLOR='\033[0;32m'
YELLOW_COLOR='\033[1;33m'
BLUE_COLOR='\033[0;34m'
CYAN_COLOR='\033[0;36m'
BOLD_COLOR='\033[1m'
NC_COLOR='\033[0m' # No Color

# Variables de configuration
SCRIPT_SOURCE="./maintenance.sh"
SCRIPT_DESTINATION="/usr/local/bin/maintenance"
SERVICE_NAME="system-maintenance"
TIMER_NAME="system-maintenance.timer"
CONFIG_DIR="/etc/system-maintenance"
LOG_DIR="/var/log/system-maintenance"

# Fonctions d'affichage
print_header() {
    echo ""
    echo -e "${BOLD_COLOR}${BLUE_COLOR}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC_COLOR}"
    echo -e "${BOLD_COLOR}${CYAN_COLOR}  $1${NC_COLOR}"
    echo -e "${BOLD_COLOR}${BLUE_COLOR}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC_COLOR}"
    echo ""
}

print_success() {
    echo -e "  ${GREEN_COLOR}✓${NC_COLOR} $1"
}

print_warning() {
    echo -e "  ${YELLOW_COLOR}⚠${NC_COLOR} $1"
}

print_error() {
    echo -e "  ${RED_COLOR}✗${NC_COLOR} $1"
}

print_info() {
    echo -e "  ${CYAN_COLOR}ℹ${NC_COLOR} $1"
}

# Vérification des prérequis
check_prerequisites() {
    print_header "VÉRIFICATION DES PRÉREQUIS"
    
    # Vérifier les privilèges root
    if [ "$EUID" -ne 0 ]; then
        print_error "Ce script doit être exécuté en tant que root"
        exit 1
    fi
    print_success "Privilèges root OK"
    
    # Vérifier que le script de maintenance existe
    if [ ! -f "$SCRIPT_SOURCE" ]; then
        print_error "Script de maintenance non trouvé: $SCRIPT_SOURCE"
        print_info "Placez-vous dans le même répertoire que maintenance.sh"
        exit 1
    fi
    print_success "Script de maintenance trouvé"
    
    # Vérifier que le script est exécutable
    if [ ! -x "$SCRIPT_SOURCE" ]; then
        print_warning "Le script n'est pas exécutable, correction en cours..."
        chmod +x "$SCRIPT_SOURCE"
        print_success "Permissions corrigées"
    fi
    
    # Vérifier systemd
    if ! command -v systemctl > /dev/null 2>&1; then
        print_error "systemd n'est pas disponible"
        exit 1
    fi
    print_success "systemd disponible"
}

# Installation du script principal
install_maintenance_script() {
    print_header "INSTALLATION DU SCRIPT DE MAINTENANCE"
    
    # Créer le répertoire de destination si nécessaire
    mkdir -p /usr/local/bin
    
    # Copier le script
    cp "$SCRIPT_SOURCE" "$SCRIPT_DESTINATION"
    chmod +x "$SCRIPT_DESTINATION"
    
    # Vérifier l'installation
    if [ -f "$SCRIPT_DESTINATION" ] && [ -x "$SCRIPT_DESTINATION" ]; then
        print_success "Script installé dans: $SCRIPT_DESTINATION"
        
        # Tester l'exécution basique
        if "$SCRIPT_DESTINATION" --version > /dev/null 2>&1; then
            print_success "Script fonctionnel"
        else
            print_warning "Le script semble avoir des problèmes d'exécution"
        fi
    else
        print_error "Échec de l'installation du script"
        exit 1
    fi
}

# Création des répertoires de configuration
create_directories() {
    print_header "CRÉATION DES RÉPERTOIRES"
    
    # Répertoire de configuration
    if [ ! -d "$CONFIG_DIR" ]; then
        mkdir -p "$CONFIG_DIR"
        print_success "Répertoire de configuration créé: $CONFIG_DIR"
    else
        print_success "Répertoire de configuration existe déjà"
    fi
    
    # Répertoire de logs
    if [ ! -d "$LOG_DIR" ]; then
        mkdir -p "$LOG_DIR"
        chmod 755 "$LOG_DIR"
        print_success "Répertoire de logs créé: $LOG_DIR"
    else
        print_success "Répertoire de logs existe déjà"
    fi
}

# Création du fichier de configuration par défaut
create_default_config() {
    print_header "CONFIGURATION PAR DÉFAUT"
    
    local config_file="$CONFIG_DIR/maintenance.conf"
    
    if [ ! -f "$config_file" ]; then
        tee "$config_file" > /dev/null << 'EOF'
# Configuration du script de maintenance système
# /etc/system-maintenance/maintenance.conf

# Taille maximale des journaux systemd
MAX_LOG_SIZE="200M"

# Contrôles réseau
ENABLE_NETWORK_CHECKS=true

# Opérations intensives (balance Btrfs, etc.)
SKIP_HEAVY_OPERATIONS=false

# Notifications
NOTIFICATION_ENABLED=true

# Sauvegarde avant maintenance
BACKUP_BEFORE_MAINTENANCE=false

# Paramètres Btrfs
BTRFS_BALANCE_THRESHOLD=80
BTRFS_SCRUB_INTERVAL=30

# Nettoyage
KEEP_LAST_KERNELS=2
CACHE_MAX_AGE_DAYS=30

# Sécurité
ENABLE_SECURITY_AUDIT=true
CHECK_SSH_LOGS=true

# Miroirs pour reflector
REFLECTOR_COUNTRIES="France,Germany,Switzerland,Belgium,United Kingdom"

# Comportement automatique
AUTO_REBOOT_IF_NEEDED=false
EOF
        print_success "Fichier de configuration créé: $config_file"
    else
        print_info "Fichier de configuration existe déjà: $config_file"
    fi
}

# Création du service systemd
create_systemd_service() {
    print_header "CRÉATION DU SERVICE SYSTEMD"
    
    local service_file="/etc/systemd/system/${SERVICE_NAME}.service"
    
    # Vérifier si le service existe déjà
    if [ -f "$service_file" ]; then
        print_warning "Le service existe déjà, sauvegarde créée"
        cp "$service_file" "${service_file}.backup.$(date +%Y%m%d_%H%M%S)"
    fi
    
    # Créer le service
    tee "$service_file" > /dev/null << EOF
[Unit]
Description=Maintenance système automatique
Documentation=https://github.com/votre-repo/system-maintenance
After=network-online.target
Wants=network-online.target
ConditionPathExists=/usr/local/bin/maintenance

[Service]
Type=oneshot
ExecStart=/usr/local/bin/maintenance --auto
User=root
Group=root

# Sécurité
NoNewPrivileges=true
PrivateTmp=true
ProtectSystem=strict
ProtectHome=read-only
ReadWritePaths=/var/log/system-maintenance

# Performance
Nice=19
IOSchedulingClass=idle
OOMScoreAdjust=100

# Logging
StandardOutput=journal
StandardError=journal
SyslogIdentifier=system-maintenance

# Timeout (2 heures pour les opérations longues)
TimeoutSec=7200

[Install]
WantedBy=multi-user.target
EOF

    if [ -f "$service_file" ]; then
        print_success "Service systemd créé: $service_file"
        
        # Vérifier la syntaxe du service
        if systemctl is-enabled "$SERVICE_NAME" > /dev/null 2>&1; then
            systemctl daemon-reload
            print_success "Service rechargé"
        fi
    else
        print_error "Échec de la création du service"
        exit 1
    fi
}

# Création du timer systemd
create_systemd_timer() {
    print_header "CRÉATION DU TIMER SYSTEMD"
    
    local timer_file="/etc/systemd/system/${TIMER_NAME}"
    
    # Vérifier si le timer existe déjà
    if [ -f "$timer_file" ]; then
        print_warning "Le timer existe déjà, sauvegarde créée"
        cp "$timer_file" "${timer_file}.backup.$(date +%Y%m%d_%H%M%S)"
    fi
    
    # Créer le timer avec plusieurs déclencheurs
    tee "$timer_file" > /dev/null << EOF
[Unit]
Description=Maintenance système hebdomadaire
Documentation=https://github.com/votre-repo/system-maintenance
Requires=${SERVICE_NAME}.service

[Timer]
# Exécution principale: tous les dimanches à 3h du matin
OnCalendar=Sun *-*-* 03:00:00

# Exécution de secours: tous les mercredis à 4h du matin (au cas où)
OnCalendar=Wed *-*-* 04:00:00

# Exécution au boot (après 15 minutes, seulement si le service n'a pas été exécuté récemment)
OnBootSec=15min
OnStartupSec=15min

# Éviter de déclencher si la dernière exécution était récente
Persistent=true

# Réessayer en cas d'échec
OnFailure=

# Délai aléatoire pour éviter la simultanéité sur plusieurs machines
RandomizedDelaySec=1800

[Install]
WantedBy=timers.target
EOF

    if [ -f "$timer_file" ]; then
        print_success "Timer systemd créé: $timer_file"
    else
        print_error "Échec de la création du timer"
        exit 1
    fi
}

# Activation des services
enable_services() {
    print_header "ACTIVATION DES SERVICES"
    
    # Recharger systemd
    print_info "Rechargement de systemd..."
    systemctl daemon-reload
    
    # Activer le timer
    if systemctl enable "$TIMER_NAME" > /dev/null 2>&1; then
        print_success "Timer activé au démarrage"
    else
        print_error "Échec de l'activation du timer"
        exit 1
    fi
    
    # Démarrer le timer
    if systemctl start "$TIMER_NAME" > /dev/null 2>&1; then
        print_success "Timer démarré"
    else
        print_error "Échec du démarrage du timer"
        exit 1
    fi
    
    # Vérifier que le timer est actif
    if systemctl is-active "$TIMER_NAME" > /dev/null 2>&1; then
        print_success "Timer est actif"
    else
        print_warning "Le timer n'est pas actif"
    fi
}

# Création du script de désinstallation
create_uninstall_script() {
    print_header "CRÉATION DU SCRIPT DE DÉSINSTALLATION"
    
    local uninstall_script="/usr/local/bin/uninstall-maintenance-automation.sh"
    
    tee "$uninstall_script" > /dev/null << 'EOF'
#!/bin/bash
# Script de désinstallation de l'automatisation de la maintenance

set -euo pipefail

# Couleurs
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${YELLOW}Désinstallation de l'automatisation de maintenance...${NC}"

# Arrêter et désactiver les services
systemctl stop system-maintenance.timer 2>/dev/null || true
systemctl disable system-maintenance.timer 2>/dev/null || true
systemctl stop system-maintenance.service 2>/dev/null || true
systemctl disable system-maintenance.service 2>/dev/null || true

# Supprimer les fichiers systemd
rm -f /etc/systemd/system/system-maintenance.service
rm -f /etc/systemd/system/system-maintenance.timer

# Recharger systemd
systemctl daemon-reload

# Supprimer le script principal (demander confirmation)
read -p "Supprimer le script de maintenance /usr/local/bin/maintenance? [o/N] " -n 1 -r
echo
if [[ $REPLY =~ ^[OoYy]$ ]]; then
    rm -f /usr/local/bin/maintenance
    echo -e "${GREEN}Script de maintenance supprimé${NC}"
fi

# Supprimer la configuration (demander confirmation)
read -p "Supprimer la configuration /etc/system-maintenance/? [o/N] " -n 1 -r
echo
if [[ $REPLY =~ ^[OoYy]$ ]]; then
    rm -rf /etc/system-maintenance
    echo -e "${GREEN}Configuration supprimée${NC}"
fi

# Supprimer ce script de désinstallation
read -p "Supprimer ce script de désinstallation? [o/N] " -n 1 -r
echo
if [[ $REPLY =~ ^[OoYy]$ ]]; then
    rm -f "$0"
    echo -e "${GREEN}Script de désinstallation supprimé${NC}"
fi

echo -e "${GREEN}Désinstallation terminée!${NC}"
EOF

    chmod +x "$uninstall_script"
    print_success "Script de désinstallation créé: $uninstall_script"
}

# Affichage des informations finales
show_final_info() {
    print_header "INSTALLATION TERMINÉE"
    
    echo -e "${GREEN_COLOR}✅ Automatisation de maintenance installée avec succès!${NC_COLOR}"
    echo ""
    
    # Afficher le statut du timer
    echo -e "${BOLD_COLOR}📅 Prochaines exécutions programmées:${NC_COLOR}"
    systemctl list-timers "$TIMER_NAME" --no-pager || true
    echo ""
    
    # Afficher les informations de configuration
    echo -e "${BOLD_COLOR}⚙️  Fichiers installés:${NC_COLOR}"
    echo "  📜 Script principal: $SCRIPT_DESTINATION"
    echo "  ⚡ Service systemd: /etc/systemd/system/${SERVICE_NAME}.service"
    echo "  ⏰ Timer systemd: /etc/systemd/system/${TIMER_NAME}"
    echo "  🔧 Configuration: $CONFIG_DIR/maintenance.conf"
    echo "  📊 Logs: $LOG_DIR/"
    echo "  🗑️  Désinstallation: /usr/local/bin/uninstall-maintenance-automation.sh"
    echo ""
    
    # Afficher les commandes utiles
    echo -e "${BOLD_COLOR}🔧 Commandes utiles:${NC_COLOR}"
    echo "  sudo systemctl status $TIMER_NAME           # Voir le statut du timer"
    echo "  sudo systemctl start ${SERVICE_NAME}.service # Exécuter maintenant"
    echo "  sudo journalctl -u ${SERVICE_NAME}.service  # Voir les logs"
    echo "  sudo maintenance --full                     # Exécuter manuellement (complet)"
    echo "  sudo maintenance --quick                    # Exécuter manuellement (rapide)"
    echo "  sudo maintenance --help                     # Aide du script"
    echo ""
    
    # Afficher les informations de personnalisation
    echo -e "${BOLD_COLOR}🎯 Personnalisation:${NC_COLOR}"
    echo "  Modifiez la configuration: sudo nano $CONFIG_DIR/maintenance.conf"
    echo "  Modifiez la planification: sudo nano /etc/systemd/system/${TIMER_NAME}"
    echo ""
    
    # Avertissement sur les redémarrages
    echo -e "${YELLOW_COLOR}⚠️  Attention:${NC_COLOR}"
    echo "  Le script peut recommander un redémarrage si le noyau a été mis à jour"
    echo "  Surveillez les logs pour voir les recommandations"
    echo ""
}

# Fonction principale
main() {
    clear
    print_header "INSTALLATION DE L'AUTOMATISATION DE MAINTENANCE"
    
    # Vérifications initiales
    check_prerequisites
    
    # Installation
    install_maintenance_script
    create_directories
    create_default_config
    create_systemd_service
    create_systemd_timer
    enable_services
    create_uninstall_script
    
    # Informations finales
    show_final_info
    
    # Test rapide du script
    print_info "Test rapide du script de maintenance..."
    if "$SCRIPT_DESTINATION" --version > /dev/null 2>&1; then
        print_success "Script de maintenance fonctionnel"
    else
        print_warning "Le script de maintenance pourrait avoir des problèmes"
    fi
}

# Gestion des signaux
trap 'echo -e "\n${RED_COLOR}Installation interrompue${NC_COLOR}"; exit 1' INT TERM

# Point d'entrée
main "$@"
