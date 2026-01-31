# Documentation : test_helper.bash (Framework de Test)

`test_helper.bash` est le cœur technique du framework de test du projet. Il fournit les outils nécessaires pour isoler les tests (Sandbox) et simuler les interactions système (Mocking).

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
    %% === Composants ===
    subgraph HELPER["🧪 test_helper.bash"]
        
        subgraph SANDBOX["🛡️ Sandbox (Isolation)"]
            direction LR
            SB_INIT["setup_sandbox"]
            ROOT["Fake Root (/tmp)"]
            ENV["Isolation ENV<br/>(HOME, ROOT)"]
            SB_CLEAN["cleanup_sandbox"]
        end

        subgraph MOCKING["🎭 Moteur de Mocking"]
            direction LR
            M_INIT["setup_mocks"]
            M_CMD["mock_command"]
            M_BIN["Mock Bin Dir"]
            M_LOG["Call Log"]
        end

        subgraph ASSERT["✅ Assertions SRE"]
            direction LR
            A_MOCK["assert_mock_called"]
            A_JSON["assert_log_json"]
        end
    end

    %% === Interactions ===
    SB_INIT ==> ROOT
    ROOT ==> ENV
    M_INIT ==> M_BIN
    M_CMD ==> M_BIN
    M_BIN ==> M_LOG
    M_LOG ==> A_MOCK
    ENV ==> M_CMD

    %% === Styles ===
    classDef sandbox fill:#1c2b3a,stroke:#58a6ff,color:#ffffff;
    classDef mocking fill:#1f3027,stroke:#3fb950,color:#ffffff;
    classDef assert fill:#3a1c1c,stroke:#ff7b72,color:#ffffff;

    class SB_INIT,ROOT,ENV,SB_CLEAN sandbox
    class M_INIT,M_CMD,M_BIN,M_LOG mocking
    class A_MOCK,A_JSON assert

    %% === Liens ===
    linkStyle default stroke:#58a6ff,stroke-width:3px,opacity:0.8;

    direction TB
```

## 📋 Aperçu

- **Rôle** : Framework de test / Helper Bats.
- **Usage** : `load "test_helper.bash"` dans un fichier `.bats`.

## 🛠️ Fonctionnalités Clés

### 1. Sandbox (Bac à sable)

- **`setup_sandbox`** : Crée un "Fake Root" dans `/tmp` pour simuler une arborescence système (`/etc`, `/var/log`, etc.).
- **Isolation** : Redéfinit les variables d'environnement comme `HOME` et `ANTIGRAVITY_ROOT` pour pointer vers la sandbox.
- **`cleanup_sandbox`** : Supprime les fichiers temporaires après les tests.

### 2. Moteur de Mocking

- **`setup_mocks`** : Prépare un répertoire de mocks et l'ajoute au `PATH`.
- **`mock_command`** : Permet de remplacer une commande système par un script factice qui enregistre ses appels et retourne une sortie/code de sortie prédéfini.
- **`assert_mock_called`** : Vérifie qu'une commande mockée a bien été appelée.

### 3. Assertions SRE

- **`assert_log_json`** : Valide que chaque ligne d'un fichier de log est au format JSON valide.

## 🔍 Analyse de la Logique (Critères Hexagonaux)

1. **Qui prend des décisions ?**
    - **Logique technique** : Contient la logique de gestion de l'environnement de test et de vérification des mocks.
    - **Classification** : Cœur du framework de test / Infrastructure de test.

2. **À quel point est-ce interchangeable ?**
    - **Fonction** : Isolation et simulation pour les tests.
    - **Implémentation** : Spécifique à l'approche de test paranoïaque du projet. Très lié à Bats.

3. **Comment le tester ?**
    - **Complexité de test** : Auto-référentiel. On teste ce helper via des tests unitaires qui vérifient que le sandbox et les mocks fonctionnent comme prévu.
