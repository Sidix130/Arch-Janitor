# Documentation : run_tests.sh

`run_tests.sh` est l'orchestrateur de tests du projet. Il assure la qualité du code via l'analyse statique, la vérification du formatage et l'exécution des tests unitaires avec mesure de couverture.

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
        USER["Utilisateur / CI"]
    end

    %% === Pipeline ===
    subgraph PIPELINE["🧪 Pipeline de Test"]
        START["run_tests.sh"]
        
        subgraph STATIC["🔍 Analyse Statique"]
            direction LR
            SC["ShellCheck"]
        end

        subgraph STYLE["🎨 Style"]
            direction LR
            SHFMT["shfmt"]
        end

        subgraph EXEC["🧪 Exécution"]
            direction LR
            BOOT["bootstrap.sh<br/>(si libs manquantes)"]
            BATS["Bats-core"]
            KCOV["Kcov<br/>(Couverture)"]
            MILL["BashMill<br/>(Système/LXD)"]
        end
    end

    %% === Sortie ===
    subgraph OUTPUT["📤 Résultats"]
        direction LR
        RES["✅/❌ Statut Final"]
        COV["📊 Rapport de Couverture<br/>(tests/coverage)"]
    end

    %% === Flux ===
    USER ==> START
    START ==> SC
    SC ==> SHFMT
    SHFMT ==> BOOT
    BOOT ==> BATS
    BATS ==> KCOV
    KCOV ==> MILL
    MILL ==> RES
    KCOV ==> COV

    %% === Styles ===
    classDef input fill:#1c2b3a,stroke:#58a6ff,color:#ffffff;
    classDef pipeline fill:#1f3027,stroke:#3fb950,color:#ffffff;
    classDef static fill:#2b2b1f,stroke:#e3b341,color:#ffffff;
    classDef style fill:#1c1c3a,stroke:#8b7bff,color:#ffffff;
    classDef exec fill:#3a1c1c,stroke:#ff7b72,color:#ffffff;
    classDef output fill:#1f303a,stroke:#6dd5ff,color:#ffffff;

    class USER input
    class START pipeline
    class SC static
    class SHFMT style
    class BOOT,BATS,KCOV,MILL exec
    class RES,COV output

    %% === Liens ===
    linkStyle default stroke:#58a6ff,stroke-width:3px,opacity:0.8;

    direction TB
```

## 📋 Aperçu

- **Rôle** : Orchestrateur de tests (CI/CD local).
- **Usage** : `./run_tests.sh`

## 🛠️ Étapes de Test

### 1. Analyse Statique (ShellCheck)

- Recherche récursive de tous les fichiers `.sh`, `.bash` et `.bats` dans `src` et `tests`.
- Utilise `shellcheck` pour détecter les erreurs de syntaxe et les mauvaises pratiques.

### 2. Vérification du Formatage (shfmt)

- Vérifie que le code respecte les standards de formatage définis.
- Scanne les répertoires `src` et `tests`.

### 3. Exécution des Tests (Bats + Kcov)

- Détecte automatiquement les fichiers de test `.bats`.
- Utilise `kcov` pour générer un rapport de couverture de code dans `tests/coverage`.
- Si `kcov` est absent, exécute les tests normalement avec `bats`.
- Lance automatiquement `./tests/bootstrap.sh` si les bibliothèques Bats sont manquantes.

### 4. Tests Système (BashMill)

- Intégration optionnelle de [BashMill](../testing/bashmill.md) pour les tests d'intégration lourds via LXD.
- Permet de valider les scripts d'installation et de réparation dans des environnements isolés.

## 🔍 Analyse de la Logique (Critères Hexagonaux)

1. **Qui prend des décisions ?**
    - **Logique de décision minimale** : Le script vérifie principalement la présence des outils (`shellcheck`, `shfmt`, `kcov`, `bats`) avant de les exécuter.
    - **Classification** : Script utilitaire / Pipeline de test.

2. **À quel point est-ce interchangeable ?**
    - **Fonction** : Fondamentale pour le développement (Assurance Qualité).
    - **Implémentation** : Interchangeable. On pourrait remplacer Bats par un autre framework ou Kcov par un autre outil de couverture sans changer l'objectif global.

3. **Comment le tester ?**
    - **Complexité de test** : Faible. On teste principalement qu'il appelle les bons outils dans le bon ordre et qu'il échoue si une étape échoue.

## ⚠️ Dépendances

- `shellcheck`
- `shfmt` (optionnel)
- `kcov` (optionnel)
- `bats-core` (installé via bootstrap)
