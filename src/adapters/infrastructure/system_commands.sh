#!/usr/bin/env bash
# ============================================================================
# FICHIER: src/adapters/infrastructure/system_commands.sh
# RESPONSABILITÉ: Exécution sécurisée des commandes système
# ============================================================================

set -euo pipefail
readonly INFRA_DIR
INFRA_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# shellcheck source=src/config/security_policies.sh
source "${INFRA_DIR}/../../config/security_policies.sh" || exit 1

# ============================================================================
# FONCTIONS PUBLIQUES
# ============================================================================

ensure_root() {
    if [[ "${EUID}" -ne 0 ]]; then
        echo "❌ Cette opération nécessite des privilèges root." >&2
        exit 1
    fi
}

check_privileges() {
    # shellcheck disable=SC2154
    if [[ "${ALLOW_ROOT_EXECUTION}" == "false" ]] && [[ "${EUID}" -eq 0 ]]; then
        echo "❌ Sécurité: L'exécution en root est interdite par la politique actuelle." >&2
        exit 1
    fi
}

safe_exec() {
    local cmd="$1"
    shift
    
    _validate_command "${cmd}"
    "${cmd}" "$@"
}

# ============================================================================
# FONCTIONS PRIVÉES
# ============================================================================

_validate_command() {
    local cmd="$1"
    local found=false
    # shellcheck disable=SC2154
    for allowed in "${ALLOWED_COMMANDS[@]}"; do
        if [[ "${cmd}" == "${allowed}" ]]; then
            found=true
            break
        fi
    done
    
    if [[ "${found}" == "false" ]]; then
        echo "❌ Sécurité: Commande non autorisée: ${cmd}" >&2
        exit 1
    fi
}
