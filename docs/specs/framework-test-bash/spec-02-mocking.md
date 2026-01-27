# Spec 02: Advanced Mocking Engine

## Objectif

Intercepter et simuler le comportement de toutes les dépendances externes du script SRE pour tester tous les chemins de code (succès, erreurs, timeouts).

## Mécanisme de Mocking

1. **Binary Mocks** : Créer des scripts shell portant le même nom que les binaires (`systemctl`, `pacman`, `logger`, `redis-cli`) dans un dossier `tests/mocks/bin`.
2. **Stateful Mocks** : Certains mocks doivent maintenir un état (ex: `systemctl start` doit changer l'état du service simulé).
3. **Call Verification** : Chaque mock doit enregistrer ses appels (arguments, timestamp) dans un fichier `tests/mocks/calls.log` pour validation ultérieure.

## Liste des Mocks Critiques

- **`systemctl`** : Simuler l'état des services, les échecs de démarrage, les rechargements.
- **`pacman`** : Simuler la présence ou l'absence de dépendances (`jq`, `redis`, etc.).
- **`logger`** : Intercepter les messages envoyés au journal système.
- **`redis-cli`** : Simuler une base Redis disponible ou en erreur.
- **`curl` / `nc`** : Simuler les health checks et les serveurs de dashboard.

## Critères d'Acceptation

- [ ] On peut forcer `systemctl` à échouer pour tester le fallback du script.
- [ ] On peut vérifier le nombre exact d'appels à `logger`.
- [ ] Les mocks sont réinitialisés entre chaque test.
