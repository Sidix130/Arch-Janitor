# Spec 03: State & Idempotence Validation

## Objectif

Vérifier que le script SRE laisse le système dans l'état attendu et qu'il est capable de gérer des exécutions répétées sans dérive.

## Validation d'État

1. **Filesystem Assertions** : Vérifier la création des backups, la structure des logs, et la présence des fichiers de configuration `systemd`.
2. **JSON Schema Validation** : Valider que les logs produits par `Logger()` et les manifestes de backup sont conformes au schéma attendu.
3. **Metric Validation** : Vérifier le contenu du fichier `.prom` pour Prometheus.

## Test d'Idempotence

Pour chaque fonction de "réparation" ou de "prévention" :

1. **Run 1** : Exécuter sur un système "cassé". Vérifier que les réparations sont appliquées.
2. **Snapshot** : Capturer l'état du système (fichiers, mocks).
3. **Run 2** : Ré-exécuter le script.
4. **Compare** : Vérifier que l'état final est strictement identique au snapshot (aucune nouvelle action, aucun nouveau log d'erreur).

## Critères d'Acceptation

- [ ] Le framework détecte si un fichier est modifié inutilement lors de la 2ème exécution.
- [ ] Les manifestes de backup sont validés syntaxiquement.
- [ ] Les permissions des fichiers créés sont vérifiées (ex: 644 pour la config, 600 pour le swap).
