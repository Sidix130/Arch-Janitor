# Master Spec: Paranoid TDD Framework for SRE Rescue

## 1. Vision & Philosophie "Senior Dev"

Ce framework n'est pas une simple suite de tests. C'est un **système de validation de confiance zéro (Zero-Trust Validation System)**. Pour un script SRE qui touche au système (backups, réparations, services), l'erreur n'est pas une option.

### Principes Directeurs (The Paranoid Way)

1. **Isolation Totale** : Aucun test ne doit toucher au système hôte. Utilisation de `unshare` (namespaces) ou containers éphémères.
2. **Mocking Systématique** : Chaque commande externe (`pacman`, `systemctl`, `redis-cli`) doit être interceptée et validée.
3. **Vérification d'Idempotence** : Chaque test de "réparation" est exécuté deux fois. La deuxième exécution ne doit produire AUCUN changement.
4. **Chaos-Ready** : Le framework doit pouvoir injecter des fautes (disque plein, timeout réseau, erreur de permission) au milieu de l'exécution du script.
5. **Observabilité du Test** : Le framework génère ses propres logs de trace pour débugger les tests complexes.

---

## 2. Architecture du Framework (Modularité Hexagonale)

### A. Core Engine (The Runner)

- Basé sur `Bats-core` pour la structure.
- Orchestré par un script `paranoid-test-runner.sh`.
- Intégration `kcov` native pour la couverture de code.

### B. Adapters (The Mocks)

- **System Adapter** : Simule `systemd` et `journald`.
- **Package Adapter** : Simule `pacman` et l'état des paquets.
- **Network Adapter** : Simule `curl`, `nc` et `redis-cli`.
- **Hardware Adapter** : Simule `/proc/loadavg`, `free`, `df`.

### C. Validators (The Assertions)

- `assert_idempotent` : Vérifie que l'état N+1 == état N.
- `assert_backup_valid` : Vérifie l'intégrité des manifestes JSON produits.
- `assert_log_structured` : Vérifie que chaque log produit est un JSON valide.

---

## 3. Roadmap des Sub-Specs

| Spec ID | Titre | Focus |
| :--- | :--- | :--- |
| [spec-01-isolation.md](file:///home/sidix/dev_focus/lib/systeme_gestion/arch-janitor/docs/specs/framework-test-antigravity/spec-01-isolation.md) | **Sandbox & Environment** | Namespaces, Fake Root, Temp FS. |
| [spec-02-mocking.md](file:///home/sidix/dev_focus/lib/systeme_gestion/arch-janitor/docs/specs/framework-test-antigravity/spec-02-mocking.md) | **Advanced Mocking Engine** | Interception dynamique des binaires système. |
| [spec-03-validation.md](file:///home/sidix/dev_focus/lib/systeme_gestion/arch-janitor/docs/specs/framework-test-antigravity/spec-03-validation.md) | **State & Idempotence** | Snapshots de fichiers et validation d'état. |
| [spec-04-chaos.md](file:///home/sidix/dev_focus/lib/systeme_gestion/arch-janitor/docs/specs/framework-test-antigravity/spec-04-chaos.md) | **Failure Injection** | Simulation de pannes critiques. |

---

## 4. Règles de Qualité (The Senior Rules)

- **Zéro Dépendance Globale** : Le framework doit pouvoir s'installer et s'exécuter via un simple script de bootstrap.
- **Performance** : Utilisation de `tmpfs` pour les tests afin de garantir une vitesse maximale.
- **Documentation Auto-générée** : Les tests servent de documentation vivante pour le comportement du script SRE.
