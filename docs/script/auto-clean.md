# Documentation : auto-clean.sh (Installateur d'Automatisation)

`auto-clean.sh` est un script d'installation conçu pour automatiser la maintenance système via `systemd`. Il installe le script `arch-janitor.sh` (renommé `maintenance`) et configure les services et timers nécessaires.

## 🏗️ Architecture Logicielle

```mermaid
%%{init: {
  "theme": "dark",
  "themeVariables": {
    "background": "#0b1220",
    "fontFamily": "Inter, sans-serif",
    "fontSize": "14px",
    "primaryColor": "#1f3027",
    "secondaryColor": "#1c2b3a",
    "tertiaryColor": "#342c1b",
    "primaryBorderColor": "#ffffff",
    "secondaryBorderColor": "#58a6ff",
    "tertiaryBorderColor": "#e3b341",
    "lineColor": "#58a6ff",
    "textColor": "#e6edf3",
    "clusterBkg": "#0b1220",
    "clusterBorder": "#ffffff"
  },
  "flowchart": { 
    "curve": "cardinal",
    "rankSpacing": 80,
    "nodeSpacing": 100,
    "htmlLabels": true
  }
}}%%
flowchart TD
    %% === Entrée ===
    subgraph INPUT["🚀 Installation"]
        direction LR
        ADMIN["Administrateur (Sudo)"]
    end

    %% === Processus ===
    subgraph PROCESS["⚙️ Processus d'Installation"]
        START["auto-clean.sh"]
        
        subgraph PRE["🔍 Validation"]
            direction LR
            REQ["Check Prerequisites<br/>(Root, maintenance.sh)"]
        end

        subgraph INST["📦 Déploiement"]
            direction LR
            COPY["Copy to /usr/local/bin"]
            DIR["Create /etc & /var/log"]
            CONF["Generate Default Config"]
        end

        subgraph SYSTEMD["⚡ Orchestration Systemd"]
            direction LR
            SERV["Create Service Unit"]
            TIME["Create Timer Unit"]
            ENAB["Enable & Start Timer"]
        end

        subgraph UNINST["🗑️ Nettoyage"]
            direction LR
            UN["Create Uninstall Script"]
        end
    end

    %% === Sortie ===
    subgraph OUTPUT["📤 Système Actif"]
        direction LR
        ACTIVE["Maintenance Automatisée<br/>(Hebdomadaire)"]
    end

    %% === Flux ===
    ADMIN ==> START
    START ==> REQ
    REQ ==> COPY
    COPY ==> DIR
    DIR ==> CONF
    CONF ==> SERV
    SERV ==> TIME
    TIME ==> ENAB
    ENAB ==> UN
    UN ==> ACTIVE

    %% === Styles ===
    classDef input fill:#1c2b3a,stroke:#58a6ff,color:#ffffff;
    classDef process fill:#1f3027,stroke:#3fb950,color:#ffffff;
    classDef pre fill:#2b2b1f,stroke:#e3b341,color:#ffffff;
    classDef inst fill:#1c1c3a,stroke:#8b7bff,color:#ffffff;
    classDef systemd fill:#3a1c1c,stroke:#ff7b72,color:#ffffff;
    classDef output fill:#1f303a,stroke:#6dd5ff,color:#ffffff;

    class ADMIN input
    class START process
    class REQ pre
    class COPY,DIR,CONF inst
    class SERV,TIME,ENAB systemd
    class ACTIVE output

    %% === Liens ===
    linkStyle default stroke:#58a6ff,stroke-width:3px,opacity:0.8;

    direction TB
```

## 📋 Aperçu

- **Rôle** : Installateur d'automatisation (Systemd Service/Timer).
- **Usage** : `sudo ./cron/auto-clean.sh`

## 🛠️ Actions d'Installation

1. **Vérification des prérequis** : Privilèges root, existence de `maintenance.sh`, présence de `systemd`.
2. **Installation du script** : Copie `maintenance.sh` vers `/usr/local/bin/maintenance`.
3. **Configuration** :
    - Crée `/etc/system-maintenance/` pour la configuration.
    - Crée `/var/log/system-maintenance/` pour les logs.
    - Génère un fichier de configuration par défaut (`maintenance.conf`).
4. **Service Systemd** : Crée `system-maintenance.service` (Type=oneshot).
5. **Timer Systemd** : Crée `system-maintenance.timer` pour une exécution hebdomadaire (Dimanche 3h, Mercredi 4h).
6. **Désinstallateur** : Génère `/usr/local/bin/uninstall-maintenance-automation.sh`.

## 🔍 Analyse de la Logique (Critères Hexagonaux)

1. **Qui prend des décisions ?**
    - **Logique de décision d'installation** : Vérifie l'état actuel du système pour décider s'il faut écraser des fichiers ou créer des backups.
    - **Classification** : Script d'installation / Provisioning.

2. **À quel point est-ce interchangeable ?**
    - **Fonction** : Automatisation de la maintenance.
    - **Implémentation** : Spécifique à `systemd`. On pourrait utiliser `cron` ou un autre planificateur.

3. **Comment le tester ?**
    - **Complexité de test** : Moyenne. Nécessite de vérifier la création correcte des fichiers, les permissions et le chargement des unités systemd dans un environnement isolé.

## ⚙️ Fichiers Installés

| Chemin | Description |
| :--- | :--- |
| `/usr/local/bin/maintenance` | Le script de maintenance principal. |
| `/etc/system-maintenance/maintenance.conf` | Fichier de configuration. |
| `/etc/systemd/system/system-maintenance.service` | Unité de service systemd. |
| `/etc/systemd/system/system-maintenance.timer` | Unité de timer systemd. |
| `/usr/local/bin/uninstall-maintenance-automation.sh` | Script pour tout supprimer proprement. |
