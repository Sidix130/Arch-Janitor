# Documentation : bootstrap.sh (Initialisation des Tests)

`bootstrap.sh` est un script utilitaire chargé de préparer l'environnement de test local en installant les dépendances nécessaires (Bats-core et ses bibliothèques).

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
        START["run_tests.sh / Manuel"]
    end

    %% === Processus ===
    subgraph PROCESS["⚙️ Processus de Bootstrap"]
        BOOT["bootstrap.sh"]
        
        subgraph FS["📁 Système de Fichiers"]
            direction LR
            MKDIR["Création tests/libs"]
        end

        subgraph GIT["🌐 Récupération Dépendances"]
            direction LR
            BC["Clone bats-core"]
            BS["Clone bats-support"]
            BA["Clone bats-assert"]
            BF["Clone bats-file"]
        end
    end

    %% === Sortie ===
    subgraph OUTPUT["📤 État Final"]
        direction LR
        READY["Environnement de Test Prêt"]
    end

    %% === Flux ===
    START ==> BOOT
    BOOT ==> MKDIR
    MKDIR ==> BC
    BC ==> BS
    BS ==> BA
    BA ==> BF
    BF ==> READY

    %% === Styles ===
    classDef input fill:#1c2b3a,stroke:#58a6ff,color:#ffffff;
    classDef process fill:#1f3027,stroke:#3fb950,color:#ffffff;
    classDef fs fill:#2b2b1f,stroke:#e3b341,color:#ffffff;
    classDef git fill:#1c1c3a,stroke:#8b7bff,color:#ffffff;
    classDef output fill:#1f303a,stroke:#6dd5ff,color:#ffffff;

    class START input
    class BOOT process
    class MKDIR fs
    class BC,BS,BA,BF git
    class READY output

    %% === Liens ===
    linkStyle default stroke:#58a6ff,stroke-width:3px,opacity:0.8;

    direction TB
```

## 📋 Aperçu

- **Rôle** : Gestionnaire de dépendances de test.
- **Usage** : `./tests/bootstrap.sh`

## 🛠️ Actions

1. **Création du répertoire** : Crée `tests/libs` s'il n'existe pas.
2. **Installation des bibliothèques** : Clone les dépôts Git suivants (avec `--depth 1`) :
    - `bats-core` : Le framework de test.
    - `bats-support` : Fonctions de support pour les assertions.
    - `bats-assert` : Bibliothèque d'assertions étendues.
    - `bats-file` : Helpers pour les tests sur le système de fichiers.

## 🔍 Analyse de la Logique (Critères Hexagonaux)

1. **Qui prend des décisions ?**
    - **Logique minimale** : Vérifie simplement si un répertoire existe déjà avant de cloner.
    - **Classification** : Script de setup / Provisioning.

2. **À quel point est-ce interchangeable ?**
    - **Fonction** : Préparation de l'environnement.
    - **Implémentation** : Très spécifique à Bats. Si on changeait de framework de test, ce script serait remplacé.

3. **Comment le tester ?**
    - **Complexité de test** : Très faible. On vérifie que les répertoires sont créés et que les dépôts sont clonés.
