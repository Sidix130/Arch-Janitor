#!/usr/bin/env bash
# ==============================================================================
# TEST HELPER: tests/test_helper.bash
# DESCRIPTION: Cœur du framework de test paranoïaque.
# ==============================================================================

# Chargement des bibliothèques Bats
HELPER_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
load "${HELPER_DIR}/libs/bats-support/load"
load "${HELPER_DIR}/libs/bats-assert/load"
load "${HELPER_DIR}/libs/bats-file/load"

# Source des configurations pour les tests
# shellcheck source=src/config/environment.sh
source "${HELPER_DIR}/../src/config/environment.sh"
# shellcheck source=src/config/security_policies.sh
source "${HELPER_DIR}/../src/config/security_policies.sh"
# shellcheck source=src/config/thresholds.sh
source "${HELPER_DIR}/../src/config/thresholds.sh"

# Configuration de la Sandbox
setup_sandbox() {
    # Création d'un répertoire racine temporaire (Fake Root)
    local temp_dir
    temp_dir="$(mktemp -d "/tmp/antigravity-test.XXXXXX")"
    export TEST_TEMP_DIR="${temp_dir}"
    export FAKE_ROOT="${TEST_TEMP_DIR}/root"
    mkdir -p "${FAKE_ROOT}"

    # Simulation de l'arborescence système
    mkdir -p "${FAKE_ROOT}"{/etc/systemd/system,/var/log/antigravity,/var/backups/antigravity,/var/lib/antigravity/postmortem,/var/lib/node_exporter/textfile_collector,/tmp}
    local current_user
    current_user="$(whoami)"
    mkdir -p "${FAKE_ROOT}/home/${current_user}/.config/Antigravity"

    # Redéfinition des variables d'environnement pour pointer vers la sandbox
    export HOME="${FAKE_ROOT}/home/${current_user}"
    export ANTIGRAVITY_ROOT="${FAKE_ROOT}"
    # Note: Le script utilise des chemins absolus codés en dur (ex: /var/log).
    # Pour un test paranoïaque, on devrait idéalement utiliser 'proot' ou des namespaces,
    # mais pour cette implémentation, on va mocker les commandes qui accèdent à ces chemins.
}

cleanup_sandbox() {
    if [[ -d "${TEST_TEMP_DIR:-}" ]]; then
        rm -rf "${TEST_TEMP_DIR}"
    fi
}

# Moteur de Mocking
setup_mocks() {
    export MOCK_BIN_DIR="${TEST_TEMP_DIR}/mocks"
    mkdir -p "${MOCK_BIN_DIR}"
    export PATH="${MOCK_BIN_DIR}:${PATH}"
    
    # Fichier de log des appels pour assertion
    export MOCK_CALLS_LOG="${TEST_TEMP_DIR}/mock_calls.log"
    touch "${MOCK_CALLS_LOG}"
}

mock_command() {
    local cmd="${1}"
    local output="${2:-""}"
    local exit_code="${3:-0}"

    cat > "${MOCK_BIN_DIR}/${cmd}" <<EOF
#!/usr/bin/env bash
echo "\$(date -Iseconds) | ${cmd} | \$*" >> "${MOCK_CALLS_LOG}"
echo -e "${output}"
exit ${exit_code}
EOF
    chmod +x "${MOCK_BIN_DIR}/${cmd}"
}

# Assertions personnalisées SRE
assert_mock_called() {
    local cmd="${1}"
    grep -q "| ${cmd} |" "${MOCK_CALLS_LOG}" || fail "Expected command '${cmd}' to be called, but it wasn't."
}

assert_log_json() {
    local log_file="${1}"
    while IFS= read -r line; do
        echo "${line}" | jq . >/dev/null || fail "Log line is not valid JSON: ${line}"
    done < "${log_file}"
}

# Initialisation par défaut pour chaque test
common_setup() {
    setup_sandbox
    setup_mocks
}

common_teardown() {
    cleanup_sandbox
}
