#!/usr/bin/env bash
# ============================================================================
# FICHIER: src/adapters/infrastructure/file_system.sh
# RESPONSABILITÉ: Opérations sur le système de fichiers
# CONTRAT: Implemente une partie de BackupPort et RecoveryPort
# DEPENDANCES: src/config/environment.sh, src/adapters/infrastructure/system_commands.sh
# ============================================================================

set -euo pipefail
readonly FS_ADAPTER_DIR
FS_ADAPTER_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# shellcheck source=src/config/environment.sh
source "${FS_ADAPTER_DIR}/../../config/environment.sh" || exit 1
# shellcheck source=src/adapters/infrastructure/system_commands.sh
source "${FS_ADAPTER_DIR}/system_commands.sh" || exit 1

# ============================================================================
# FONCTIONS PUBLIQUES
# ============================================================================

safe_mkdir() {
    local path="$1"
    local perm="${2:-${DEFAULT_DIR_PERM}}"
    safe_exec mkdir -p "${path}"
    safe_exec chmod "${perm}" "${path}"
}

safe_rm() {
    local path="$1"
    [[ -e "${path}" ]] && safe_exec rm -rf "${path}"
}

safe_write() {
    local content="$1"
    local target="$2"
    local perm="${3:-${DEFAULT_FILE_PERM}}"
    
    echo "${content}" > "${target}"
    safe_exec chmod "${perm}" "${target}"
}

backup_dir() {
    local source="$1"
    local target="$2"
    safe_exec rsync -a "${source}/" "${target}/"
}

create_backup() {
    local type="$1"
    local timestamp
    timestamp=$(date +%Y%m%d_%H%M%S)
    # shellcheck disable=SC2154
    local target="${BACKUP_DIR}/${type}/${timestamp}"
    
    safe_mkdir "${target}"
    # Logique simplifiée pour l'exemple
    if [[ -d "${HOME}/.config/Antigravity" ]]; then
        backup_dir "${HOME}/.config/Antigravity" "${target}/config"
    fi
    echo "${target}"
}

rotate_backups() {
    log_info "Rotation des sauvegardes" "BACKUP"
    # shellcheck disable=SC2154,SC2310
    safe_exec find "${BACKUP_DIR}" -type d -mtime +30 -exec rm -rf {} \; 2>/dev/null || true
}
