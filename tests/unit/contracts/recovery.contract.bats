#!/usr/bin/env bats
setup() { load "../../../tests/test_helper"; common_setup; # shellcheck disable=SC1090
[[ -n "${ADAPTER_PATH:-}" ]] && source "${ADAPTER_PATH}"; }
@test "RecoveryPort: perform_rca défini" { command -v perform_rca >/dev/null; }
@test "RecoveryPort: apply_repair défini" { command -v apply_repair >/dev/null; }
@test "RecoveryPort: prevent_recurrence défini" { command -v prevent_recurrence >/dev/null; }
