#!/usr/bin/env bash
# ============================================================================
# FICHIER: src/adapters/external_services/redis_adapter.sh
# RESPONSABILITÉ: Interaction avec Redis (avec authentification)
# CONTRAT: Implemente une partie de MonitoringPort (metrics storage)
# DEPENDANCES: src/config/environment.sh
# ============================================================================

set -euo pipefail
readonly REDIS_ADAPTER_DIR
REDIS_ADAPTER_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# shellcheck source=src/config/environment.sh
source "${REDIS_ADAPTER_DIR}/../../config/environment.sh" || exit 1

# ============================================================================
# FONCTIONS PUBLIQUES
# ============================================================================

redis_set_metric() {
    local key="$1"
    local field="$2"
    local value="$3"
    
    local redis_cmd ts
    redis_cmd=$(_get_redis_cmd)
    ts=$(date +%s)
    
    # shellcheck disable=SC2086
    ${redis_cmd} HSET "${key}" "${field}" "${value}" "timestamp" "${ts}" >/dev/null 2>&1 || return 1
}

# ============================================================================
# FONCTIONS PRIVÉES
# ============================================================================

_get_redis_cmd() {
    local cmd="redis-cli"
    if [[ -n "${REDIS_PASSWORD:-}" ]]; then
        # Utilisation de REDISCLI_AUTH pour éviter d'exposer le mot de passe dans ps
        export REDISCLI_AUTH="${REDIS_PASSWORD}"
    fi
    echo "${cmd}"
}
