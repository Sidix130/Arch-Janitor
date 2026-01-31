# Documentation : BashMill (Framework de Test Système)

BashMill est un framework de test d'infrastructure intégré à Arch-Janitor. Il utilise des conteneurs LXD pour exécuter des tests système complets dans des environnements isolés et stériles.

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
    subgraph INPUT["🚀 Déclencheur"]
        direction LR
        USER["Utilisateur / CI"]
        SCRIPT["Script Cible<br/>(TheGrain.sh)"]
    end

    %% === Le Moulin (TheMill) ===
    subgraph MILL["⚙️ Le Moulin (TheMill.sh)"]
        INIT["Initialisation<br/>(Logs, Args)"]
        
        subgraph LXD["📦 Gestion LXD"]
            direction LR
            CREATE["Launch Container<br/>(Debian 12)"]
            SNAP["Snapshot Initial"]
            RESTORE["Restore Snapshot"]
        end

        subgraph EXEC["🧪 Exécution"]
            direction LR
            RUN["Run Script<br/>(Timeout, User)"]
            VALID["Validate Output<br/>(Patterns)"]
        end

        subgraph DEBUG["🔍 Diagnostic"]
            direction LR
            DIFF["FS Diff"]
            KEEP["Keep Container"]
        end
    end

    %% === Sortie ===
    subgraph OUTPUT["📤 Résultats"]
        direction LR
        LOG["📄 Logs & Rapports"]
        STATUS["✅/❌ Exit Code"]
    end

    %% === Flux ===
    USER ==> INIT
    SCRIPT ==> INIT
    INIT ==> CREATE
    CREATE ==> SNAP
    SNAP ==> RUN
    
    RUN ==> VALID
    VALID ==> STATUS
    
    RUN -.->|Échec/Retry| RESTORE
    RESTORE -.-> RUN
    
    VALID -.->|Échec| DIFF
    DIFF ==> KEEP
    KEEP ==> LOG

    %% === Styles ===
    classDef input fill:#1c2b3a,stroke:#58a6ff,color:#ffffff;
    classDef mill fill:#1f3027,stroke:#3fb950,color:#ffffff;
    classDef lxd fill:#2b2b1f,stroke:#e3b341,color:#ffffff;
    classDef exec fill:#1c1c3a,stroke:#8b7bff,color:#ffffff;
    classDef debug fill:#3a1c1c,stroke:#ff7b72,color:#ffffff;
    classDef output fill:#1f303a,stroke:#6dd5ff,color:#ffffff;

    class USER,SCRIPT input
    class INIT mill
    class CREATE,SNAP,RESTORE lxd
    class RUN,VALID exec
    class DIFF,KEEP debug
    class LOG,STATUS output

    %% === Liens ===
    linkStyle default stroke:#58a6ff,stroke-width:3px,opacity:0.8;

    direction TB
```

## 📋 Aperçu

- **Localisation** : `tests/bashmill/`
- **Script Principal** : `TheMill.sh`
- **Usage** : Tests d'intégration lourds, validation de scripts d'installation, simulation de pannes.

## 🚀 Utilisation

```bash
# Lancer un test sur un script spécifique
./tests/bashmill/TheMill.sh --script-path ./mon-script-a-tester.sh

# Mode interactif (garde le conteneur en cas de succès)
./tests/bashmill/TheMill.sh --script-path ./mon-script.sh --interactive
```

## 🔧 Fonctionnalités

1. **Isolation Totale** : Utilise des conteneurs LXD (Debian 12 par défaut) pour garantir qu'aucun test n'affecte la machine hôte.
2. **Snapshots & Rollback** : Capacité de revenir à l'état initial pour retenter un test sans recréer le conteneur (gain de temps).
3. **Validation par Patterns** : Vérifie la présence de phrases clés dans la sortie standard pour valider le succès fonctionnel.
4. **Diagnostic Avancé** : En cas d'échec, génère un diff du système de fichiers pour voir exactement ce que le script a modifié.

## ⚠️ Prérequis

- `lxd` installé et configuré.
- L'utilisateur doit être membre du groupe `lxd`.
