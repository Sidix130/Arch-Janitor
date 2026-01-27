# Master Spec: Paranoid Coverage Framework (cov_test)

## 1. Vision "Senior SRE"

La couverture de code pour un script de secours (Rescue) n'est pas une statistique de vanité. C'est une **garantie de survie**. Si une ligne de code n'est pas testée, elle échouera en production au pire moment possible.

### Principes de Couverture Paranoïaque

1. **Objectif 100% (Realist-Paranoid)** : Chaque branche, chaque condition `if`, chaque `trap` d'erreur doit être traversé par au moins un test.
2. **Couverture de Branche (Branch Coverage)** : Le simple "line coverage" est insuffisant pour le Bash. Nous exigeons la validation de tous les chemins logiques.
3. **Isolation du Profilage** : Le moteur de couverture ne doit pas ralentir ou modifier le comportement temporel (race conditions) du script original.
4. **Audit de Couverture** : Chaque rapport de couverture doit être auditable et stocké comme preuve de fiabilité (Evidence of Reliability).

---

## 2. Architecture du Module `cov_test`

### A. L'Engin (The Profiler)

- Utilisation de `kcov` pour son support natif du Bash et sa capacité à fusionner les rapports de processus enfants (subshells).
- Wrapper `paranoid-cov-runner.sh` pour gérer les namespaces.

### B. Les Quality Gates (The Enforcer)

- Script de validation automatique qui fait échouer le build si la couverture descend en dessous d'un seuil défini.
- Détection de "Dead Code" (fonctions définies mais jamais appelées).

---

## 3. Roadmap des Sub-Specs

| Spec ID | Titre | Focus |
| :--- | :--- | :--- |
| [spec-01-engine.md](file:///home/sidix/dev_focus/lib/systeme_gestion/arch-janitor/docs/specs/framework-test-antigravity/cov_test/spec-01-engine.md) | **Kcov & Sandbox** | Intégration technique et isolation du profilage. |
| [spec-02-thresholds.md](file:///home/sidix/dev_focus/lib/systeme_gestion/arch-janitor/docs/specs/framework-test-antigravity/cov_test/spec-02-thresholds.md) | **Quality Gates** | Seuils stricts et politique de non-régression. |
| [spec-03-reporting.md](file:///home/sidix/dev_focus/lib/systeme_gestion/arch-janitor/docs/specs/framework-test-antigravity/cov_test/spec-03-reporting.md) | **Observability** | Formats de sortie (HTML, Cobertura, JSON). |
| [spec-04-branch-logic.md](file:///home/sidix/dev_focus/lib/systeme_gestion/arch-janitor/docs/specs/framework-test-antigravity/cov_test/spec-04-branch-logic.md) | **Shell Branch Analysis** | Gestion des `|| true`,`&&` et `trap`. |
