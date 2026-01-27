#!/usr/bin/env bash
# ==============================================================================
# SCRIPT: run_tests.sh
# DESCRIPTION: Orchestrateur de tests paranoïaque pour l'architecture hexagonale.
# ==============================================================================

set -euo pipefail

# Couleurs
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${YELLOW}🚀 Démarrage de la suite de tests paranoïaque (Hexagonal)...${NC}"

# 1. Analyse statique (ShellCheck)
echo -e "\n${YELLOW}🔍 Analyse statique (ShellCheck)...${NC}"
if command -v shellcheck >/dev/null; then
    find src/core src/adapters src/config src/main.sh tests -path tests/libs -prune -o \( -name "*.sh" -o -name "*.bash" -o -name "*.bats" \) -print0 | xargs -0 shellcheck
    echo -e "${GREEN}✅ ShellCheck: OK${NC}"
else
    echo -e "${RED}❌ ShellCheck non trouvé. Installation recommandée.${NC}"
    exit 1
fi

# 2. Vérification du formatage (shfmt)
echo -e "\n${YELLOW}🎨 Vérification du formatage (shfmt)...${NC}"
if command -v shfmt >/dev/null; then
    shfmt -d src tests
    echo -e "${GREEN}✅ shfmt: OK${NC}"
else
    echo -e "${YELLOW}⚠️ shfmt non trouvé, saut de l'étape.${NC}"
fi

# 3. Exécution des tests avec Kcov
echo -e "\n${YELLOW}🧪 Exécution des tests avec Kcov...${NC}"
KCOV_DIR="tests/coverage"
mkdir -p "${KCOV_DIR}"

BATS_BIN="tests/libs/bats-core/bin/bats"
if [[ ! -f "${BATS_BIN}" ]]; then
    echo -e "${YELLOW}⚠️ Bats non trouvé dans tests/libs. Lancement du bootstrap...${NC}"
    ./tests/bootstrap.sh
fi

mapfile -t TEST_FILES < <(find tests -path tests/libs -prune -o -name "*.bats" -print)

if command -v kcov >/dev/null; then
    kcov --include-path=src "${KCOV_DIR}" "${BATS_BIN}" "${TEST_FILES[@]}"
    echo -e "${GREEN}✅ Tests et couverture terminés. Rapport dans ${KCOV_DIR}${NC}"
else
    echo -e "${YELLOW}⚠️ Kcov non trouvé, exécution des tests sans couverture.${NC}"
    "${BATS_BIN}" "${TEST_FILES[@]}"
fi

echo -e "\n${GREEN}✨ Tous les tests ont été traités !${NC}"
