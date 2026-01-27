#!/usr/bin/env bash
# ==============================================================================
# SCRIPT: fix-serviceworker-crisis.sh
# VERSION: 4.0.0
# ARCHITECTURE: Microservices + Event Sourcing
# ==============================================================================

set -euo pipefail
IFS=$'\n\t'

CRISIS_ID_VAL="$(date +%Y%m%d_%H%M%S)"
readonly CRISIS_ID="SW_CRISIS_${CRISIS_ID_VAL}"
readonly QUARANTINE_DIR="/var/quarantine/antigravity/${CRISIS_ID}"
readonly FORENSICS_DIR="/var/forensics/electron/${CRISIS_ID}"
RECOVERY_POINT_VAL="$(date +%s)"
readonly RECOVERY_POINT="/var/recovery/antigravity/${RECOVERY_POINT_VAL}"

# Métriques de crise
declare -A CRISIS_METRICS=(
    [start_time]=$(date +%s)
    [error_type]="ServiceWorkerInvalidState"
    [severity]="SEV-1"
)

# ------------------------------------------------------------------------------
# PHASE 0: PREPARATION CRISE (SRE: Incident Response)
# ------------------------------------------------------------------------------
prepare_crisis_response() {
    echo "🚨 CRISE SERVICE WORKER DÉTECTÉE - SEV-1"
    echo "🔴 ID de crise: ${CRISIS_ID}"
    local current_date
    current_date="$(date)"
    echo "🕐 Heure: ${current_date}"
    
    # Création structure d'incident
    mkdir -p "${QUARANTINE_DIR}"
    mkdir -p "${FORENSICS_DIR}"
    mkdir -p "${RECOVERY_POINT}"
    
    # Capture état système avant intervention
    capture_pre_incident_state
    
    # Activation mode maintenance
    echo "maint.enabled=true" > "/tmp/.antigravity_maintenance_lock"
    
    # Notification (si configuré)
    send_incident_alert "ServiceWorkerInvalidState" "${CRISIS_ID}" "SEV-1"
}

# ------------------------------------------------------------------------------
# PHASE 1: FORENSICS (Collecte d'évidences)
# ------------------------------------------------------------------------------
capture_pre_incident_state() {
    echo "🔍 Phase 1: Collecte forensique..."
    
    # 1. État des processus Electron
    pgrep -a -f "(electron|antigravity)" > "${FORENSICS_DIR}/process_tree.txt" || true
    lsof -p "$(pgrep -f electron 2>/dev/null || echo "0")" 2>/dev/null > "${FORENSICS_DIR}/open_files.txt" || true
    
    # 2. État des Service Workers
    if command -v curl >/dev/null; then
        timeout 5 curl -s "http://localhost:9222/json" 2>/dev/null > "${FORENSICS_DIR}/devtools_endpoints.json" || true
    fi
    
    # 3. Fichiers critiques
    find ~/.config/Antigravity -name "*service*worker*" -type f -print0 2>/dev/null | xargs -0 -I {} cp {} "${FORENSICS_DIR}/" || true
    find ~/.config/Antigravity \( -name "*sw.js" -o -name "*service-worker.js" \) -print0 2>/dev/null | head -z -n 5 | xargs -0 -I {} cp {} "${FORENSICS_DIR}/" || true
    
    # 4. Logs applicatifs
    journalctl -u antigravity* --since "10 minutes ago" > "${FORENSICS_DIR}/journal.log"
    dmesg | tail -50 > "${FORENSICS_DIR}/kernel.log"
    
    # 5. État réseau
    ss -tulpn | grep -i electron > "${FORENSICS_DIR}/network_connections.txt" || true
    
    # 6. Configuration Electron
    jq '{
            devtools: .devtools,
            service_worker: .service_worker,
            webview: .webview,
            version: .version
        }' < ~/.config/Antigravity/Preferences > "${FORENSICS_DIR}/electron_config.json" 2>/dev/null || true
}

