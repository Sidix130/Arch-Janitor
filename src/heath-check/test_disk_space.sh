#!/bin/bash
# Test rapide de la fonction check_disk_space corrigée

# Couleurs
RED_COLOR='\033[0;31m'
GREEN_COLOR='\033[0;32m'
YELLOW_COLOR='\033[1;33m'
CYAN_COLOR='\033[0;36m'
NC_COLOR='\033[0m'

ERRORS_COUNT=0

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

echo "=========================================="
echo "Test de la fonction check_disk_space()"
echo "=========================================="
echo ""

# Test 1: Afficher la sortie de df
echo "Test 1: Sortie brute de df /"
df / | awk 'NR==2 {print "  Espace disponible (colonne $4): " $4 " KB"}'
echo ""

# Test 2: Tester la fonction
echo "Test 2: Exécution de check_disk_space()"
if check_disk_space; then
    echo -e "${GREEN_COLOR}✓ Fonction exécutée avec succès${NC_COLOR}"
    EXIT_CODE=0
else
    echo -e "${RED_COLOR}✗ Fonction a retourné une erreur${NC_COLOR}"
    EXIT_CODE=1
fi

echo ""
echo "=========================================="
echo "Résultat: Code de sortie = $EXIT_CODE"
echo "=========================================="

exit $EXIT_CODE
