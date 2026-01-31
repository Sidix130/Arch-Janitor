# 📊 ÉTAT DU PROJET & FEUILLE DE ROUTE ARCHITECTURALE

## 🔍 **ANALYSE DE L'ÉTAT ACTUEL**

### **✅ Points Forts (Architecture Hexagonale Respectée)**

- Structure modulaire bien découpée (`core/ports/`, `adapters/`, `use_cases/`)
- Fichiers respectant la limite ~200 lignes (maximum 150 lignes)
- Séparation claire entre logique métier et implémentations techniques
- Tests unitaires pour les contrats déjà en place

### **⚠️ Points à Améliorer (Risques Identifiés)**

1. **Couverture tests incomplète** - Pas de tests pour les adapters/use_cases
2. **Sécurité** - Ancien script `antigravity-sre-rescue.sh` contient encore des `sudo` et Netcat
3. **Intégration CI/CD** - Pipeline de test non opérationnel
4. **Documentation technique** - Manque de specs détaillées pour le framework

---

## 🎯 **FEUILLE DE ROUTE : ÉTAPE PAR ÉTAPE**

### **PHASE 1 : FINALISATION FRAMEWORK DE TEST (3-4 jours)**

#### **Étape 1.1 - Bootstrap & Environnement (Jour 1)**

```
Objectif : Environnement de test isolé et reproductible
```

**Instructions pour l'Agent IA :**

1. **Vérifier `tests/bootstrap.sh`** - S'assurer qu'il installe localement :
   - `bats-core` dans `tests/libs/`
   - `bats-assert`, `bats-support`, `bats-file`
   - Pas d'installation globale, tout doit être local au projet

2. **Configurer `tests/test_helper.bash`** - Implémenter :

   ```bash
   # Fake Root Environment
   export FAKE_ROOT="${BATS_TEST_TMPDIR}/fake_root"
   export PATH="${FAKE_ROOT}/bin:${PATH}"
   
   # Mocks directory
   export MOCKS_DIR="${BATS_TEST_TMPDIR}/mocks"
   mkdir -p "${MOCKS_DIR}/bin"
   
   # Function: create_mock_command
   create_mock_command() {
     local cmd="$1"
     local behavior="$2"
     cat > "${MOCKS_DIR}/bin/${cmd}" <<EOF
   #!/usr/bin/env bash
   ${behavior}
   EOF
     chmod +x "${MOCKS_DIR}/bin/${cmd}"
   }
   ```

3. **Valider isolation** - Tester que :
   - Les tests ne touchent pas le vrai système
   - `sudo` est mocké et loggé
   - Les commandes système sont interceptées

#### **Étape 1.2 - Tests Adapters (Jour 2)**

```
Objectif : Couverture >95% pour tous les adapters
```

**Fichiers à tester PRIORITAIREMENT :**

- `adapters/infrastructure/process_manager.sh`
- `adapters/infrastructure/file_system.sh`
- `adapters/ui/logger_adapter.sh`

**Template de test à suivre :**

```bash
#!/usr/bin/env bats
# tests/unit/adapters/test_process_manager.bats

setup() {
  load "${BATS_TEST_DIRNAME}/../test_helper.bash"
  
  # Mock system commands
  create_mock_command "pgrep" "echo 12345"
  create_mock_command "pkill" "exit 0"
  create_mock_command "kill" "exit 0"
  
  # Source the adapter
  source "${PROJECT_ROOT}/src/adapters/infrastructure/process_manager.sh"
}

@test "stop_process sends SIGTERM" {
  # Arrange
  local mock_log="${MOCKS_DIR}/pkill_calls.log"
  create_mock_command "pkill" "echo '-TERM' > '${mock_log}'; exit 0"
  
  # Act
  run stop_process "antigravity"
  
  # Assert
  assert_success
  assert_file_exist "${mock_log}"
  assert_file_contains "${mock_log}" "-TERM"
}

@test "is_process_running returns true when pgrep succeeds" {
  # Act & Assert
  run is_process_running "antigravity"
  assert_success
}
```

#### **Étape 1.3 - Tests Use Cases & Intégration (Jour 3)**

```
Objectif : Tests d'intégration entre core et adapters
```

**Focus sur :**

- `tests/integration/recovery_flow.bats`
- `tests/integration/security_checks.bats`
- Tests de contrat entre ports et adapters

**Pattern à implémenter :**

