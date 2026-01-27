#!/usr/bin/env bats
# ==============================================================================
# TEST CONTRAT: tests/unit/contracts/logger.contract.bats
# DESCRIPTION: Vérifie que l'adapter implémente correctement le LoggerPort.
# ==============================================================================

setup() {
    load "../../../tests/test_helper"
    common_setup
    
    # L'adapter à tester doit être défini par la variable d'env ADAPTER_PATH
    # shellcheck disable=SC1090
    if [[ -n "${ADAPTER_PATH:-}" ]]; then
        source "${ADAPTER_PATH}"
    fi
}

teardown() {
    common_teardown
}

@test "LoggerPort: log_info doit être défini" {
    command -v log_info >/dev/null
}

@test "LoggerPort: log_warn doit être défini" {
    command -v log_warn >/dev/null
}

@test "LoggerPort: log_error doit être défini" {
    command -v log_error >/dev/null
}

@test "LoggerPort: log_debug doit être défini" {
    command -v log_debug >/dev/null
}

@test "LoggerPort: log_metric doit être défini" {
    command -v log_metric >/dev/null
}
