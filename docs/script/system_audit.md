# Documentation : system_audit.sh

`system_audit.sh` est un outil d'inventaire complet conçu pour générer un rapport détaillé de l'état du système avant une migration ou une réinstallation majeure. Il collecte des informations sur le matériel, les paquets, les configurations utilisateur et système, ainsi que l'état des volumes Btrfs.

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
    subgraph INPUT["🚀 Déclenchement"]
        direction LR
        USER["Utilisateur (Root/Sudo)"]
    end

    %% === Processus d'Audit ===
    subgraph PROCESS["🔍 Processus d'Audit"]
        MAIN["Main Controller"]
        INIT["Initialisation<br/>(Log & Rapport)"]

        subgraph COLLECT["📊 Modules de Collecte"]
            direction LR
            SYS["Système<br/>(CPU, RAM, Disques)"]
            PKG["Paquets<br/>(Pacman, AUR, Orphelins)"]
            USER_CFG["Config Utilisateur<br/>(Dotfiles, .config)"]
            SYS_CFG["Config Système<br/>(Services, Fstab)"]
            BTRFS["Btrfs<br/>(Volumes, Snapshots)"]
            NET["Réseau<br/>(IP, Routes, Firewall)"]
            DESK["Bureau<br/>(Thèmes, Apps)"]
            GAME["Gaming<br/>(GPU, Steam, Lutris)"]
        end

        SUM["Génération Résumé<br/>& Recommandations"]
    end

    %% === Sortie ===
    subgraph OUTPUT["📤 Rapports"]
        direction LR
        REP_TXT["Rapport Global<br/>(audit_complet_*.txt)"]
        LISTS["Listes Spécifiques<br/>(packages_*.txt)"]
        LOG["Log d'Exécution"]
    end

    %% === Flux ===
    USER ==> MAIN
    MAIN ==> INIT
    INIT ==> SYS
    SYS ==> PKG
    PKG ==> USER_CFG
    USER_CFG ==> SYS_CFG
    SYS_CFG ==> BTRFS
    BTRFS ==> NET
    NET ==> DESK
    DESK ==> GAME
    GAME ==> SUM
    
    SUM ==> REP_TXT
    PKG -.-> LISTS
    SYS_CFG -.-> LISTS
    INIT -.-> LOG

    %% === Styles ===
    classDef input fill:#1c2b3a,stroke:#58a6ff,color:#ffffff;
    classDef process fill:#1f3027,stroke:#3fb950,color:#ffffff;
    classDef collect fill:#2b2b1f,stroke:#e3b341,color:#ffffff;
    classDef output fill:#1f303a,stroke:#6dd5ff,color:#ffffff;

    class USER input
    class MAIN,INIT,SUM process
    class SYS,PKG,USER_CFG,SYS_CFG,BTRFS,NET,DESK,GAME collect
    class REP_TXT,LISTS,LOG output

    %% === Liens ===
    linkStyle default stroke:#58a6ff,stroke-width:3px,opacity:0.8;

    direction TB
```

## 📋 Aperçu

- **Rôle** : Audit pré-migration / Inventaire système.
- **Cible** : Arch Linux (avec support spécifique Btrfs/Gaming).
- **Sortie** : `~/audit_migration/`

## 🔍 Fonctionnalités Clés

1. **Inventaire Matériel & Système** : CPU, RAM, Disques, Uptime, Noyau.
2. **Analyse des Paquets** :
    - Liste des paquets explicites (pour réinstallation).
    - Liste des paquets AUR.
    - Identification des paquets orphelins.
    - Détection des fichiers `.pacnew` / `.pacsave`.
3. **Configurations** :
    - Identification des dossiers volumineux dans `.config` et `.local`.
    - Sauvegarde automatique des fichiers critiques (`/etc/fstab`, `/etc/pacman.conf`, etc.).
    - Liste des services systemd activés.
4. **Spécifique Arch/Btrfs** :
    - État des volumes et sous-volumes Btrfs.
    - Liste des snapshots Snapper.
5. **Environnement Utilisateur** :
    - Détection de l'environnement de bureau.
    - Inventaire des applications gaming (Steam, Lutris, Drivers GPU).

## 🚀 Utilisation

```bash
# Lancer l'audit (recommandé avec sudo pour l'accès complet)
sudo ./src/audit/system_audit.sh
```

Le rapport sera généré dans `~/audit_migration/` avec un horodatage unique.
