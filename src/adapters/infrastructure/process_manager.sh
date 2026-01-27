#!/usr/bin/env bash
# ============================================================================
# FICHIER: src/adapters/infrastructure/process_manager.sh
# RESPONSABILITÉ: Gestion des processus système
# CONTRAT: Implemente ProcessPort
# DEPENDANCES: src/config/environment.sh, src/adapters/infrastructure/system_commands.sh
# ============================================================================

# shellcheck disable=SC2310
set -euo pipefail
readonly PROCESS_ADAPTER_DIR
PROCESS_ADAPTER_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# shellcheck source=src/config/environment.sh
source "${PROCESS_ADAPTER_DIR}/../../config/environment.sh" || exit 1
# shellcheck source=src/adapters/infrastructure/system_commands.sh
source "${PROCESS_ADAPTER_DIR}/system_commands.sh" || exit 1

# ============================================================================
# FONCTIONS PUBLIQUES
# ============================================================================

stop_process() {
    local process_name="$1"
    local signal="${2:-TERM}"
    
    local running=true
    is_process_running "${process_name}" || running=false
    if [[ "${running}" == "true" ]]; then
        safe_exec pkill "-${signal}" -f "${process_name}" 2>/dev/null || true
    fi
}

start_process() {
    local command="$1"
    # shellcheck disable=SC2091
    $(${command} &)
}

is_process_running() {
    local process_name="$1"
    safe_exec pgrep -f "${process_name}" >/dev/null 2>&1
}

wait_for_stop() {
    local process_name="$1"
    local timeout="${2:-10}"
    
    local running=true
    is_process_running "${process_name}" || running=false
    while [[ "${timeout}" -gt 0 ]] && [[ "${running}" == "true" ]]; do
        sleep 1
        timeout=$((timeout-1))
        running=true
        is_process_running "${process_name}" || running=false
    done
    
    local running=true
    is_process_running "${process_name}" || running=false
    [[ "${running}" == "false" ]]
}
