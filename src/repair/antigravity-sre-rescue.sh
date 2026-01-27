#!/usr/bin/env bash
# ==============================================================================
# SCRIPT: antigravity-sre-rescue.sh
# VERSION: 3.0.0
# ARCHITECTURE: Hexagonale/Monolithique
# PRINCIPES: SRE, DevOps, Idempotence, Réversibilité, Observabilité
# ==============================================================================

set -euo pipefail
IFS=$'\n\t'
export ANTIGRAVITY_ROOT="${ANTIGRAVITY_ROOT:-}"

# ==============================================================================
# PORTS (Interface définie par les besoins métier)
# Architecture hexagonale - Ports d'entrée/sortie
# ==============================================================================

# Ports métier (ce que le système DOIT faire)
# readonly BUSINESS_PORTS=(
#     "ARRETER_PROPREMENT"
#     "SAUVEGARDER_ETAT"
#     "DIAGNOSTIQUER"
#     "NETTOYER_CACHES"
#     "REPARER_CONFIG"
#     "RELANCER_APPLI"
#     "MONITORER_SANTE"
#     "PREVENIR_RECIDIVE"
# )
# export BUSINESS_PORTS (Arrays cannot be exported in a portable way)

# Ports techniques (comment on l'implémente)
# readonly TECHNICAL_PORTS=(
#     "LOG_OBSERVABILITY"
#     "METRICS_TELEMETRY"
#     "BACKUP_RESTORE"
#     "PROCESS_MANAGEMENT"
#     "CONFIG_MANAGEMENT"
#     "HEALTH_CHECK"
#     "AUTO_REMEDIATION"
# )
# export TECHNICAL_PORTS

# ==============================================================================
# ADAPTERS (Implémentations concrètes pour Arch Linux)
# Architecture hexagonale - Adaptateurs vers technologies
# ==============================================================================

# ------------------------------------------------------------------------------
# Adapter: Logging & Observabilité (SRE Principle: Monitoring)
# ------------------------------------------------------------------------------
Logger() {
    local namespace=$1 level=$2 message=$3
    local correlation_id
    correlation_id=${4:-$(uuidgen)}
    local timestamp
    timestamp=$(date -u +"%Y-%m-%dT%H:%M:%S.%3NZ")
    local log_entry
    
    # Format structuré pour ingestion ELK/Loki
    local host user
    host=$(hostname)
    user=$(whoami)
    log_entry=$(jq -cn \
        --arg ts "${timestamp}" \
        --arg ns "${namespace}" \
        --arg lvl "${level}" \
        --arg msg "${message}" \
        --arg cid "${correlation_id}" \
        --arg host "${host}" \
        --arg user "${user}" \
        --arg app "Antigravity-SRE" \
        '{
            timestamp: $ts,
            namespace: $ns,
            level: $lvl,
            message: $msg,
            correlation_id: $cid,
            host: $host,
            user: $user,
            application: $app,
            environment: "production"
        }' 2>/dev/null || echo "[${timestamp}][${level}][${namespace}] ${message}")
    
    # Écriture multi-sorties (principe SRE: redundant logging)
    echo "${log_entry}" >> "${ANTIGRAVITY_ROOT}/var/log/antigravity/sre-rescue.$(date +%Y%m%d).log"
    echo "${log_entry}" >> "${ANTIGRAVITY_ROOT}/tmp/antigravity_emergency.log"
    
    # Journal système (pour integration avec systemd)
    logger -t "antigravity-sre[$$]" -p "user.${level}" "${namespace}: ${message}"
    
    # Sortie console avec couleurs
    case "${level}" in
        "ERROR") >&2 echo -e "\e[31m❌ [${namespace}] ${message}\e[0m" ;;
        "WARN")  echo -e "\e[33m⚠️  [${namespace}] ${message}\e[0m" ;;
        "INFO")  echo -e "\e[32mℹ️  [${namespace}] ${message}\e[0m" ;;
        "DEBUG") [[ ${DEBUG:-false} == "true" ]] && echo -e "\e[36m🐛 [${namespace}] ${message}\e[0m" ;;
        "METRIC") echo -e "\e[35m📊 [${namespace}] ${message}\e[0m" ;;
        *) echo -e "[${namespace}] ${message}" ;;
    esac
    
    # Export pour dashboards temps-réel
    local ts_metrics
    ts_metrics=$(date +%s)
    echo "${ts_metrics},${level},${namespace}" >> "${ANTIGRAVITY_ROOT}/tmp/antigravity_metrics.csv"
}

