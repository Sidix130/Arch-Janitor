#!/usr/bin/env bash
# ==============================================================================
# RUNNER: run_tests.sh
# DESCRIPTION: Orchestrateur de tests paranoïaque avec couverture.
# ==============================================================================

set -euo pipefail

# Couleurs
RED='\e[31m'
GREEN='\e[32m'
YELLOW='\e[33m'
NC='\e[0m'

echo -e "${YELLOW}🚀 Démarrage de la suite de tests paranoïaque...${NC}"

# 1. Analyse Statique (ShellCheck)
echo -e "\n🔍 ${YELLOW}Analyse statique (ShellCheck)...${NC}"
if command -v shellcheck &>/dev/null; then
    shellcheck src/repair/*.sh tests/*.bash tests/repair/*.bats
    echo -e "${GREEN}✅ ShellCheck: OK${NC}"
else
    echo -e "${RED}⚠️ ShellCheck non trouvé, saut de l'étape.${NC}"
fi

# 2. Vérification du Formatage (shfmt)
echo -e "\n🎨 ${YELLOW}Vérification du formatage (shfmt)...${NC}"
if command -v shfmt &>/dev/null; then
    shfmt -d .
    echo -e "${GREEN}✅ Formatage: OK${NC}"
else
    echo -e "${RED}⚠️ shfmt non trouvé, saut de l'étape.${NC}"
fi

# 3. Exécution des Tests avec Couverture (Kcov)
echo -e "\n🧪 ${YELLOW}Exécution des tests avec Kcov...${NC}"
REPORTS_DIR="docs/reports/coverage"
mkdir -p "$REPORTS_DIR"

if command -v kcov &>/dev/null; then
    kcov --include-path=./src/repair \
         --exclude-path=./tests \
         "$REPORTS_DIR" \
         ./tests/libs/bats-core/bin/bats tests/repair/
else
    echo -e "${RED}⚠️ Kcov non trouvé, exécution des tests sans couverture.${NC}"
    ./tests/libs/bats-core/bin/bats tests/repair/
fi

# 4. Vérification des Seuils de Couverture
if [[ -f "$REPORTS_DIR/kcov-merged/coverage.json" ]]; then
    COVERAGE=$(jq '.percent_covered | tonumber' "$REPORTS_DIR/kcov-merged/coverage.json")
    THRESHOLD=95
    echo -e "\n📊 ${YELLOW}Couverture actuelle : ${COVERAGE}% (Seuil : ${THRESHOLD}%)${NC}"
    
    if (( $(echo "$COVERAGE < $THRESHOLD" | bc -l) )); then
        echo -e "${RED}❌ ÉCHEC : La couverture est inférieure au seuil de sécurité !${NC}"
        exit 1
    else
        echo -e "${GREEN}✅ Couverture: OK${NC}"
    fi
fi

echo -e "\n${GREEN}✨ Tous les tests ont réussi avec succès !${NC}"
