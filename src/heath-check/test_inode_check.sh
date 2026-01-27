#!/bin/bash
# Test de la correction Inode pour Arch Janitor

# Couleurs
RED_COLOR='\033[0;31m'
GREEN_COLOR='\033[0;32m'
YELLOW_COLOR='\033[1;33m'
CYAN_COLOR='\033[0;36m'
NC_COLOR='\033[0m'

print_info() { echo -e "  ${CYAN_COLOR}ℹ${NC_COLOR} $1"; }
print_success() { echo -e "  ${GREEN_COLOR}✓${NC_COLOR} $1"; }
print_warning() { echo -e "  ${YELLOW_COLOR}⚠${NC_COLOR} $1"; }
print_error() { echo -e "  ${RED_COLOR}✗${NC_COLOR} $1"; }

check_inodes() {
    local mock_value="$1"
    print_info "Test avec valeur: '$mock_value'"
    
    # Simulation de la logique du script
    local inode_usage="$mock_value"

    if [[ -z "$inode_usage" || ! "$inode_usage" =~ ^[0-9]+$ ]]; then
        print_warning "Impossible de déterminer l'utilisation des inodes de manière fiable."
        print_info "Utilisation des inodes: N/A"
        return 0 # Ce n'est pas une erreur fatale, juste un warning
    else
        if [ "$inode_usage" -gt 90 ]; then
            print_warning "Utilisation des inodes élevée: ${inode_usage}%"
        else
            print_success "Utilisation des inodes: ${inode_usage}%"
        fi
        return 0
    fi
}

echo "=========================================="
echo "Test de la logique Inode"
echo "=========================================="

# 1. Test avec la vraie commande système
echo "--- Test 1: Commande réelle ---"
REAL_VAL=$(df -i / | awk 'NR==2 {print $5}' 2>/dev/null | sed 's/%//' || true)
check_inodes "$REAL_VAL"

# 2. Test avec une valeur valide
echo -e "\n--- Test 2: Valeur valide (45) ---"
check_inodes "45"

# 3. Test avec une valeur invalide (le bug original)
echo -e "\n--- Test 3: Valeur invalide (-) ---"
check_inodes "-"

# 4. Test avec vide
echo -e "\n--- Test 4: Valeur vide ---"
check_inodes ""

echo -e "\n=========================================="
echo "Fin des tests"