# ------------------------------------------------------------------------------
# Adapter: Télémétrie & Métriques (SRE Principle: Measurement)
# ------------------------------------------------------------------------------
Metrics() {
    local metric_name=$1 value=$2 labels=${3:-}
    local metric_entry
    
    # Format OpenMetrics/Prometheus
    local metric_slug
    metric_slug=$(echo "${metric_name}" | tr '[:upper:]' '[:lower:]' | tr ' ' '_')
    metric_entry="antigravity_sre_${metric_slug}"
    [[ -n "${labels}" ]] && metric_entry="${metric_entry}{${labels}}"
    metric_entry="${metric_entry} ${value}"
    
    echo "${metric_entry}" >> "${ANTIGRAVITY_ROOT}/var/lib/node_exporter/textfile_collector/antigravity.prom"
    
    # Pour dashboard temps-réel
    local ts
    ts=$(date +%s)
    redis-cli -x HMSET "antigravity:metrics:$(date +%Y%m%d)" \
        "${metric_name}" "${value}" \
        "timestamp" "${ts}" >/dev/null 2>&1 || true
    
    Logger "METRICS" "METRIC" "${metric_name}=${value}" "METRIC_${ts}"
}

# ------------------------------------------------------------------------------
# Adapter: Gestion des processus (SRE Principle: Automation)
# ------------------------------------------------------------------------------
ProcessManager() {
    local action=$1 process_name=$2
    local pids
    
    case "${action}" in
        "graceful_stop")
            Logger "PROCESS" "INFO" "Arrêt gracieux de ${process_name}"
            
            # Signal SIGTERM puis SIGKILL après délai
            if pgrep -f "${process_name}" >/dev/null; then
                pkill -f "${process_name}" 2>/dev/null
                
                # Attente avec timeout (principe SRE: timeboxed operations)
                local timeout=10
                while [[ "${timeout}" -gt 0 ]] && pgrep -f "${process_name}" >/dev/null; do
                    sleep 1
                    timeout=$((timeout-1))
                    Logger "PROCESS" "DEBUG" "Attente arrêt: ${timeout} secondes restantes"
                done
                
                # Force kill si nécessaire
                if pgrep -f "${process_name}" >/dev/null; then
                    Logger "PROCESS" "WARN" "Forçage arrêt de ${process_name}"
                    local pids_to_kill
                    pids_to_kill=$(pgrep -f "${process_name}")
                    # shellcheck disable=SC2086
                    command kill -9 ${pids_to_kill} 2>/dev/null
                    Metrics "process_force_kills" 1 "process=\"${process_name}\""
                fi
            fi
            ;;
            
        "ensure_stopped")
            pids=$(pgrep -f "${process_name}" || echo "")
            if [[ -n "${pids}" ]]; then
                # shellcheck disable=SC2086
                command kill -9 ${pids} 2>/dev/null
                Logger "PROCESS" "INFO" "Processus ${process_name} stoppé"
            fi
            ;;
            
        "monitor")
            # Vérification continue de santé
            while true; do
                if ! pgrep -f "${process_name}" >/dev/null; then
                    Logger "PROCESS" "ERROR" "Processus ${process_name} arrêté inopinément"
                    Metrics "process_crashes" 1 "process=\"${process_name}\""
                    # Auto-remediation
                    ProcessManager "graceful_stop" "${process_name}"
                    return 1
                fi
                sleep 5
            done
            ;;
        *)
            Logger "PROCESS" "ERROR" "Action inconnue: ${action}"
            return 1
            ;;
    esac
}

# ==============================================================================
# USE CASES (Logique métier - Hexagonal Core)
# ==============================================================================

