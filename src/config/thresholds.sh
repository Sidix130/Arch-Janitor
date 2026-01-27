#!/usr/bin/env bash
# ============================================================================
# FICHIER: src/config/thresholds.sh
# RESPONSABILITÉ: Seuils pour le monitoring et l'auto-remediation
# ============================================================================

export MEMORY_THRESHOLD_PERCENT=80
export DISK_THRESHOLD_PERCENT=90
export MAX_RESTARTS_15M=3
export CONFIG_SIZE_THRESHOLD_MB=500
export BACKUP_RETENTION_DAYS=30
export RCA_LOG_SINCE="1 hour ago"