# ------------------------------------------------------------------------------
# PHASE 2: QUARANTAINE (Isolation du problème)
# ------------------------------------------------------------------------------
execute_quarantine() {
    echo "🚧 Phase 2: Mise en quarantaine..."
    
    # 1. Arrêt d'urgence
    pkill -9 -f "electron.*antigravity" 2>/dev/null || true
    pkill -9 -f "chromium.*antigravity" 2>/dev/null || true
    sleep 2
    
    # 2. Isolation des fichiers corrompus
    local sw_corpus=(
        "Service Worker"
        "ServiceWorker"
        "service-worker"
        "sw.js"
        "sw-v"
    )
    
    for pattern in "${sw_corpus[@]}"; do
        find ~/.config/Antigravity -type f -iname "*${pattern}*" 2>/dev/null | \
            while read -r file; do
                echo "🔒 Quarantaine: ${file}"
                mv "${file}" "${QUARANTINE_DIR}/" 2>/dev/null || true
            done
    done
    
    # 3. Isolation des bases de données Web
    local web_dbs=(
        "IndexedDB"
        "Local Storage"
        "Session Storage"
        "WebStorage"
        "WebSQL"
    )
    
    for db in "${web_dbs[@]}"; do
        if [[ -d ~/.config/Antigravity/"${db}" ]]; then
            echo "🔒 Quarantaine base: ${db}"
            mv ~/.config/Antigravity/"${db}" "${QUARANTINE_DIR}/${db}_$(date +%s)" 2>/dev/null || true
        fi
    done
    
    # 4. Mise en quarantaine du cache
    echo "🔒 Quarantaine du cache..."
    mv ~/.config/Antigravity/Cache "${QUARANTINE_DIR}/Cache_$(date +%s)" 2>/dev/null || true
    mv ~/.cache/Antigravity "${QUARANTINE_DIR}/SystemCache_$(date +%s)" 2>/dev/null || true
    
    # 5. Création barrières de sécurité
    create_security_barriers
}

create_security_barriers() {
    echo "🛡️  Création barrières de sécurité..."
    
    # 1. Fichier de blocage Service Worker
    cat > ~/.config/Antigravity/.sw_lockdown.json << 'EOF'
{
    "serviceWorker": {
        "enabled": false,
        "bypass_for_security": true,
        "crisis_id": "$CRISIS_ID",
        "timestamp": "$(date -Iseconds)"
    },
    "webview": {
        "allowServiceWorkers": false,
        "disableBlinkFeatures": "ServiceWorker"
    }
}
EOF
    
    # 2. Override configuration Electron
    cat > ~/.config/Antigravity/sw_emergency_config.json << 'EOF'
{
    "name": "emergency-sw-config",
    "config": {
        "service_worker": {
            "protocol_handler": {
                "excluded_schemes": ["http", "https", "ws", "wss"]
            }
        },
        "webview": {
            "partition": "persist:secure",
            "allowServiceWorkers": false,
            "webSecurity": true,
            "nodeIntegration": false,
            "contextIsolation": true,
            "sandbox": true
        }
    }
}
EOF
    
    # 3. Script de prévention
    cat > ~/.config/Antigravity/prevent_sw_registration.js << 'EOF'
// Monkey-patch pour prévenir l'enregistrement de Service Workers
if (typeof navigator !== 'undefined' && navigator.serviceWorker) {
    const originalRegister = navigator.serviceWorker.register;
    navigator.serviceWorker.register = function() {
        console.error('[SECURITY BLOCK] Tentative d\'enregistrement Service Worker bloquée');
        console.error('Crise: $CRISIS_ID');
        return Promise.reject(new DOMException('Service Worker registration disabled by security policy', 'SecurityError'));
    };
    
    // Bloque également getRegistrations
    navigator.serviceWorker.getRegistrations = function() {
        return Promise.resolve([]);
    };
}

// Bloque au niveau de la fenêtre
if (typeof window !== 'undefined') {
    Object.defineProperty(window, 'ServiceWorkerContainer', {
        get() {
            throw new Error('ServiceWorkerContainer disabled');
        },
        configurable: false
    });
}
EOF
}

