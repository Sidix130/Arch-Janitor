#!/bin/bash
# Script de nettoyage système pour Arch Linux
# Créé le $(date +%Y-%m-%d)
# Auteur: Assistant IA

# Couleurs pour une meilleure lisibilité
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Fonction pour afficher les étapes
print_step() {
    echo -e "\n${BLUE}==> $1${NC}"
}

# Fonction pour afficher un message de succès
print_success() {
    echo -e "${GREEN}[SUCCÈS]${NC} $1"
}

# Fonction pour afficher un avertissement
print_warning() {
    echo -e "${YELLOW}[ATTENTION]${NC} $1"
}

# Fonction pour afficher une erreur
print_error() {
    echo -e "${RED}[ERREUR]${NC} $1"
}

# Vérifier si l'utilisateur est root
if [ "$EUID" -eq 0 ]; then
    print_error "Ce script ne doit pas être exécuté en tant que root."
    exit 1
fi

# Créer un fichier de log
LOG_FILE="$HOME/arch_cleaner_$(date +%Y%m%d_%H%M%S).log"
echo "Journal du nettoyage système - $(date)" > "$LOG_FILE"

exec > >(tee -a "$LOG_FILE") 2>&1

# Afficher l'espace disque avant le nettoyage
print_step "Espace disque avant le nettoyage"
df -h /

# 1. Nettoyage du cache des paquets
print_step "Nettoyage du cache des paquets"
sudo pacman -Scc --noconfirm
if [ $? -eq 0 ]; then
    print_success "Cache des paquets nettoyé avec succès"
else
    print_warning "Échec du nettoyage du cache des paquets"
fi

# 2. Suppression des paquets orphelins
print_step "Recherche et suppression des paquets orphelins"
ORPHANS=$(pacman -Qtdq 2>/dev/null)
if [ -n "$ORPHANS" ]; then
    echo "Paquets orphelins trouvés :"
    echo "$ORPHANS"
    sudo pacman -Rns --noconfirm $ORPHANS
    print_success "Paquets orphelins supprimés"
else
    print_success "Aucun paquet orphelin trouvé"
fi

# 3. Nettoyage du cache utilisateur
print_step "Nettoyage du cache utilisateur"

# Liste des dossiers de cache à nettoyer
CACHE_DIRS=(
    "$HOME/.cache/thumbnails"
    "$HOME/.cache/mozilla/firefox/*/cache2"
    "$HOME/.cache/google-chrome/*/Cache"
    "$HOME/.cache/pip"
    "$HOME/.cache/yay"
    "$HOME/.cache/go-build"
    "$HOME/.cache/mesa_shader_cache_db"
    "$HOME/.cache/rofi-entry-history.txt"
    "$HOME/.cache/typescript"
    "$HOME/.cache/nvim"
)

for dir in "${CACHE_DIRS[@]}"; do
    if [ -e $dir ] || [ -f $dir ]; then
        echo "Nettoyage de $dir"
        rm -rf $dir
    fi
done
print_success "Cache utilisateur nettoyé"

# 4. Nettoyage des fichiers temporaires
print_step "Nettoyage des fichiers temporaires"
sudo rm -rf /tmp/*
sudo rm -rf /var/tmp/*
print_success "Fichiers temporaires supprimés"

# 5. Nettoyage des journaux système
print_step "Nettoyage des journaux système"
sudo journalctl --vacuum-time=3d
print_success "Journaux système nettoyés"

# 6. Nettoyage des fichiers de configuration obsolètes
print_step "Nettoyage des fichiers de configuration obsolètes"
find "$HOME" -name "*~" -delete
find "$HOME" -name "*.swp" -delete
find "$HOME" -name "*.swo" -delete
print_success "Fichiers temporaires utilisateur nettoyés"

# 7. Nettoyage du cache pacman
print_step "Nettoyage du cache pacman"
paccache -r
paccache -ruk0
print_success "Cache pacman nettoyé"

# 8. Nettoyage des paquets inutilisés
print_step "Recherche de paquets inutilisés"
UNUSED=$(pacman -Qdtq)
if [ -n "$UNUSED" ]; then
    echo "Paquets potentiellement inutilisés :"
    echo "$UNUSED"
    read -p "Voulez-vous supprimer ces paquets ? [o/N] " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Oo]$ ]]; then
        sudo pacman -Rns --noconfirm $UNUSED
        print_success "Paquets inutilisés supprimés"
    else
        print_warning "Suppression des paquets inutilisés annulée"
    fi
else
    print_success "Aucun paquet inutilisé trouvé"
fi

# Afficher l'espace disque après le nettoyage
print_step "Espace disque après le nettoyage"
df -h /

# Fin du script
print_step "Nettoyage terminé !"
echo "Journal complet disponible dans: $LOG_FILE"

exit 0
