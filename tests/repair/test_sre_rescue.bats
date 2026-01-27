# shellcheck disable=SC2154,SC2168,SC2034
# ==============================================================================
# TEST SUITE: tests/repair/test_sre_rescue.bats
# DESCRIPTION: Tests pour les fonctions d'observabilité (Logger, Metrics).
# ==============================================================================

setup() {
    load "../test_helper"
    common_setup
    
    # Sourcing du script à tester
    # On définit les variables nécessaires pour éviter les erreurs à l'initialisation
    export DEBUG=true
    source "src/repair/antigravity-sre-rescue.sh"
}

teardown() {
    common_teardown
}

@test "Logger: devrait créer un fichier de log JSON valide" {
    # On mock 'logger' (binaire système) pour éviter de polluer le journal réel
    mock_command "logger"
    mock_command "hostname" "test-host"
    mock_command "whoami" "test-user"
    mock_command "uuidgen" "test-uuid"

    # Exécution de la fonction
    Logger "TEST_NS" "INFO" "Message de test" "test-cid"

    # Vérifications
    local log_file
    log_file="${FAKE_ROOT}/var/log/antigravity/sre-rescue.$(date +%Y%m%d).log"
    assert_file_exists "${log_file}"
    assert_log_json "${log_file}"
    
    # Vérification du contenu JSON via jq
    run jq -r '.message' "${log_file}"
    assert_output "Message de test"
    
    run jq -r '.namespace' "${log_file}"
    assert_output "TEST_NS"
}

@test "Metrics: devrait générer un fichier au format OpenMetrics" {
    # Mocks
    mock_command "redis-cli"
    mock_command "logger"
    mock_command "hostname" "test-host"
    mock_command "whoami" "test-user"

    # Exécution
    Metrics "test_metric" 42 "label=\"value\""

    # Vérifications
    local prom_file="${FAKE_ROOT}/var/lib/node_exporter/textfile_collector/antigravity.prom"
    assert_file_exists "${prom_file}"
    assert_file_contains "${prom_file}" "antigravity_sre_test_metric{label=\"value\"} 42"
    
    # Vérification de l'appel Redis (via notre log de mocks)
    assert_mock_called "redis-cli"
}

@test "ProcessManager: devrait arrêter un processus proprement" {
    # Mocks pour simuler un processus existant puis arrêté
    mock_command "pgrep" "1234" 0
    mock_command "pkill" "" 0
    mock_command "kill" "" 0
    mock_command "logger"
    
    # On redéfinit pgrep pour qu'il ne trouve plus rien après le kill (simulation d'arrêt)
    # Pour cela, on peut utiliser un mock plus intelligent ou simplement vérifier l'appel à kill
    
    run ProcessManager "graceful_stop" "test-app"
    
    assert_success
    assert_mock_called "pkill"
    assert_mock_called "pgrep"
}
