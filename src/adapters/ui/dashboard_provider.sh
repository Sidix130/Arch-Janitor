#!/usr/bin/env bash
# ============================================================================
# FICHIER: src/adapters/ui/dashboard_provider.sh
# RESPONSABILITÉ: Fournit les données du dashboard de manière sécurisée
# CONTRAT: Implemente une partie de MonitoringPort
# DEPENDANCES: src/config/environment.sh, src/adapters/infrastructure/file_system.sh
# ============================================================================

set -euo pipefail
readonly DASHBOARD_ADAPTER_DIR
DASHBOARD_ADAPTER_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# shellcheck source=src/config/environment.sh
source "${DASHBOARD_ADAPTER_DIR}/../../config/environment.sh" || exit 1
# shellcheck source=src/adapters/infrastructure/file_system.sh
source "${DASHBOARD_ADAPTER_DIR}/../infrastructure/file_system.sh" || exit 1

# ============================================================================
# FONCTIONS PUBLIQUES
# ============================================================================

publish_dashboard_data() {
    local status="$1"
    local metrics_json="$2"
    local history_json="$3"
    
    local ts
    ts=$(date -Iseconds)
    local dashboard_json
    dashboard_json=$(jq -n \
        --arg status "${status}" \
        --arg ts "${ts}" \
        --argjson metrics "${metrics_json}" \
        --argjson history "${history_json}" \
        '{status: $status, last_update: $ts, metrics: $metrics, remediation_history: $history}')
    
    # shellcheck disable=SC2154
    safe_write "${dashboard_json}" "${TMP_DIR}/antigravity_dashboard.json" "${SENSITIVE_FILE_PERM}"
    
    # Note: Le serveur Netcat a été supprimé pour des raisons de sécurité.
    # Les données sont maintenant publiées dans un fichier sécurisé.
}
