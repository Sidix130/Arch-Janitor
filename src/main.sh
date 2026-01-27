#!/usr/bin/env bash
# ============================================================================
# FICHIER: src/main.sh
# RESPONSABILITÉ: Point d'entrée unique et orchestrateur léger
# ============================================================================

set -euo pipefail
readonly MAIN_DIR
MAIN_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# 1. Chargement de la Configuration
# shellcheck source=src/config/environment.sh
source "${MAIN_DIR}/config/environment.sh"
# shellcheck source=src/config/security_policies.sh
source "${MAIN_DIR}/config/security_policies.sh"
# shellcheck source=src/config/thresholds.sh
source "${MAIN_DIR}/config/thresholds.sh"

# 2. Chargement des Adapters (Infrastructure & UI)
# shellcheck source=src/adapters/infrastructure/system_commands.sh
source "${MAIN_DIR}/adapters/infrastructure/system_commands.sh"
# shellcheck source=src/adapters/infrastructure/file_system.sh
source "${MAIN_DIR}/adapters/infrastructure/file_system.sh"
# shellcheck source=src/adapters/infrastructure/process_manager.sh
source "${MAIN_DIR}/adapters/infrastructure/process_manager.sh"
# shellcheck source=src/adapters/external_services/redis_adapter.sh
source "${MAIN_DIR}/adapters/external_services/redis_adapter.sh"
# shellcheck source=src/adapters/external_services/metrics_exporter.sh
source "${MAIN_DIR}/adapters/external_services/metrics_exporter.sh"
# shellcheck source=src/adapters/ui/logger_adapter.sh
source "${MAIN_DIR}/adapters/ui/logger_adapter.sh"
# shellcheck source=src/adapters/ui/cli_parser.sh
source "${MAIN_DIR}/adapters/ui/cli_parser.sh"
# shellcheck source=src/adapters/ui/dashboard_provider.sh
source "${MAIN_DIR}/adapters/ui/dashboard_provider.sh"

# 3. Chargement des Use Cases (Core)
# shellcheck source=src/core/use_cases/rca_analysis.sh
source "${MAIN_DIR}/core/use_cases/rca_analysis.sh"
# shellcheck source=src/core/use_cases/graceful_recovery.sh
source "${MAIN_DIR}/core/use_cases/graceful_recovery.sh"
# shellcheck source=src/core/use_cases/preventive_maintenance.sh
source "${MAIN_DIR}/core/use_cases/preventive_maintenance.sh"

# ============================================================================
# INITIALISATION & SÉCURITÉ
# ============================================================================

_initialize() {
    check_privileges
    
    # Création de l'arborescence si nécessaire
    # shellcheck disable=SC2154
    safe_mkdir "${LOG_DIR}"
    # shellcheck disable=SC2154
    safe_mkdir "${BACKUP_DIR}"
    # shellcheck disable=SC2154
    safe_mkdir "${POSTMORTEM_DIR}"
    # shellcheck disable=SC2154
    safe_mkdir "${METRICS_DIR}"
    # shellcheck disable=SC2154
    safe_mkdir "${TMP_DIR}"
}

# ============================================================================
# MAIN
# ============================================================================

main() {
    _initialize
    
    local mode
    mode=$(parse_cli_args "$@")
    
    local ts uuid_val
    ts=$(date +%s)
    uuid_val=$(uuidgen)
    local correlation_id
    correlation_id="ORCH_${ts}_${uuid_val}"
    
    log_info "Démarrage Antigravity SRE en mode: ${mode}" "MAIN" "${correlation_id}"
    
    case "${mode}" in
        "full_recovery")
            execute_graceful_recovery "${correlation_id}"
            ;;
        "quick_fix")
            # Implémentation simplifiée pour l'exemple
            log_info "Exécution Quick Fix" "MAIN" "${correlation_id}"
            stop_process "antigravity"
            safe_rm "${HOME}/.config/Antigravity/GPUCache"
            start_process "/usr/bin/antigravity --no-sandbox"
            ;;
        "preventive_maintenance")
            execute_preventive_maintenance "${correlation_id}"
            ;;
        "health_check")
            # Logique de health check
            local running=true
            # shellcheck disable=SC2310
            is_process_running "antigravity" || running=false
            if [[ "${running}" == "false" ]]; then
                log_warn "Processus non trouvé, lancement récupération" "MAIN" "${correlation_id}"
                execute_graceful_recovery "${correlation_id}"
            fi
            ;;
        "dashboard")
            # Publication des métriques pour le dashboard
            publish_dashboard_data "operational" "{}" "[]"
            ;;
        *)
            log_error "Mode inconnu: ${mode}" "MAIN" "${correlation_id}"
            exit 1
            ;;
    esac
    
    log_info "Opération terminée avec succès" "MAIN" "${correlation_id}"
}

# Lancement
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi
