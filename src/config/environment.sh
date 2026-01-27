#!/usr/bin/env bash
# ============================================================================
# FICHIER: src/config/environment.sh
# RESPONSABILITÉ: Définition des variables d'environnement globales
# ============================================================================

export ANTIGRAVITY_ROOT="${ANTIGRAVITY_ROOT:-}"
export DEBUG="${DEBUG:-false}"
export REDIS_PASSWORD="${REDIS_PASSWORD:-}"
export APP_NAME="Antigravity-SRE"
export VERSION="4.0.0"

# Chemins standards (préfixés par ANTIGRAVITY_ROOT pour la sandbox)
export LOG_DIR="${ANTIGRAVITY_ROOT}/var/log/antigravity"
export BACKUP_DIR="${ANTIGRAVITY_ROOT}/var/backups/antigravity"
export POSTMORTEM_DIR="${ANTIGRAVITY_ROOT}/var/lib/antigravity/postmortem"
export METRICS_DIR="${ANTIGRAVITY_ROOT}/var/lib/node_exporter/textfile_collector"
export TMP_DIR="${ANTIGRAVITY_ROOT}/tmp"