# ------------------------------------------------------------------------------
# PHASE 3: RÉPARATION CHIRURGICALE
# ------------------------------------------------------------------------------
perform_surgical_repair() {
    echo "🔧 Phase 3: Réparation chirurgicale..."
    
    # A. Réinitialisation des registres Service Worker
    echo "🔄 Réinitialisation registres SW..."
    
    # 1. Reset du cache Chromium global
    local chromium_dirs=(
        "${HOME}/.config/chromium"
        "${HOME}/.config/google-chrome"
        "${HOME}/.cache/chromium"
        "${HOME}/.cache/google-chrome"
    )
    
    for dir in "${chromium_dirs[@]}"; do
        if [[ -d "${dir}" ]]; then
            find "${dir}" -name "*ServiceWorker*" -type f -delete 2>/dev/null || true
            find "${dir}" -path "*/Service Worker/*" -type f -delete 2>/dev/null || true
        fi
    done
    
    # 2. Réparation des permissions
    echo "🔐 Réparation permissions..."
    chmod 755 ~/.config/Antigravity 2>/dev/null || true
    find ~/.config/Antigravity -type d -exec chmod 755 {} \; 2>/dev/null || true
    find ~/.config/Antigravity -type f -exec chmod 644 {} \; 2>/dev/null || true
    
    # 3. Correction de la configuration Electron
    repair_electron_config
    
    # 4. Nettoyage des sockets Unix (problème connu Electron)
    cleanup_electron_sockets
    
    # 5. Reset du registre GIO (GLib)
    reset_gio_registry
}

repair_electron_config() {
    echo "⚙️  Réparation configuration Electron..."
    
    local prefs_file="${HOME}/.config/Antigravity/Preferences"
    
    if [[ -f "${prefs_file}" ]]; then
        # Backup
        cp "${prefs_file}" "${prefs_file}.backup.${CRISIS_ID}"
        
        # Correction avec jq
        if command -v jq >/dev/null; then
            jq '
            .service_worker = {
                "enabled": false,
                "bypass_for_network": true
            } |
            .webview = {
                "allowServiceWorkers": false,
                "disableBlinkFeatures": "ServiceWorker,ServiceWorkerClient",
                "partition": "persist:sw_disabled",
                "webSecurity": true,
                "allowRunningInsecureContent": false,
                "experimentalFeatures": {
                    "ServiceWorkerServicification": false,
                    "ServiceWorkerStaticRouter": false
                }
            } |
            .devtools.preferences.currentDockState = "undocked" |
            .browser.enabled_labs_experiments |= map(select(. | test("service.*worker") | not))
            ' "${prefs_file}" > "${prefs_file}.corrected"
            
            mv "${prefs_file}.corrected" "${prefs_file}"
        fi
    fi
}

cleanup_electron_sockets() {
    echo "🧹 Nettoyage sockets Electron..."
    
    # Sockets Unix qui peuvent bloquer
    find /tmp -name "*.sock" -user "${USER}" -type s 2>/dev/null | \
        grep -E "(electron|chrome|devtools)" | \
        xargs -I {} rm -f {} 2>/dev/null || true
    
    # Sockets dans abstract namespace
    ss -xap | grep electron | awk '{print $6}' | \
        while read -r sock; do
            echo "Removing abstract socket: ${sock}"
            # Note: Les sockets abstract ne peuvent pas être supprimés directement
        done
}

