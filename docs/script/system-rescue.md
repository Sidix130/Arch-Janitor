# Documentation : system-rescue.sh

`system-rescue.sh` est un script de réparation automatique conçu pour les systèmes Arch Linux utilisant Btrfs et systemd-boot. Il offre des fonctionnalités de diagnostic et de réparation ciblées ou complètes.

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
    subgraph INPUT["🚀 Entrée"]
        USER["Utilisateur (Sudo)"]
        ARGS["🔀 Parse Arguments<br/>(--full, --diagnostic, etc.)"]
    end

    %% === Cœur de Réparation ===
    subgraph CORE["🧠 Cœur de Réparation"]
        direction LR
        MAIN["Main Controller"]
        
        subgraph DIAG["🔍 Module Diagnostic"]
            CHECK_FS["Check FS (Btrfs)"]
            CHECK_SWAP["Check Swap"]
            CHECK_BOOT["Check Bootloader"]
            CHECK_SERV["Check Services"]
        end

        subgraph REPAIR["🛠️ Module Réparation"]
            REP_SWAP["Repair Swap<br/>(NoCOW, mkswap)"]
            REP_BOOT["Repair Boot<br/>(systemd-boot)"]
            REP_FSTAB["Repair Fstab<br/>(Cleanup)"]
            REP_INIT["Rebuild Initramfs<br/>(mkinitcpio)"]
        end
    end

    %% === Sortie ===
    subgraph OUTPUT["📤 Sortie"]
        LOG["📄 Log File<br/>(/tmp/system-rescue-*.log)"]
        TERM["🖥️ Terminal Output"]
    end

    %% === Flux ===
    USER ==> ARGS
    ARGS ==> MAIN

    MAIN ==> DIAG
    MAIN ==> REPAIR

    DIAG ==> CHECK_FS
    DIAG ==> CHECK_SWAP
    DIAG ==> CHECK_BOOT
    DIAG ==> CHECK_SERV

    REPAIR ==> REP_SWAP
    REPAIR ==> REP_BOOT
    REPAIR ==> REP_FSTAB
    REPAIR ==> REP_INIT

    CHECK_FS ==> LOG
    CHECK_SWAP ==> LOG
    REP_SWAP ==> LOG
    REP_BOOT ==> LOG

    LOG ==> TERM

    %% === Styles ===
    classDef input fill:#1c2b3a,stroke:#58a6ff,color:#ffffff;
    classDef core fill:#1f3027,stroke:#3fb950,color:#ffffff;
    classDef diag fill:#2b2b1f,stroke:#e3b341,color:#ffffff;
    classDef repair fill:#3a1c1c,stroke:#ff7b72,color:#ffffff;
    classDef output fill:#1f303a,stroke:#6dd5ff,color:#ffffff;

    class USER,ARGS input
    class MAIN core
    class DIAG,CHECK_FS,CHECK_SWAP,CHECK_BOOT,CHECK_SERV diag
    class REPAIR,REP_SWAP,REP_BOOT,REP_FSTAB,REP_INIT repair
    class LOG,TERM output

    %% === Liens ===
    linkStyle default stroke:#58a6ff,stroke-width:3px,opacity:0.8;

    direction TB
```

## 📋 Aperçu

- **Rôle** : Réparation d'urgence et maintenance corrective.
- **Cible** : Arch Linux + Btrfs + Systemd-boot.
- **Usage** : `sudo ./system-rescue.sh [OPTION]`

## 🚀 Options

| Option | Description |
| :--- | :--- |
| `--diagnostic` | Exécute uniquement les vérifications (FS, Swap, Boot, Services). |
| `--repair-swap` | Recrée le fichier swap avec les attributs Btrfs corrects (NoCOW). |
| `--repair-boot` | Réinstalle systemd-boot et régénère les entrées de loader. |
| `--repair-fstab` | Nettoie et simplifie `/etc/fstab`. |
| `--full` | Exécute le diagnostic puis toutes les réparations (Défaut). |

## 🔍 Analyse de la Logique (Critères Hexagonaux)

1. **Qui prend des décisions ?**
    - **Logique de décision forte** : Le script diagnostique l'état du système (ex: détection Btrfs, présence swapfile) et décide des actions à entreprendre.
    - **Classification** : Service de Domaine / Cas d'Utilisation de Réparation.

2. **À quel point est-ce interchangeable ?**
    - **Fonction** : Réparation système.
    - **Implémentation** : Très couplée à Arch Linux (`mkinitcpio`, `pacman`), Btrfs (`btrfs property`) et Systemd-boot (`bootctl`). Difficilement interchangeable sans réécriture majeure pour d'autres OS/Bootloaders.

3. **Comment le tester ?**
    - **Complexité de test** : Élevée. Nécessite des privilèges root et modifie des fichiers système critiques (`/etc/fstab`, `/boot`). Les tests doivent impérativement être exécutés dans une VM ou un conteneur jetable.

## ⚠️ Actions Critiques

- **Modification de partition** : Touche à `/boot/efi`.
- **Système de fichiers** : Modifie les attributs de fichiers et le swap.
- **Configuration** : Altère `/etc/fstab`.
