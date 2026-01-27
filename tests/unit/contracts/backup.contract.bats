#!/usr/bin/env bats
setup() { load "../../../tests/test_helper"; common_setup; # shellcheck disable=SC1090
[[ -n "${ADAPTER_PATH:-}" ]] && source "${ADAPTER_PATH}"; }
@test "BackupPort: create_backup défini" { command -v create_backup >/dev/null; }
@test "BackupPort: restore_backup défini" { command -v restore_backup >/dev/null; }
@test "BackupPort: rotate_backups défini" { command -v rotate_backups >/dev/null; }
