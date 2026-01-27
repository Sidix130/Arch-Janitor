#!/usr/bin/env bash
# ============================================================================
# FICHIER: src/core/use_cases/rca_analysis.sh
# RESPONSABILITÉ: Analyse de la cause racine (RCA)
# CONTRAT: Implemente RecoveryPort.perform_rca
# DEPENDANCES: src/core/ports/logger.port.sh, src/core/ports/process.port.sh
# ============================================================================

set -euo pipefail

# ============================================================================
# FONCTIONS PUBLIQUES
# ============================================================================

perform_rca_analysis() {
    local correlation_id="$1"
    
    log_info "Début analyse cause racine" "RCA" "${correlation_id}"
    
    # shellcheck disable=SC2154
    local evidence_dir
    # shellcheck disable=SC2154
    evidence_dir="${POSTMORTEM_DIR}/$(date +%Y%m%d_%H%M%S)"
    safe_mkdir "${evidence_dir}"
    
    _collect_evidences "${evidence_dir}"
    _detect_patterns "${evidence_dir}" "${correlation_id}"
    _generate_report "${evidence_dir}" "${correlation_id}"
    
    log_info "RCA complète: ${evidence_dir}/rca_report.md" "RCA" "${correlation_id}"
    echo "${evidence_dir}"
}

# ============================================================================
# FONCTIONS PRIVÉES
# ============================================================================

_collect_evidences() {
    local dir="$1"
    # Utilisation des commandes système via safe_exec (sera injecté par l'orchestrateur)
    # shellcheck disable=SC2154
    safe_exec journalctl -u antigravity* --since "${RCA_LOG_SINCE}" > "${dir}/systemd.logs" 2>/dev/null || true
    safe_exec journalctl -k --since "${RCA_LOG_SINCE}" | grep -i "antigravity\|electron\|oom" > "${dir}/kernel.logs" 2>/dev/null || true
    safe_exec ps aux --sort=-%mem | head -20 > "${dir}/processes.txt"
    safe_exec free -h > "${dir}/memory.txt"
    safe_exec df -h > "${dir}/disk.txt"
}

_detect_patterns() {
    local dir="$1"
    local cid="$2"
    local patterns=("out of memory" "segmentation fault" "gpu.process" "sandbox")
    
    for pattern in "${patterns[@]}"; do
        if grep -qi "${pattern}" "${dir}"/*.logs 2>/dev/null; then
            log_warn "Pattern détecté: ${pattern}" "RCA" "${cid}"
            log_metric "error_pattern_detected" 1 "pattern=\"${pattern}\""
        fi
    done
}

_generate_report() {
    local dir="$1"
    local cid="$2"
    
    local report
    report="# Rapport RCA Antigravity\nID: ${cid}\nDate: $(date)\n\n"
    report="${report}## Métriques\n$(cat "${dir}/memory.txt" 2>/dev/null || echo "N/A")\n"
    
    safe_write "${report}" "${dir}/rca_report.md"
}