```bash
@test "graceful_recovery orchestrates stop, backup, restart" {
  # Arrange - Mock all adapters
  mock_adapter_calls=()
  create_mock_command "systemctl" "mock_adapter_calls+=(\"\$@\"); exit 0"
  
  # Act
  run execute_graceful_recovery "test-id"
  
  # Assert - Verify call sequence
  assert_success
  assert_equal "${#mock_adapter_calls[@]}" 3
  assert_equal "${mock_adapter_calls[0]}" "stop antigravity"
  assert_equal "${mock_adapter_calls[1]}" "backup full_state"
}
```

---

### **PHASE 2 : SÉCURISATION & REFACTORING (2-3 jours)**

#### **Étape 2.1 - Élimination des Risques de Sécurité**

**Instructions CRITIQUES pour l'Agent IA :**

1. **Supprimer `sudo` du code** - Refactoriser vers `EnsureRoot()` :

   ```bash
   # ❌ À RETIRER de antigravity-sre-rescue.sh
   sudo fallocate -l 2G /tmp/antigravity_swap
   
   # ✅ REMPLACER PAR dans system_commands.sh
   ensure_root() {
     if [[ "${EUID}" -ne 0 ]]; then
       log_error "Operation requires root privileges" "SECURITY"
       return 1
     fi
   }
   
   safe_create_swap() {
     ensure_root || return 1
     # ... safe operations
   }
   ```

2. **Remplacer Netcat (Ligne 522)** - Dashboard sécurisé :

   ```bash
   # ❌ SUPPRIMER
   nc -l -p 9090 -q 0 &
   
   # ✅ REMPLACER PAR dans dashboard_provider.sh
   expose_dashboard_secure() {
     local port="${1:-9090}"
     local auth_token="${DASHBOARD_TOKEN:-$(uuidgen)}"
     
     # Write to file, not open port
     safe_write "${dashboard_data}" "${TMP_DIR}/dashboard.json"
     
     # Optional: simple Python HTTP server with auth
     python3 -c "
     from http.server import HTTPServer, BaseHTTPRequestHandler
     import json
     
     class DashboardHandler(BaseHTTPRequestHandler):
         def do_GET(self):
             if self.headers.get('Authorization') != 'Bearer ${auth_token}':
                 self.send_response(401)
                 return
             with open('${TMP_DIR}/dashboard.json', 'r') as f:
                 self.send_response(200)
                 self.send_header('Content-type', 'application/json')
                 self.end_headers()
                 self.wfile.write(f.read().encode())
     
     server = HTTPServer(('127.0.0.1', ${port}), DashboardHandler)
     server.serve_forever()
     " &
   }
   ```

3. **Redis Authentication** - Dans `redis_adapter.sh` :

   ```bash
   # ✅ DÉJÀ IMPLÉMENTÉ (bon travail!)
   _get_redis_cmd() {
     local cmd="redis-cli"
     if [[ -n "${REDIS_PASSWORD:-}" ]]; then
       export REDISCLI_AUTH="${REDIS_PASSWORD}"
     fi
     echo "${cmd}"
   }
   ```

#### **Étape 2.2 - Refactoring Final vers Architecture Propre**

**Objectif :** Remplacer complètement `src/repair/antigravity-sre-rescue.sh` par la nouvelle architecture

**Plan de migration :**

1. **Identifier les fonctions à migrer** depuis l'ancien script
2. **Créer les adapters manquants** dans la nouvelle structure
3. **Mettre à jour `src/main.sh`** pour utiliser tous les nouveaux adapters
4. **Supprimer l'ancien script** une fois migration validée

---

### **PHASE 3 : CI/CD & AUTOMATION (1-2 jours)**

#### **Étape 3.1 - Pipeline de Test Complet**

**Configurer `run_tests.sh` :**

```bash
#!/usr/bin/env bash
set -euo pipefail

# 1. Static Analysis
echo "🔍 Running shellcheck..."
shellcheck -x src/**/*.sh tests/**/*.bats

# 2. Format Check
echo "📝 Checking formatting..."
shfmt -d -i 4 -ci src/ tests/

# 3. Unit Tests
echo "🧪 Running unit tests..."
bats tests/unit/

# 4. Integration Tests
echo "🔄 Running integration tests..."
bats tests/integration/

# 5. Coverage Report (via kcov)
echo "📊 Generating coverage..."
kcov --include-pattern=src/ \
     --exclude-pattern=tests/ \
     coverage/ \
     bats tests/

# 6. Threshold Check
COVERAGE=$(grep -o 'percentage.*' coverage/index.html | grep -o '[0-9]*%' | cut -d% -f1)
if [[ "${COVERAGE}" -lt 95 ]]; then
  echo "❌ Coverage ${COVERAGE}% < 95% threshold"
  exit 1
fi
```

