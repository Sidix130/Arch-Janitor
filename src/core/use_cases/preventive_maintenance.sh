#!/usr/bin/env bash
# ============================================================================
# FICHIER: src/core/use_cases/preventive_maintenance.sh
# RESPONSABILITÉ: Maintenance préventive planifiée
# CONTRAT: Implemente RecoveryPort.prevent_recurrence
# DEPENDANCES: src/core/ports/backup.port.sh, src/core/ports/logger.port.sh
# ============================================================================

set -euo pipefail

# ============================================================================
# FONCTIONS PUBLIQUES
# ============================================================================

execute_preventive_maintenance() {
    local correlation_id="$1"
    
    log_info "Début maintenance préventive" "MAINTENANCE" "${correlation_id}"
    
    # 1. Sauvegarde incrémentale
    create_backup "incremental"
    
    # 2. Nettoyage
    _cleanup_logs
    _cleanup_temp_files
    
    # 3. Rotation
    rotate_backups
    
    log_info "Maintenance préventive terminée" "MAINTENANCE" "${correlation_id}"
}

# ============================================================================
# FONCTIONS PRIVÉES
# ============================================================================

_cleanup_logs() {
    log_debug "Nettoyage des logs anciens" "MAINTENANCE"
    # Utilisation de FileSystem adapter via safe_exec
    # shellcheck disable=SC2154
    safe_exec find "${LOG_DIR}" -name "*.log" -mtime +7 -delete 2>/dev/null || true
}

_cleanup_temp_files() {
    log_debug "Nettoyage des fichiers temporaires" "MAINTENANCE"
    # shellcheck disable=SC2154
    safe_exec find "${TMP_DIR}" -name "antigravity_*" -mtime +1 -delete 2>/dev/null || true
}
