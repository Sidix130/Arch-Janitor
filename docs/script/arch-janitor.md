# Documentation : arch-janitor.sh

`arch-janitor.sh` est le script principal de maintenance pour les systèmes Arch Linux utilisant le système de fichiers Btrfs. Il orchestre plusieurs modules de nettoyage, d'optimisation et de sécurité.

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
    %% === Entrée & Initialisation ===
    subgraph INIT["🚀 Initialisation"]
        direction LR
        START["Utilisateur / Cron"]
        ARGS["🔀 Parse Arguments<br/>(--quick, --full, --auto)"]
        CONF["⚙️ Load Config<br/>(/etc/system-maintenance.conf)"]
        REQ["🔍 Check Requirements<br/>(Root, Btrfs, Deps)"]
    end

    %% === Cœur de Maintenance ===
    subgraph CORE["🧠 Cœur de Maintenance"]
        ORCH["Orchestrateur Principal"]
        
        subgraph PKG["📦 Module Paquets"]
            M_PKG["Mise à jour & Nettoyage"]
            REFL["Reflector"]
            PAC["Pacman -Syu"]
            ORPH["Orphelins / Noyaux"]
        end

        subgraph BTRFS["💾 Module Btrfs"]
            M_BTRFS["Gestion FS & Snapshots"]
            BAL["Balance"]
            SCRUB["Scrub"]
            SNAP["Snapper"]
        end

        subgraph SYS["⚙️ Module Système"]
            M_SYS["Optimisation & Santé"]
            JOURN["Journaux"]
            CACHE["Caches / Temp"]
            SSD["fstrim"]
        end
    end

    %% === Sortie & Logs ===
    subgraph OUT["📤 Sortie"]
        direction LR
        LOG["📄 Log File<br/>(/var/log/system-maintenance.log)"]
        REP["📊 Rapport Final"]
        NOTIF["🔔 Notifications<br/>(notify-send / wall)"]
    end

    %% === Flux ===
    START ==> ARGS
    ARGS ==> CONF
    CONF ==> REQ
    REQ ==> ORCH
    
    ORCH ==> M_PKG
    ORCH ==> M_BTRFS
    ORCH ==> M_SYS

    M_PKG ==> REFL
    REFL ==> PAC
    PAC ==> ORPH
    ORPH ==> LOG
    
    M_BTRFS ==> BAL
    BAL ==> SCRUB
    SCRUB ==> SNAP
    SNAP ==> LOG
    
    M_SYS ==> JOURN
    JOURN ==> CACHE
    CACHE ==> SSD
    SSD ==> LOG

    LOG ==> REP
    REP ==> NOTIF

    %% === Styles ===
    classDef init fill:#1c2b3a,stroke:#58a6ff,color:#ffffff;
    classDef core fill:#1f3027,stroke:#3fb950,color:#ffffff;
    classDef pkg fill:#2b2b1f,stroke:#e3b341,color:#ffffff;
    classDef btrfs fill:#1c1c3a,stroke:#8b7bff,color:#ffffff;
    classDef sys fill:#3a1c1c,stroke:#ff7b72,color:#ffffff;
    classDef out fill:#1f303a,stroke:#6dd5ff,color:#ffffff;

    class START,ARGS,CONF,REQ init
    class ORCH core
    class M_PKG,REFL,PAC,ORPH pkg
    class M_BTRFS,BAL,SCRUB,SNAP btrfs
    class M_SYS,JOURN,CACHE,SSD sys
    class LOG,REP,NOTIF out

    %% === Liens ===
    linkStyle default stroke:#58a6ff,stroke-width:3px,opacity:0.8;

    direction TB
```

## 📋 Aperçu

- **Rôle** : Orchestrateur de maintenance système.
- **Cible** : Arch Linux + Btrfs.
- **Usage** : `sudo ./arch-janitor.sh [OPTION]`

## 🚀 Options

| Option | Description |
| :--- | :--- |
| `--quick` | Maintenance rapide (5 min) - Paquets seulement. |
| `--full` | Maintenance complète (20 min) - Tous les modules (Défaut). |
| `--auto` | Mode automatique sans interaction (pour cron). |
| `--debug` | Mode debug avec sortie verbeuse. |
| `--help` | Affiche l'aide. |
| `--version` | Affiche la version. |

## 🛠️ Modules de Maintenance

### 1. Gestion des Paquets

- Mise à jour des miroirs avec `reflector`.
- Mise à jour système complète (`pacman -Syu`).
- Nettoyage du cache pacman (`paccache`).
- Suppression des paquets orphelins.
- Nettoyage des anciens noyaux.
- Détection des fichiers `.pacnew` et `.pacsave`.

### 2. Gestion Btrfs et Snapshots

- Analyse de l'utilisation du système de fichiers.
- Balance Btrfs (si le seuil est dépassé).
- Vérification de l'intégrité des données (`scrub`).
- Nettoyage automatique des snapshots `Snapper`.
- Création de snapshots manuels de maintenance.

### 3. Optimisation Système

- Limitation de la taille des journaux `systemd`.
- Nettoyage des caches utilisateur (`~/.cache`).
- Nettoyage des fichiers temporaires (`/tmp`, `/var/tmp`).
- Vérification des services en échec.
- Optimisation SSD (`fstrim`).

## 🔍 Analyse de la Logique (Critères Hexagonaux)

1. **Qui prend des décisions ?**
    - **Logique de décision présente** : Le script contient de nombreuses décisions basées sur l'état du système (ex: seuil de balance Btrfs, présence de batterie, détection de paquets orphelins).
    - **Classification** : Orchestrateur complexe. C'est un candidat pour devenir un `Service de Domaine` ou être découpé en `Use Cases`.

2. **À quel point est-ce interchangeable ?**
    - **Fonction** : Fondamentale (Maintenance système).
    - **Implémentation** : Spécifique à Arch Linux (`pacman`) et Btrfs. Cependant, la logique d'orchestration pourrait être portée sur d'autres systèmes en changeant les adapters.

3. **Comment le tester ?**
    - **Complexité de test** : Élevée. Nécessite de mocker des états système complexes (espace disque, batterie, sortie de commandes pacman) pour vérifier que les bonnes décisions sont prises.

## ⚠️ Prérequis

- Privilèges `root`.
- `btrfs-progs`, `pacman`, `systemd`.
- Recommandés : `snapper`, `reflector`, `arch-audit`, `pacman-contrib`.