#### **Étape 3.2 - GitHub Actions**

**Créer `.github/workflows/test.yml` :**

```yaml
name: Paranoid TDD Framework

on: [push, pull_request]

jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      
      - name: Setup Test Environment
        run: ./tests/bootstrap.sh
        
      - name: Run Full Test Suite
        run: ./run_tests.sh
        
      - name: Upload Coverage
        uses: codecov/codecov-action@v3
        with:
          file: coverage/cobertura.xml
```

---

## 🚨 **PRIORITÉS IMMÉDIATES (À FAIRE DANS L'ORDRE)**

### **1. TODAY : Finaliser `tests/test_helper.bash`**

```
- Implémenter l'isolation complète (fake root, PATH override)
- Créer les fonctions helper pour les mocks
- Tester avec un simple adapter
```

### **2. TOMORROW : Tests Process Manager Adapter**

```
- Écrire tests complets pour process_manager.sh
- Vérifier couverture >95%
- Valider l'isolation (pas d'appels système réels)
```

### **3. DAY 3 : Sécurisation Dashboard**

```
- Supprimer Netcat de l'ancien script
- Implémenter la version sécurisée
- Tester l'authentification
```

---

## 📋 **CHECKLIST DE VALIDATION**

### **Architecture Hexagonale**

- [ ] **Aucun fichier > 200 lignes** ✓ (max 150 lignes actuellement)
- [ ] **Séparation core/adapters** ✓ (structure respectée)
- [ ] **Injections de dépendances** ⚠️ (à vérifier dans main.sh)
- [ ] **Ports définis comme contrats** ✓ (fichiers .port.sh)

### **Sécurité**

- [ ] **Zéro `sudo` hardcodé** ❌ (présent dans ancien script)
- [ ] **Pas de services réseau exposés** ❌ (Netcat présent)
- [ ] **Secrets managés** ✓ (REDIS_PASSWORD utilisé)
- [ ] **Validation des inputs** ⚠️ (partiellement fait)

### **Tests**

- [ ] **Tests unitaires adapters** ❌ (à faire)
- [ ] **Tests integration** ❌ (à faire)
- [ ] **Couverture >95%** ❌ (0% actuellement)
- [ ] **Tests isolés** ❌ (environnement non mocké)

### **CI/CD**

- [ ] **Pipeline automatisé** ❌ (run_tests.sh incomplet)
- [ ] **Rapports coverage** ❌ (non générés)
- [ ] **Seuils de qualité** ❌ (non appliqués)

---

## 🔧 **COMMANDES DE VALIDATION RAPIDE**

```bash
# 1. Vérifier taille fichiers
find src -name "*.sh" -exec wc -l {} + | sort -n

# 2. Vérifier architecture
tree src -I "*.sh" --dirsfirst

# 3. Vérifier tests existants
bats tests/unit/contracts/

# 4. Vérifier sécurité (grep des patterns dangereux)
grep -r "sudo\|nc -l\|0.0.0.0" src/ --include="*.sh"

# 5. Vérifier couverture actuelle
find tests/ -name "*.bats" | wc -l
```

---

## 🎪 **INSTRUCTIONS POUR L'AGENT IA**

### **Mode d'Opération :**

1. **Toujour penser architecture hexagonale** - Core ← Ports → Adapters
2. **Un fichier = une responsabilité** - Jamais > 200 lignes
3. **Tests FIRST** - Écrire le test avant l'implémentation
4. **Isolation complète** - Mocker toutes les dépendances externes
5. **Sécurité by design** - Valider inputs, escape outputs, pas de hardcoding

### **Prochaines Tâches Immédiates :**

```
1. Compléter tests/test_helper.bash avec :
   - Fake root environment
   - PATH override pour mocks
   - Fonctions create_mock_* pour commandes système

2. Écrire tests pour process_manager.sh :
   - stop_process avec différents signals
   - is_process_running (true/false cases)
   - wait_for_stop avec timeout

3. Exécuter la première validation :
   ./tests/bootstrap.sh
   bats tests/unit/adapters/test_process_manager.bats
```

### **Critères de Succès :**

- ✅ Tests passent en isolation complète
- ✅ Couverture >95% sur l'adapter testé
- ✅ Aucun appel système réel pendant les tests
- ✅ Code maintenable et documenté

---

**État actuel :** Architecture bien amorcée, mais framework de test incomplet et risques sécurité dans ancien script.

**Priorité absolue :** Finaliser `tests/test_helper.bash` pour permettre l'écriture de tests isolés, puis sécuriser le dashboard (remplacer Netcat).
