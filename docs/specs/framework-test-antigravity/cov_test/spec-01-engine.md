# Spec 01: Kcov Integration & Sandbox

## Objectif

Mettre en place `kcov` de manière à ce qu'il capture l'intégralité de l'exécution du script SRE, y compris les appels complexes et les sous-processus, sans interférer avec les mocks.

## Configuration Technique

1. **Entry Point Wrapping** : Le runner doit lancer `kcov --include-path=./src/repair tests/run_all.bats`.
2. **Subshell Tracking** : Activer le tracking des processus enfants pour ne pas perdre la couverture dans les pipes `|` ou les blocs `( )`.
3. **Exclusions Sélectives** : Exclure les fichiers de test eux-mêmes et les mocks de la mesure de couverture pour ne pas fausser les résultats.

## Sandbox de Profilage

- Les données brutes de `kcov` doivent être écrites dans un `tmpfs` pour éviter les latences d'écriture disque qui pourraient masquer des bugs de timing.
- Nettoyage automatique des fichiers temporaires de `kcov` après la fusion des rapports.
