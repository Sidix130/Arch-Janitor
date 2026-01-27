#!/usr/bin/env bash
# ============================================================================
# FICFEIR: src/adapters/external_services/metrics_exporter.sh
# RESPONSABILITÉ: Export des métriques au format Prometheus
# CONTRAT: Implemente une partie de MonitoringPort
# DEPENDANCES: src/config/environment.sh
# ============================================================================

set -euo pipefail
readonly METRICS_ADAPTER_DIR
METRICS_ADAPTER_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# shellcheck source=src/config/environment.sh
source "${METRICS_ADAPTER_DIR}/../../config/environment.sh" || exit 1

# ============================================================================
# FONCTIONS PUBLIQUES
# ============================================================================

export_prometheus_metric() {
    local name="$1"
    local value="$2"
    local labels="${3:-}"
    
    local metric_slug
    metric_slug=$(echo "${name}" | tr '[:upper:]' '[:lower:]' | tr ' ' '_')
    
    local metric_entry="antigravity_sre_${metric_slug}"
    [[ -n "${labels}" ]] && metric_entry="${metric_entry}{${labels}}"
    metric_entry="${metric_entry} ${value}"
    
    # shellcheck disable=SC2154
    echo "${metric_entry}" >> "${METRICS_DIR}/antigravity.prom"
}