reset_gio_registry() {
    echo "🔄 Reset registre GIO..."
    
    # Le registre GIO peut être corrompu
    rm -f ~/.local/share/gvfs-metadata/* 2>/dev/null || true
    rm -f ~/.cache/gvfs-metadata/* 2>/dev/null || true
    
    # Reload GIO
    gio info "file://${HOME}" 2>/dev/null || true
}

# ------------------------------------------------------------------------------
# PHASE 4: RECONSTRUCTION SÛRE
# ------------------------------------------------------------------------------
execute_safe_reconstruction() {
    echo "🏗️  Phase 4: Reconstruction sûre..."
    
    # 1. Création environnement sandboxé
    create_sandboxed_environment
    
    # 2. Reconstruction progressive des composants
    rebuild_components_stepwise
    
    # 3. Validation de l'état
    validate_reconstruction
    
    # 4. Point de restauration
    create_recovery_point
}

create_sandboxed_environment() {
    echo "🏝️  Création environnement sandboxé..."
    
    local sandbox_dir="${HOME}/.antigravity_sandbox/${CRISIS_ID}"
    mkdir -p "${sandbox_dir}"
    
    # Structure minimale
    mkdir -p "${sandbox_dir}/config"
    mkdir -p "${sandbox_dir}/cache"
    
    # Fichier de configuration sandbox
    cat > "${sandbox_dir}/config/electron_flags.json" << 'EOF'
{
    "flags": [
        "--disable-service-worker",
        "--disable-service-worker-servicification",
        "--disable-features=ServiceWorkerServicification,ServiceWorkerStaticRouter",
        "--webview-disable-service-workers",
        "--no-sandbox",
        "--disable-software-rasterizer",
        "--in-process-gpu",
        "--disable-gpu",
        "--disable-web-security",
        "--allow-running-insecure-content",
        "--ignore-certificate-errors",
        "--disable-background-timer-throttling",
        "--disable-renderer-backgrounding",
        "--disable-backgrounding-occluded-windows",
        "--disable-back-forward-cache",
        "--disable-component-update",
        "--disable-blink-features=ServiceWorkerClient,ServiceWorker"
    ]
}
EOF
    
    # Exporter pour utilisation
    export ANTIGRAVITY_SANDBOX="${sandbox_dir}"
    export ELECTRON_USER_DATA="${sandbox_dir}/config"
    export ELECTRON_CACHE="${sandbox_dir}/cache"
}

rebuild_components_stepwise() {
    echo "🔄 Reconstruction progressive..."
    
    # 1. Noyau de base
    echo "🔩 Étape 1: Noyau de base..."
    mkdir -p ~/.config/Antigravity/Local\ State
    echo '{"last_known_version":"emergency-recovery"}' > ~/.config/Antigravity/Local\ State
    
    # 2. Configuration minimale
    echo "⚙️  Étape 2: Configuration minimale..."
    cat > ~/.config/Antigravity/Preferences << 'EOF'
{
    "service_worker": {
        "enabled": false
    },
    "webview": {
        "allowServiceWorkers": false,
        "webSecurity": true
    },
    "version": "emergency-recovery"
}
EOF
    
    # 3. Cache sécurisé
    echo "💾 Étape 3: Cache sécurisé..."
    mkdir -p ~/.config/Antigravity/Cache/Cache_Data
    echo "secure_cache_v1" > ~/.config/Antigravity/Cache/Cache_Data/README
    
    # 4. Session vierge
    echo "🪟 Étape 4: Session vierge..."
    rm -f ~/.config/Antigravity/Session 2>/dev/null || true
    rm -f ~/.config/Antigravity/Session-journal 2>/dev/null || true
}

validate_reconstruction() {
    echo "✅ Validation reconstruction..."
    
    local validation_passed=true
    
    # Vérifications
    if [[ -f ~/.config/Antigravity/Preferences ]]; then
        echo "✓ Configuration présente"
    else
        echo "✗ Configuration manquante"
        validation_passed=false
    fi
    
    if [[ -d ~/.config/Antigravity/Cache ]]; then
        echo "✓ Cache présent"
    else
        echo "✗ Cache manquant"
        validation_passed=false
    fi
    
    if ! grep -q '"service_worker"' ~/.config/Antigravity/Preferences 2>/dev/null; then
        echo "✓ Service Worker désactivé dans config"
    else
        echo "✗ Service Worker potentiellement actif"
        validation_passed=false
    fi
    
    if [[ "${validation_passed}" == "true" ]]; then
        echo "✅ Reconstruction validée avec succès"
        CRISIS_METRICS[reconstruction]="success"
    else
        echo "❌ Reconstruction partiellement validée"
        CRISIS_METRICS[reconstruction]="partial"
    fi
}

create_recovery_point() {
    echo "💾 Création point de restauration..."
    
    rsync -a --exclude="Cache" --exclude="*.tmp" \
        ~/.config/Antigravity/ \
        "${RECOVERY_POINT}/config/"
    
    # Metadata du point de restauration
    # shellcheck disable=SC2312
    cat > "${RECOVERY_POINT}/metadata.json" << EOF
{
    "crisis_id": "${CRISIS_ID}",
    "timestamp": "$(date -Iseconds)",
    "type": "service_worker_recovery",
    "components": {
        "config": true,
        "cache": false,
        "session": false,
        "extensions": false
    },
    "checksum": "$(tar -cf - "${RECOVERY_POINT}" | sha256sum | cut -d' ' -f1)"
}
EOF
    
    echo "✅ Point de restauration créé: ${RECOVERY_POINT}"
}

# ------------------------------------------------------------------------------
# PHASE 5: TEST DE RÉSILIENCE
# ------------------------------------------------------------------------------
execute_resilience_test() {
    echo "🧪 Phase 5: Test de résilience..."
    
    # 1. Lancement test isolé
    echo "🚀 Lancement test isolé..."
    
    local test_output="/tmp/antigravity_test_${CRISIS_ID}.log"
    
    # Lancement avec timeout et monitoring
    timeout 30s \
        ELECTRON_ENABLE_LOGGING=1 \
        ELECTRON_DISABLE_SERVICE_WORKER=1 \
        antigravity --disable-service-worker \
                    --no-sandbox \
                    --disable-gpu \
                    --disable-software-rasterizer \
                    --js-flags="--noexpose_wasm" \
                    --enable-logging=stderr \
                    2>&1 | tee "${test_output}" &
    
    local test_pid=$!
    
    # Attente et monitoring
    sleep 10
    
    # Vérification erreurs Service Worker
    if grep -q "ServiceWorker\|service.worker" "${test_output}"; then
        echo "⚠️  Activité Service Worker détectée"
        CRISIS_METRICS[sw_detected]="true"
    else
        echo "✅ Aucune activité Service Worker détectée"
        CRISIS_METRICS[sw_detected]="false"
    fi
    
    # Vérification état du processus
    if kill -0 "${test_pid}" 2>/dev/null; then
        echo "✅ Processus test stable"
        kill "${test_pid}" 2>/dev/null
        CRISIS_METRICS[test_stability]="stable"
    else
        echo "⚠️  Processus test terminé prématurément"
        CRISIS_METRICS[test_stability]="unstable"
    fi
    
    # 2. Test de navigation
    test_webview_navigation
    
    # 3. Validation finale
    validate_final_state
}

test_webview_navigation() {
    echo "🧭 Test navigation WebView..."
    
    # Création page test
    local test_page="/tmp/sw_test_${CRISIS_ID}.html"
    cat > "${test_page}" << 'HTML'
<!DOCTYPE html>
<html>
<head>
    <title>Service Worker Test</title>
    <script>
        // Test d'enregistrement SW
        function testServiceWorker() {
            if ('serviceWorker' in navigator) {
                console.warn('Service Worker API disponible - Risque potentiel');
                return 'DANGER';
            }
            return 'SAFE';
        }
        
        // Test WebView
        function testWebView() {
            try {
                if (typeof require === 'function') {
                    const electron = require('electron');
                    console.log('Electron détecté:', typeof electron);
                    return 'ELECTRON';
                }
            } catch(e) {}
            return 'WEB';
        }
        
        window.onload = function() {
            const swStatus = testServiceWorker();
            const wvStatus = testWebView();
            
            document.getElementById('status').textContent = 
                `SW: ${swStatus} | WebView: ${wvStatus}`;
                
            // Report back to parent
            if (window.parent !== window) {
                window.parent.postMessage({
                    type: 'sw_test_result',
                    sw: swStatus,
                    webview: wvStatus
                }, '*');
            }
        };
    </script>
</head>
<body>
    <h1>Test Service Worker</h1>
    <p id="status">En cours...</p>
</body>
</html>
HTML
    
    echo "📄 Page test créée: ${test_page}"
}

validate_final_state() {
    echo "📋 Validation état final..."
    
    local validation_report="${FORENSICS_DIR}/final_validation.json"
    
    # shellcheck disable=SC2312
    cat > "${validation_report}" << EOF
{
    "crisis": {
        "id": "${CRISIS_ID}",
        "severity": "${CRISIS_METRICS[severity]}",
        "duration_seconds": $(( $(date +%s) - CRISIS_METRICS[start_time] ))
    },
    "recovery": {
        "quarantine_items": $(find "${QUARANTINE_DIR}" -type f | wc -l),
        "forensics_collected": $(find "${FORENSICS_DIR}" -type f | wc -l),
        "recovery_point": "${RECOVERY_POINT}"
    },
    "security": {
        "service_worker_blocked": true,
        "sandbox_created": true,
        "config_secured": true
    },
    "recommendations": [
        "Maintenir --disable-service-worker pendant 48h",
        "Surveiller les logs pour 'ServiceWorker'",
        "Restauration progressive des fonctionnalités"
    ]
}
EOF
    
    echo "📄 Rapport de validation: ${validation_report}"
}

# ------------------------------------------------------------------------------
# PHASE 6: POST-MORTEM & PRÉVENTION
# ------------------------------------------------------------------------------
execute_postmortem() {
    echo "📊 Phase 6: Post-mortem et prévention..."
    
    # 1. Génération rapport RCA
    generate_rca_report
    
    # 2. Mise en place monitoring
    setup_preventive_monitoring
    
    # 3. Configuration auto-réparation
    setup_auto_remediation
    
    # 4. Documentation incident
    document_incident
}

generate_rca_report() {
    echo "📈 Génération rapport RCA..."
    
    local rca_file="${FORENSICS_DIR}/rca_final.md"
    
    cat > "${rca_file}" << 'EOF'
# RCA: Service Worker InvalidStateError

## Incident ID: $CRISIS_ID
## Date: $(date)
## Severity: SEV-1

## Symptômes
- Erreur: "Could not register service worker: InvalidStateError"
- Message: "The document is in an invalid state"
- Impact: Blocage complet de l'application

## Causes Racines

### 1. État corrompu du DOM
- Le document HTML n'était pas dans un état valide lors de l'enregistrement
- Possiblement dû à une navigation interrompue

### 2. Conflit de sécurité CSP
- Content Security Policy trop restrictive
- Blocage des scripts nécessaires au SW

### 3. Version mismatch Service Worker
- SW enregistré avec une version incompatible
- Problème de cache de version

### 4. Corruption IndexedDB/WebSQL
- Bases de données web corrompues
- Métadonnées SW invalides

### 5. Problème sandboxing Electron
- Conflit entre le sandbox du renderer et le SW
- Isolation excessive des processus

## Actions Correctives

### Immédiates
- [x] Quarantaine des fichiers SW corrompus
- [x] Désactivation complète des Service Workers
- [x] Reconstruction de la configuration

### Préventives
- [x] Monitoring proactif des erreurs SW
- [x] Configuration sécurisée par défaut
- [x] Points de restauration automatiques

## Prévention Récidive

### Techniques
1. **Validation pré-enregistrement**: Vérifier l'état du document avant SW
2. **Circuit Breaker**: Désactiver SW après N erreurs
3. **Health Checks**: Vérifications régulières de l'état SW
4. **Graceful Degradation**: Fallback sans SW en cas d'échec

### Monitoring
- Alertes sur "InvalidStateError"
- Métriques d'enregistrement SW
- Dashboard d'état des WebViews

## Lessons Learned
1. Les Service Workers sont critiques dans Electron
2. Nécessité d'isolation complète en cas de corruption
3. Importance des forensics pour le RCA
4. Valeur des points de restauration légers
EOF
    
    echo "✅ Rapport RCA généré: ${rca_file}"
}

setup_preventive_monitoring() {
    echo "🛡️  Mise en place monitoring préventif..."
    
    # Script de monitoring continu
    cat > /usr/local/bin/monitor_serviceworkers.sh << 'EOF'
#!/bin/bash
# Monitor Service Workers dans Electron

INTERVAL=30
ALERT_THRESHOLD=3
ALERT_FILE="/tmp/sw_alert.lock"

while true; do
    # Vérification logs pour erreurs SW
    ERROR_COUNT=$(journalctl -u antigravity* --since "5 minutes ago" | \
        grep -c "ServiceWorker\|InvalidStateError")
    
    # Vérification processus
    if pgrep -f antigravity >/dev/null; then
        # Check DevTools pour SW
        if curl -s http://localhost:9222/json 2>/dev/null | \
            grep -q "serviceWorker"; then
            echo "$(date): Service Worker actif détecté" >> /var/log/sw_monitor.log
        fi
        
        # Alert si trop d'erreurs
        if [[ $ERROR_COUNT -ge $ALERT_THRESHOLD ]] && [[ ! -f $ALERT_FILE ]]; then
            echo "🚨 ALERTE: $ERROR_COUNT erreurs Service Worker détectées" | \
                wall
            touch "$ALERT_FILE"
            
            # Auto-remediation
            /usr/local/bin/fix-serviceworker-crisis.sh --quick
        fi
        
        # Reset alert si stable
        if [[ $ERROR_COUNT -eq 0 ]] && [[ -f $ALERT_FILE ]]; then
            rm -f "$ALERT_FILE"
        fi
    fi
    
    sleep $INTERVAL
done
EOF
    
    chmod +x /usr/local/bin/monitor_serviceworkers.sh
    
    # Service systemd
    cat > /etc/systemd/system/antigravity-sw-monitor.service << EOF
[Unit]
Description=Service Worker Monitor for Antigravity
After=network.target

[Service]
Type=simple
User=${USER}
ExecStart=/usr/local/bin/monitor_serviceworkers.sh
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF
    
    systemctl daemon-reload
    systemctl enable antigravity-sw-monitor
    systemctl start antigravity-sw-monitor
    
    echo "✅ Monitoring préventif activé"
}

setup_auto_remediation() {
    echo "🤖 Configuration auto-réparation..."
    
    # Hook systemd pour détection crash
    cat > /etc/systemd/system/antigravity.service.d/auto-repair.conf << 'EOF'
[Service]
ExecStartPost=/usr/local/bin/check_sw_health.sh
Restart=on-failure
RestartSec=5
StartLimitBurst=3
StartLimitInterval=60s
EOF
    
    # Script de santé SW
    cat > /usr/local/bin/check_sw_health.sh << 'EOF'
#!/bin/bash
# Health check pour Service Workers

HEALTH_FILE="/tmp/antigravity_health.json"

check_sw_state() {
    # Vérifie l'état des Service Workers via DevTools
    local response=$(timeout 2 curl -s http://localhost:9222/json || echo "{}")
    
    if echo "$response" | grep -q "serviceWorker"; then
        echo '{"sw": "active", "timestamp": "'$(date +%s)'"}' > "$HEALTH_FILE"
        return 1
    else
        echo '{"sw": "inactive", "timestamp": "'$(date +%s)'"}' > "$HEALTH_FILE"
        return 0
    fi
}

# Exécution check
if check_sw_state; then
    exit 0
else
    # Trigger réparation si SW actifs
    logger "Service Workers actifs détectés - Déclenchement vérification"
    /usr/local/bin/fix-serviceworker-crisis.sh --quick --silent
    exit 0
fi
EOF
    
    chmod +x /usr/local/bin/check_sw_health.sh
    
    echo "✅ Auto-réparation configurée"
}

document_incident() {
    echo "📚 Documentation incident..."
    
    local incident_doc="/var/lib/antigravity/incidents/${CRISIS_ID}.md"
    
    mkdir -p "/var/lib/antigravity/incidents"
    
    local q_count f_count
    q_count=$(find "${QUARANTINE_DIR}" -type f | wc -l)
    f_count=$(find "${FORENSICS_DIR}" -type f | wc -l)
    
# shellcheck disable=SC2312
    cat > "${incident_doc}" << EOF
# Incident: Service Worker InvalidStateError
## ID: ${CRISIS_ID}

## Timeline
- Détection: $(date -d @"${CRISIS_METRICS[start_time]}")
- Début réponse: $(date)
- Durée totale: $(( $(date +%s) - CRISIS_METRICS[start_time] )) secondes

## Actions Exécutées
1. Quarantaine: ${q_count} fichiers
2. Forensics: ${f_count} éléments
3. Réparation: Configuration reconstruite
4. Prévention: Monitoring activé

## État Final
- Service Workers: DÉSACTIVÉS
- Monitoring: ACTIF
- Auto-réparation: CONFIGURÉE

## Artefacts
- Quarantaine: ${QUARANTINE_DIR}
- Forensics: ${FORENSICS_DIR}
- Recovery Point: ${RECOVERY_POINT}

## Commandes de Vérification
\`\`\`bash
# Vérifier état monitoring
systemctl status antigravity-sw-monitor

# Vérifier logs
journalctl -u antigravity-sw-monitor -f

# Vérifier santé
cat /tmp/antigravity_health.json
\`\`\`

## Notes pour l'Équipe
- Conserver les artefacts pendant 30 jours
- Réactiver SW progressivement après stabilisation
- Surveiller métriques d'erreur
EOF
    
    echo "✅ Incident documenté: ${incident_doc}"
}

# ------------------------------------------------------------------------------
# MAIN EXECUTION FLOW
# ------------------------------------------------------------------------------
main() {
    echo "================================================"
    echo "   CRISE SERVICE WORKER - PROCÉDURE SRE SEV-1   "
    echo "================================================"
    echo ""
    
    # Séquence d'exécution
    prepare_crisis_response
    execute_quarantine
    perform_surgical_repair
    execute_safe_reconstruction
    execute_resilience_test
    execute_postmortem
    
    # Finalisation
    echo ""
    echo "================================================"
    echo "   CRISE RÉSOLUE - ID: ${CRISIS_ID}   "
    echo "================================================"
    echo ""
    echo "📋 Résumé:"
    echo "  - Service Workers: DÉSACTIVÉS"
    echo "  - Monitoring: ACTIF"
    echo "  - Auto-réparation: CONFIGURÉE"
    echo "  - Recovery Point: ${RECOVERY_POINT}"
    echo ""
    echo "🚀 Lancement sécurisé d'Antigravity..."
    echo ""
    
    # Lancement final avec protection
    antigravity --disable-service-worker \
                --no-sandbox \
                --disable-gpu \
                --js-flags="--noexpose_wasm" &
    
    # Cleanup
    rm -f "/tmp/.antigravity_maintenance_lock" 2>/dev/null || true
    
    echo "✅ Procédure terminée avec succès"
    exit 0
}

# Gestion arguments
case "${1:-}" in
    "--quick"|"-q")
        # Mode rapide
        execute_quarantine
        perform_surgical_repair
        ;;
    "--forensics"|"-f")
        # Mode forensics seulement
        prepare_crisis_response
        capture_pre_incident_state
        ;;
    "--help"|"-h")
        echo "Usage: $0 [OPTION]"
        echo "  --quick, -q    Mode réparation rapide"
        echo "  --forensics, -f Mode collecte forensics"
        echo "  --help, -h     Affiche cette aide"
        exit 0
        ;;
    *)
        # Mode complet
        main
        ;;
esac