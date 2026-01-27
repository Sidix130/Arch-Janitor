#!/usr/bin/env bash
# ============================================================================
# FICHIER: src/adapters/ui/cli_parser.sh
# RESPONSABILITÉ: Gestion des arguments de la ligne de commande
# CONTRAT: Fournit parse_cli_args()
# DEPENDANCES: src/config/environment.sh
# ============================================================================

set -euo pipefail
readonly CLI_DIR
CLI_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# shellcheck source=src/config/environment.sh
source "${CLI_DIR}/../../config/environment.sh" || exit 1

# ============================================================================
# FONCTIONS PUBLIQUES
# ============================================================================

parse_cli_args() {
    local mode="full_recovery"
    
    # shellcheck disable=SC2154
    while [[ $# -gt 0 ]]; do
        case $1 in
            --quick|-q) mode="quick_fix" ;;
            --preventive|-p) mode="preventive_maintenance" ;;
            --health|-h) mode="health_check" ;;
            --dashboard|-d) mode="dashboard" ;;
            --version|-v) echo "Antigravity SRE Rescue v${VERSION}"; exit 0 ;;
            *) echo "Option invalide: $1" >&2; exit 1 ;;
        esac
        shift
    done
    
    echo "${mode}"
}
