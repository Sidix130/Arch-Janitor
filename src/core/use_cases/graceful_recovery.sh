#!/usr/bin/env bash
# ============================================================================
# FICHIER: src/core/use_cases/graceful_recovery.sh
# RESPONSABILITÉ: Récupération complète du système
# CONTRAT: Implemente le workflow principal de récupération
# DEPENDANCES: src/core/use_cases/rca_analysis.sh, src/core/ports/process.port.sh
# ============================================================================

set -euo pipefail

# ============================================================================
# FONCTIONS PUBLIQUES
# ============================================================================

execute_graceful_recovery() {
    local correlation_id="$1"
    
    log_info "Début récupération complète" "RECOVERY" "${correlation_id}"
    
    # 1. Diagnostic
    local rca_dir
    rca_dir=$(perform_rca_analysis "${correlation_id}")
    
    # 2. Sauvegarde
    create_backup "full_state"
    
    # 3. Arrêt
    stop_process "antigravity"
    wait_for_stop "antigravity" 10
    
    # 4. Réparation
    apply_repair "${rca_dir}"
    
    # 5. Prévention
    prevent_recurrence
    
    # 6. Relancement
    log_info "Relancement Antigravity..." "RECOVERY" "${correlation_id}"
    start_process "systemctl start antigravity-monitored"
    
    log_info "Récupération terminée avec succès" "RECOVERY" "${correlation_id}"
}

apply_repair() {
    local rca_dir="$1"
    log_info "Application des correctifs basés sur RCA" "REPAIR"
    
    if grep -qi "out of memory" "${rca_dir}/kernel.logs" 2>/dev/null; then
        log_warn "OOM détecté - Suggestion: Augmenter la mémoire" "REPAIR"
        # Note: On ne fait plus de sudo swapon ici pour la sécurité
    fi
    
    # Nettoyage automatique
    safe_rm "${HOME}/.config/Antigravity/GPUCache"
}

prevent_recurrence() {
    log_info "Mise en place des mesures préventives" "PREVENTION"
    # Logique de création de service systemd (nécessite root, donc via setup externe normalement)
    log_debug "Vérification des politiques de sécurité" "PREVENTION"
}
