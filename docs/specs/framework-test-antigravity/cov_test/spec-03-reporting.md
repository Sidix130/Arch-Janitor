# Spec 03: Observability & Artifacts

## Objectif

Produire des rapports de couverture actionnables et persistants pour l'audit SRE.

## Formats de Sortie

1. **HTML Interactive** : Pour l'analyse humaine (visualisation ligne par ligne des chemins non parcourus).
2. **JSON Summary** : Pour l'intégration dans des dashboards de santé du projet.
3. **Cobertura XML** : Pour la compatibilité avec les outils de CI (GitLab, Jenkins, SonarQube).

## Artifact Management

- Stockage des rapports dans `docs/reports/coverage/$(date +%Y%m%d_%H%M%S)`.
- Génération d'un badge de couverture (SVG) mis à jour automatiquement dans le `README.md`.
