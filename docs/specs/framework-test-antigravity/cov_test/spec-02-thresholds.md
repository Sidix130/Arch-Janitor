# Spec 02: Quality Gates & Enforcement

## Objectif

Transformer la couverture de code d'une simple métrique en un verrou de sécurité (Safety Lock).

## Seuils de Sécurité (Thresholds)

- **Global Line Coverage** : 95% minimum.
- **Global Branch Coverage** : 90% minimum.
- **Critical Functions** (`PerformRCA`, `IntelligentRepair`) : 100% exigé.

## Enforcer Logic

1. **Non-Regression** : Le script de test doit comparer la couverture actuelle avec la dernière valeur connue. Toute baisse (même de 0.1%) entraîne un échec du test.
2. **Uncovered Code Alert** : Chaque ligne non couverte doit être explicitement justifiée dans le code par un commentaire `# NOCov: [Raison]`. Le framework doit lister ces exceptions.
