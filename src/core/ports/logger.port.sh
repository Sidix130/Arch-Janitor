#!/usr/bin/env bash
# ============================================================================
# FICHIER: src/core/ports/logger.port.sh
# RESPONSABILITÉ: Interface abstraite pour le logging
# CONTRAT:
#   - log_info(message, namespace, correlation_id)
#   - log_warn(message, namespace, correlation_id)
#   - log_error(message, namespace, correlation_id)
#   - log_debug(message, namespace, correlation_id)
#   - log_metric(name, value, labels)
# ============================================================================

# Note: En Bash, le port définit les fonctions que les adapters DOIVENT implémenter.
# Cette interface sert de documentation et de référence pour les tests de contrat.

log_info() { :; }
log_warn() { :; }
log_error() { :; }
log_debug() { :; }
log_metric() { :; }
