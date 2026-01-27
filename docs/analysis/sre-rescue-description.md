# Antigravity SRE Rescue - Description Détaillée

Le script `antigravity-sre-rescue.sh` est un outil d'auto-remédiation et de maintenance pour l'application Antigravity sur Arch Linux. Il est conçu selon les principes du **Site Reliability Engineering (SRE)** et utilise une **Architecture Hexagonale** pour séparer la logique métier des détails techniques.

```ASCII
┌─────────────────────────────────────────────────┐
│                  PORTS (Business)               │
│  • ARRETER_PROPREMENT                           │
│  • SAUVEGARDER_ETAT                             │
│  • DIAGNOSTIQUER (RCA)                          │
│  • PREVENIR_RECIDIVE                            │
└───────────────┬─────────────────────────────────┘
                │
┌───────────────▼─────────────────────────────────┐
│              USE CASES (Core)                   │
│  • PerformRCA() - Analyse cause racine          │
│  • IntelligentRepair() - Auto-remediation       │
│  • PreventRecurrence() - Mesures préventives    │
└───────────────┬─────────────────────────────────┘
                │
┌───────────────▼─────────────────────────────────┐
│             ADAPTERS (Techniques)               │
│  • Logger() - Observabilité                     │
│  • Metrics() - Télémétrie SRE                   │
│  • ProcessManager() - Gestion processus         │
└─────────────────────────────────────────────────┘
```

## Principes Fondamentaux

- **Idempotence** : Le script peut être exécuté plusieurs fois sans effets secondaires indésirables.
- **Réversibilité** : Des sauvegardes sont effectuées avant toute modification majeure.
- **Observabilité** : Chaque action est logguée de manière structurée (JSON) et des métriques sont générées pour Prometheus/Grafana.
- **Automatisation** : Intégration avec `systemd` et `cron` pour une remédiation sans intervention humaine.

## Composants Principaux

### 1. Ports (Interfaces)

Le script définit deux types de ports :

- **BUSINESS_PORTS** : Actions métier (Arrêter, Sauvegarder, Diagnostiquer, Réparer, Relancer, Monitorer).
- **TECHNICAL_PORTS** : Capacités techniques (Logging, Télémétrie, Backup, Gestion de processus, Health Check).

### 2. Adapters (Implémentations)

- **Logger** : Produit des logs structurés JSON pour ELK/Loki et des logs colorés pour la console.
- **Metrics** : Expose des métriques au format OpenMetrics pour `node_exporter`.
- **ProcessManager** : Gère l'arrêt gracieux (SIGTERM) ou forcé (SIGKILL) des processus.

### 3. Use Cases (Cœur Hexagonal)

- **PerformRCA (Root Cause Analysis)** : Collecte des logs, métriques système et états de configuration pour identifier la cause d'un crash. Génère un rapport Markdown.
- **BackupState** : Effectue des sauvegardes complètes ou incrémentales (via BTRFS snapshots ou rsync hardlinks) avec un manifeste JSON.
- **IntelligentRepair** : Applique des correctifs basés sur le diagnostic (ex: désactivation du GPU, augmentation du swap, nettoyage de la config).
- **PreventRecurrence** : Déploie des services `systemd` monitorés, des cron jobs de maintenance et des règles d'alerte Prometheus.

### 4. Orchestrateur

La fonction `MainOrchestrator` coordonne les use cases selon différents modes :

- `full_recovery` : Workflow complet (RCA -> Backup -> Stop -> Repair -> Restart).
- `quick_fix` : Nettoyage rapide des caches et relance.
- `preventive_maintenance` : Nettoyage des logs et rotation des backups.
- `health_check` : Vérification proactive de la santé de l'application.

## Intégrations Externes

- **Systemd** : Gestion du cycle de vie du service.
- **Prometheus/Node Exporter** : Collecte des métriques.
- **Redis** : Stockage temporaire des métriques temps-réel.
- **Journald** : Centralisation des logs système.
