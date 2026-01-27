#!/usr/bin/env bats
setup() { load "../../../tests/test_helper"; common_setup; # shellcheck disable=SC1090
[[ -n "${ADAPTER_PATH:-}" ]] && source "${ADAPTER_PATH}"; }
@test "ProcessPort: stop_process défini" { command -v stop_process >/dev/null; }
@test "ProcessPort: start_process défini" { command -v start_process >/dev/null; }
@test "ProcessPort: is_process_running défini" { command -v is_process_running >/dev/null; }
@test "ProcessPort: wait_for_stop défini" { command -v wait_for_stop >/dev/null; }
