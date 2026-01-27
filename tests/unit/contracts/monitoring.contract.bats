#!/usr/bin/env bats
setup() { load "../../../tests/test_helper"; common_setup; # shellcheck disable=SC1090
[[ -n "${ADAPTER_PATH:-}" ]] && source "${ADAPTER_PATH}"; }
@test "MonitoringPort: check_health défini" { command -v check_health >/dev/null; }
@test "MonitoringPort: generate_dashboard défini" { command -v generate_dashboard >/dev/null; }