# ------------------------------------------------------------------------------
# Use Case: Diagnostic et RCA (Root Cause Analysis)
# ------------------------------------------------------------------------------
# shellcheck disable=SC2312
PerformRCA() {
    local correlation_id="${1:-"unknown"}"
    local evidence_dir
    evidence_dir="${ANTIGRAVITY_ROOT}/var/lib/antigravity/postmortem/$(date +%Y%m%d_%H%M%S)"
    mkdir -p "${evidence_dir}"
    
    Logger "RCA" "INFO" "Début analyse cause racine" "${correlation_id}"
    
    # 1. Collecte d'évidences
    journalctl -u antigravity* --since "1 hour ago" > "${evidence_dir}/systemd.logs" 2>/dev/null
    journalctl -k --since "1 hour ago" | grep -i "antigravity\|electron\|oom" > "${evidence_dir}/kernel.logs" 2>/dev/null
    ps aux --sort=-%mem | head -20 > "${evidence_dir}/processes.txt"
    free -h > "${evidence_dir}/memory.txt"
    df -h /tmp /home > "${evidence_dir}/disk.txt"
    lsof -p "$(pgrep -f antigravity 2>/dev/null || echo "0")" 2>/dev/null > "${evidence_dir}/open_files.txt" || true
    ls -la ~/.config/Antigravity/ > "${evidence_dir}/config_state.txt" 2>/dev/null
    
    # 2. Détection patterns d'erreur
    local error_patterns=(
        "out of memory"
        "segmentation fault"
        "gpu.process"
        "sandbox"
        "signal 11"
        "exit code 132"
    )
    
    for pattern in "${error_patterns[@]}"; do
        if grep -qi "${pattern}" "${evidence_dir}"/*.logs 2>/dev/null; then
            Logger "RCA" "WARN" "Pattern détecté: ${pattern}" "${correlation_id}"
            Metrics "error_pattern_detected" 1 "pattern=\"${pattern}\""
        fi
    done
    
    # 3. Génération rapport RCA
    cat > "${evidence_dir}/rca_report.md" <<EOF
# Rapport RCA Antigravity
ID: ${correlation_id}
Date: $(date)

## Métriques au moment du crash
$(cat "${evidence_dir}/memory.txt" 2>/dev/null || echo "N/A")

## Processus suspects
$(tail -10 "${evidence_dir}/processes.txt" 2>/dev/null || echo "N/A")

## Patterns d'erreur détectés
$(grep -i "error\|fail\|crash" "${evidence_dir}/systemd.logs" 2>/dev/null | tail -5 || echo "N/A")

## Recommandations
1. $( [[ -f ~/.config/Antigravity/GPUCache ]] && echo "GPU Cache présent - Nettoyage recommandé" )
2. $( [[ $(du -sh ~/.config/Antigravity 2>/dev/null | cut -f1 | sed 's/[^0-9]//g') -gt 500 ]] && echo "Configuration > 500MB - Taille suspecte" )
3. $( [[ $(grep -c "out of memory" "${evidence_dir}/kernel.logs" 2>/dev/null) -gt 0 ]] && echo "OOM détecté - Augmenter swap/mémoire" )

## Actions préventives
- [ ] Augmenter swap à 4GB
- [ ] Mise à jour mesa/nvidia
- [ ] Désactiver extensions problématiques
EOF
    
    Logger "RCA" "INFO" "RCA complète: ${evidence_dir}/rca_report.md" "${correlation_id}"
    echo "${evidence_dir}"
}

# ------------------------------------------------------------------------------
# Use Case: Backup réversible avec versioning
# ------------------------------------------------------------------------------
BackupState() {
    local backup_type=$1
    local backup_root="${ANTIGRAVITY_ROOT}/var/backups/antigravity"
    local timestamp backup_dir
    timestamp=$(date +%Y%m%d_%H%M%S)
    backup_dir="${backup_root}/${backup_type}/${timestamp}"
    
    mkdir -p "${backup_dir}"
    
    case "${backup_type}" in
        "full_state")
            Logger "BACKUP" "INFO" "Sauvegarde état complet"
            
            # 1. Configuration utilisateur
            if [[ -d ~/.config/Antigravity ]]; then
                rsync -a --info=progress2 ~/.config/Antigravity/ "${backup_dir}/config/"
                local config_size
                config_size=$(du -sb "${backup_dir}/config" | cut -f1)
                Metrics "backup_size_bytes" "${config_size}" "type=config"
            fi
            
            # 2. Cache
            if [[ -d ~/.cache/Antigravity ]]; then
                rsync -a ~/.cache/Antigravity/ "${backup_dir}/cache/"
            fi
            
            # 3. Extensions
            if [[ -d ~/.antigravity/extensions ]]; then
                rsync -a ~/.antigravity/extensions/ "${backup_dir}/extensions/"
            fi
            
            # 4. Métadonnées système
            systemctl show antigravity* 2>/dev/null > "${backup_dir}/systemd_metadata.txt" || true
            lscpu > "${backup_dir}/cpuinfo.txt"
            ;;
            
        "incremental")
            Logger "BACKUP" "INFO" "Sauvegarde incrémentale"
            # Snapshot BTRFS si disponible
            if command -v btrfs &>/dev/null && findmnt -t btrfs /home &>/dev/null; then
                sudo btrfs subvolume snapshot -r ~/.config/Antigravity \
                    "${backup_dir}/config_snapshot" 2>/dev/null && \
                    Logger "BACKUP" "INFO" "Snapshot BTRFS créé"
            else
                # Fallback: hardlinks avec rsync
                local latest
                latest=$(find "${backup_root}/full_state" -maxdepth 1 -type d -printf '%T@ %p\n' 2>/dev/null | sort -nr | head -1 | cut -d' ' -f2-)
                if [[ -n "${latest}" ]]; then
                    rsync -a --link-dest="${latest}/config" \
                        ~/.config/Antigravity/ "${backup_dir}/config/"
                fi
            fi
            ;;
        *)
            Logger "BACKUP" "ERROR" "Type de backup inconnu: ${backup_type}"
            return 1
            ;;
    esac
    
    # Création manifeste pour restauration
    # shellcheck disable=SC2312
    cat > "${backup_dir}/MANIFEST.json" <<EOF
{
    "backup_type": "${backup_type}",
    "timestamp": "$(date -Iseconds)",
    "user": "$(whoami)",
    "host": "$(hostname)",
    "antigravity_version": "$(antigravity --version 2>/dev/null || echo "unknown")",
    "size_bytes": $(du -sb "${backup_dir}" | cut -f1),
    "checksum": "$(tar -cf - "${backup_dir}" | sha256sum | cut -d' ' -f1)"
}
EOF
    
    # Rotation automatique (principe SRE: automation)
    find "${backup_root}/${backup_type}" -type d -mtime +30 -exec rm -rf {} \; 2>/dev/null
    
    Logger "BACKUP" "INFO" "Backup complété: ${backup_dir}"
    Metrics "backup_created" 1 "type=\"${backup_type}\""
    echo "${backup_dir}"
}

# ------------------------------------------------------------------------------
# Use Case: Réparation intelligente (Auto-remediation)
# ------------------------------------------------------------------------------
IntelligentRepair() {
    local rca_dir=$1
    local actions_taken=0
    
    Logger "REPAIR" "INFO" "Début réparation intelligente"
    
    # Décision tree basé sur RCA
    if grep -qi "gpu" "${rca_dir}/kernel.logs" 2>/dev/null; then
        Logger "REPAIR" "WARN" "Problème GPU détecté - Application correctifs"
        # Correctif GPU
        export DISABLE_GPU=1
        export LIBGL_ALWAYS_SOFTWARE=1
        actions_taken=$((actions_taken+1))
        Metrics "repair_action" 1 "type=gpu_disable"
    fi
    
    if grep -qi "out of memory" "${rca_dir}/kernel.logs" 2>/dev/null; then
        Logger "REPAIR" "WARN" "OOM détecté - Optimisation mémoire"
        # Augmentation swap temporaire
        sudo fallocate -l 2G /tmp/antigravity_swap 2>/dev/null && \
        sudo chmod 600 /tmp/antigravity_swap && \
        sudo mkswap /tmp/antigravity_swap 2>/dev/null && \
        sudo swapon /tmp/antigravity_swap 2>/dev/null && \
        Logger "REPAIR" "INFO" "Swap temporaire 2GB activé"
        actions_taken=$((actions_taken+1))
        Metrics "repair_action" 1 "type=swap_increase"
    fi
    
    local config_size
    config_size=$(du -sh ~/.config/Antigravity 2>/dev/null | cut -d'M' -f1)
    if [[ "${config_size}" -gt 500 ]]; then
        Logger "REPAIR" "WARN" "Configuration > 500MB - Nettoyage"
        find ~/.config/Antigravity -name "*.log" -size +10M -delete
        actions_taken=$((actions_taken+1))
        Metrics "repair_action" 1 "type=config_cleanup"
    fi
    
    # Réparation automatique des permissions
    find ~/.config/Antigravity -type f ! -perm 644 -exec chmod 644 {} \; 2>/dev/null
    find ~/.config/Antigravity -type d ! -perm 755 -exec chmod 755 {} \; 2>/dev/null
    
    Logger "REPAIR" "INFO" "${actions_taken} actions de réparation appliquées"
    Metrics "repair_actions_total" "${actions_taken}"
}

# ------------------------------------------------------------------------------
# Use Case: Prévention récidive (SRE Principle: Prevention)
# ------------------------------------------------------------------------------
PreventRecurrence() {
    Logger "PREVENTION" "INFO" "Mise en place mesures préventives"
    
    local current_user current_host
    current_user="$(whoami)"
    current_host="$(hostname)"
    
    # Service systemd supervisé
    cat > /etc/systemd/system/antigravity-monitored.service <<EOF
[Unit]
Description=Antigravity with SRE Monitoring
After=network.target

[Service]
Type=exec
User=${current_user}
Environment="DISABLE_GPU_SANDBOX=1"
Environment="ELECTRON_ENABLE_LOGGING=1"
ExecStart=/usr/bin/antigravity --no-sandbox --disable-gpu-sandbox
Restart=on-failure
RestartSec=5
StartLimitBurst=3
StartLimitInterval=60s

# Monitoring SRE
ExecStartPost=/bin/bash -c 'echo "antigravity_started{host="\""${current_host}"\""} 1" > /var/lib/node_exporter/textfile_collector/antigravity.prom'
ExecStopPost=/bin/bash -c 'echo "antigravity_stopped{host="\""${current_host}"\""} 1" > /var/lib/node_exporter/textfile_collector/antigravity.prom'

# Health check
ExecReload=/usr/bin/curl -s -o /dev/null -w "%{http_code}" http://localhost:3000/health

[Install]
WantedBy=multi-user.target
EOF
    
    # 2. Cron job pour maintenance préventive
    cat > /etc/cron.d/antigravity-maintenance <<EOF
# Maintenance préventive Antigravity - SRE Schedule
0 2 * * * ${current_user} /usr/local/bin/antigravity-sre-rescue.sh --preventive-maintenance
0 * * * * ${current_user} /usr/local/bin/antigravity-sre-rescue.sh --health-check
EOF
    
    # 3. Script de health check
    cat > /usr/local/bin/antigravity-health-check.sh <<'EOF'
#!/bin/bash
HEALTH_STATUS=0
# Vérification processus
if ! pgrep -f antigravity >/dev/null; then
    echo "CRITICAL: Antigravity process not running"
    HEALTH_STATUS=2
fi
# Vérification mémoire
MEM_USAGE=$(ps -o %mem -p $(pgrep -f antigravity) | tail -1 | cut -d'%' -f1)
if [[ $MEM_USAGE -gt 80 ]]; then
    echo "WARNING: High memory usage: ${MEM_USAGE}%"
    [[ $HEALTH_STATUS -eq 0 ]] && HEALTH_STATUS=1
fi
# Vérification responsive
timeout 5 curl -s http://localhost:3000/health >/dev/null || {
    echo "CRITICAL: Not responding to health check"
    HEALTH_STATUS=2
}
exit $HEALTH_STATUS
EOF
    
    chmod +x /usr/local/bin/antigravity-health-check.sh
    
    # 4. Alerts proactives
    cat > /etc/alertmanager/antigravity_rules.yml <<EOF
groups:
  - name: antigravity_alerts
    rules:
    - alert: AntigravityHighMemory
      expr: process_resident_memory_bytes{job="antigravity"} > 1e9
      for: 5m
      labels:
        severity: warning
      annotations:
        description: Antigravity using more than 1GB RAM for 5 minutes
        
    - alert: AntigravityFrequentRestarts
      expr: changes(process_start_time_seconds{job="antigravity"}[15m]) > 3
      for: 1m
      labels:
        severity: critical
      annotations:
        description: Antigravity restarted more than 3 times in 15 minutes
        
    - alert: AntigravityCrashLoop
      expr: rate(process_crashes_total[10m]) > 0.1
      labels:
        severity: critical
      annotations:
        description: Antigravity crashing more than once per 10 minutes
EOF
    
    Logger "PREVENTION" "INFO" "Mesures préventives déployées"
    Metrics "prevention_measures" 4
}

# ==============================================================================
# ORCHESTRATEUR (Monolithique mais modulaire)
# ==============================================================================

MainOrchestrator() {
    local operation_mode=${1:-"full_recovery"}
    local start_time
    start_time=$(date +%s)
    local uuid_val
    uuid_val=$(uuidgen)
    local correlation_id="ORCH_${start_time}_${uuid_val}"
    
    Logger "ORCHESTRATOR" "INFO" "Début opération mode: ${operation_mode}" "${correlation_id}"
    Metrics "orchestration_started" 1 "mode=\"${operation_mode}\""
    
    case "${operation_mode}" in
        "full_recovery")
            # Workflow complet SRE
            local rca_dir backup_dir
            rca_dir=$(PerformRCA)
            backup_dir=$(BackupState "full_state")
            ProcessManager "graceful_stop" "antigravity"
            IntelligentRepair "${rca_dir}"
            PreventRecurrence
            Logger "ORCHESTRATOR" "INFO" "Relancement Antigravity..." "${correlation_id}"
            systemctl start antigravity-monitored 2>/dev/null || \
                /usr/bin/antigravity --no-sandbox &
            Metrics "recovery_completed" 1
            ;;
            
        "quick_fix")
            # Mode rapide mais réversible
            BackupState "incremental"
            ProcessManager "graceful_stop" "antigravity"
            rm -rf ~/.config/Antigravity/GPUCache ~/.config/Antigravity/"Code Cache" 2>/dev/null
            /usr/bin/antigravity --no-sandbox --disable-gpu &
            Metrics "quickfix_applied" 1
            ;;
            
        "preventive_maintenance")
            # Maintenance préventive planifiée
            BackupState "incremental"
            find ~/.config/Antigravity -name "*.log" -size +10M -delete
            find /tmp -name "*antigravity*" -mtime +1 -delete 2>/dev/null
            systemctl restart antigravity-monitored 2>/dev/null || true
            Metrics "preventive_maintenance" 1
            ;;
            
        "health_check")
            # Vérification pro-active
            if ! bash /usr/local/bin/antigravity-health-check.sh; then
                Logger "ORCHESTRATOR" "WARN" "Health check failed - Triggering recovery"
                MainOrchestrator "quick_fix"
            else
                Metrics "health_check_passed" 1
            fi
            ;;
        *)
            Logger "ORCHESTRATOR" "ERROR" "Mode inconnu: ${operation_mode}"
            return 1
            ;;
    esac
    
    # Rapport final
    local end_time
    end_time=$(date +%s)
    local duration=$(( end_time - start_time ))
    Metrics "orchestration_duration_seconds" "${duration}"
    
    Logger "ORCHESTRATOR" "INFO" "Opération terminée - Mode: ${operation_mode}" "${correlation_id}"
    
    # Export dashboard metrics
    GenerateDashboardMetrics
}

# ------------------------------------------------------------------------------
# Dashboard & Observabilité (SRE Principle: Visualization)
# ------------------------------------------------------------------------------
# shellcheck disable=SC2312
GenerateDashboardMetrics() {
    cat > /tmp/antigravity_dashboard.json <<EOF
{
    "status": "operational",
    "last_recovery": "$(date -Iseconds)",
    "metrics": {
        "uptime": "$(ps -o etime= -p "$(pgrep -f antigravity 2>/dev/null || echo "0")" 2>/dev/null || echo "0s")",
        "memory_mb": "$(ps -o rss= -p "$(pgrep -f antigravity 2>/dev/null || echo "0")" 2>/dev/null | awk '{print int($1/1024)}' || echo "0")",
        "crash_count_24h": "$(grep -c "process_crashes" /var/lib/node_exporter/textfile_collector/antigravity.prom 2>/dev/null || echo "0")",
        "preventive_actions": "$(grep -c "prevention_measures\|repair_action" /var/lib/node_exporter/textfile_collector/antigravity.prom 2>/dev/null || echo "0")"
    },
    "remediation_history": [
        $(tail -5 /var/log/antigravity/sre-rescue.*.log 2>/dev/null | jq -s '.' || echo "[]")
    ]
}
EOF
    
    # Expose via HTTP pour dashboard
    ( echo -e "HTTP/1.1 200 OK\nContent-Type: application/json\n\n"; \
      cat /tmp/antigravity_dashboard.json ) | nc -l -p 9090 -q 0 &
}

# ==============================================================================
# INITIALISATION SRE
# ==============================================================================

InitializeSREEnvironment() {
    # Création structure SRE
    mkdir -p /var/log/antigravity
    mkdir -p /var/backups/antigravity/{full_state,incremental}
    mkdir -p /var/lib/antigravity/postmortem
    mkdir -p /var/lib/node_exporter/textfile_collector
    
    local current_user
    current_user="$(whoami)"
    cat > /etc/logrotate.d/antigravity-sre <<EOF
/var/log/antigravity/*.log {
    daily
    rotate 30
    compress
    delaycompress
    missingok
    notifempty
    create 0640 ${current_user} ${current_user}
    postrotate
        systemctl reload node_exporter 2>/dev/null || true
    endscript
}
EOF
    
    # Installation dépendances si manquantes
    local deps=("jq" "curl" "nc" "redis-cli" "prometheus-node-exporter")
    for dep in "${deps[@]}"; do
        if ! command -v "${dep}" &>/dev/null; then
            Logger "INIT" "WARN" "Dépendance manquante: ${dep}"
            [[ "${dep}" == "redis-cli" ]] && sudo pacman -S --noconfirm redis
            [[ "${dep}" == "prometheus-node-exporter" ]] && sudo pacman -S --noconfirm prometheus-node-exporter
        fi
    done
}

# ==============================================================================
# MAIN - Point d'entrée avec gestion d'erreur SRE
# ==============================================================================

main() {
    trap 'Logger "MAIN" "ERROR" "Script interrompu: $BASH_COMMAND" "CRITICAL_$$"; exit 130' INT TERM
    trap 'error_handler $?' EXIT
    
    InitializeSREEnvironment
    
    local mode="full_recovery"
    
    # Parsing arguments avec gestion SRE
    while [[ $# -gt 0 ]]; do
        case $1 in
            --quick|-q) mode="quick_fix" ;;
            --preventive|-p) mode="preventive_maintenance" ;;
            --health|-h) mode="health_check" ;;
            --dashboard|-d) GenerateDashboardMetrics; exit 0 ;;
            --version|-v) echo "Antigravity SRE Rescue v3.0.0"; exit 0 ;;
            *) Logger "MAIN" "ERROR" "Option invalide: $1"; exit 1 ;;
        esac
        shift
    done
    
    # Vérification privilèges
    if [[ "${EUID}" -eq 0 ]]; then
        Logger "MAIN" "ERROR" "Ne pas exécuter en root - Utilisez sudo pour setup seulement"
        exit 1
    fi
    
    # Lancement orchestrateur principal
    MainOrchestrator "${mode}"
}

error_handler() {
    local exit_code=$1
    if [[ "${exit_code}" -ne 0 ]]; then
        Logger "MAIN" "ERROR" "Échec avec code: ${exit_code}" "ERROR_${exit_code}"
        Metrics "script_failure" 1 "exit_code=${exit_code}"
        
        # Fallback: tentative de récupération minimaliste
        ProcessManager "ensure_stopped" "antigravity"
        /usr/bin/antigravity --no-sandbox --disable-gpu &
    else
        Metrics "script_success" 1
    fi
    
    # Cleanup
    find /tmp -name "antigravity_*" -mtime +1 -delete 2>/dev/null
}

# ==============================================================================
# EXECUTION
# ==============================================================================

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    # Vérification charge système (principe SRE: avoid thundering herd)
    load_val=$(awk '{print $1}' /proc/loadavg | cut -d'.' -f1)
    nproc_val=$(nproc)
    if [[ "${load_val}" -gt "${nproc_val}" ]]; then
        Logger "MAIN" "WARN" "Charge système élevée (${load_val}) - Report opération"
        scheduled_date="$(date -d '+5 minutes' -Iseconds)"
        echo "{\"delayed\": true, \"scheduled\": \"${scheduled_date}\"}"
        exit 2
    fi
    
    main "$@"
fi