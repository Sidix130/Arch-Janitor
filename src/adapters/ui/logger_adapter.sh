#!/usr/bin/env bash
# ============================================================================
# FICHIER: src/adapters/ui/logger_adapter.sh
# RESPONSABILITÉ: Implémentation du LoggerPort pour la sortie console et fichiers
# CONTRAT: Implemente LoggerPort
# DEPENDANCES: src/config/environment.sh
# ============================================================================

set -euo pipefail
readonly ADAPTER_DIR
ADAPTER_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# shellcheck source=src/config/environment.sh
source "${ADAPTER_DIR}/../../config/environment.sh" || exit 1

# ============================================================================
# FONCTIONS PUBLIQUES
# ============================================================================

log_info() {
    local message="$1"
    local namespace="${2:-SYSTEM}"
    local correlation_id="${3:-$(uuidgen)}"
    _log "INFO" "${namespace}" "${message}" "${correlation_id}"
}

log_warn() {
    local message="$1"
    local namespace="${2:-SYSTEM}"
    local correlation_id="${3:-$(uuidgen)}"
    _log "WARN" "${namespace}" "${message}" "${correlation_id}"
}

log_error() {
    local message="$1"
    local namespace="${2:-SYSTEM}"
    local correlation_id="${3:-$(uuidgen)}"
    _log "ERROR" "${namespace}" "${message}" "${correlation_id}"
}

log_debug() {
    [[ "${DEBUG:-false}" == "true" ]] || return 0
    local message="$1"
    local namespace="${2:-SYSTEM}"
    local correlation_id="${3:-$(uuidgen)}"
    _log "DEBUG" "${namespace}" "${message}" "${correlation_id}"
}

log_metric() {
    local name="$1"
    local value="$2"
    local labels="${3:-}"
    local ts
    ts=$(date +%s)
    # Implémentation déléguée à l'adapter de métriques si nécessaire, 
    # ici on log juste l'événement
    _log "METRIC" "METRICS" "${name}=${value} ${labels}" "METRIC_${ts}"
}

# ============================================================================
# FONCTIONS PRIVÉES
# ============================================================================

_log() {
    local level="$1"
    local namespace="$2"
    local message="$3"
    local correlation_id="$4"
    local timestamp
    timestamp=$(date -u +"%Y-%m-%dT%H:%M:%S.%3NZ")

    local log_entry
    local host user
    host=$(hostname)
    user=$(whoami)
    # shellcheck disable=SC2154
    log_entry=$(jq -cn \
        --arg ts "${timestamp}" \
        --arg ns "${namespace}" \
        --arg lvl "${level}" \
        --arg msg "${message}" \
        --arg cid "${correlation_id}" \
        --arg host "${host}" \
        --arg user "${user}" \
        --arg app "${APP_NAME}" \
        '{timestamp: $ts, namespace: $ns, level: $lvl, message: $msg, correlation_id: $cid, host: $host, user: $user, application: $app}')

    # Sortie fichiers
    # shellcheck disable=SC2154
    echo "${log_entry}" >> "${LOG_DIR}/sre-rescue.$(date +%Y%m%d).log"
    # shellcheck disable=SC2154
    echo "${log_entry}" >> "${TMP_DIR}/antigravity_emergency.log"

    # Sortie console
    case "${level}" in
        "ERROR") >&2 echo -e "\e[31m❌ [${namespace}] ${message}\e[0m" ;;
        "WARN")  echo -e "\e[33m⚠️  [${namespace}] ${message}\e[0m" ;;
        "INFO")  echo -e "\e[32mℹ️  [${namespace}] ${message}\e[0m" ;;
        "DEBUG") echo -e "\e[36m🐛 [${namespace}] ${message}\e[0m" ;;
        "METRIC") echo -e "\e[35m📊 [${namespace}] ${message}\e[0m" ;;
        *) echo "[${namespace}] ${message}" ;;
    esac
}
