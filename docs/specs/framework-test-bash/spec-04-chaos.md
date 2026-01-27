# Spec 04: Failure Injection & Chaos Engineering

## Objectif

S'assurer que le script SRE est réellement "résilient" en simulant des conditions extrêmes et des pannes imprévues.

## Scénarios de Chaos

1. **Disk Full** : Simuler un échec de `rsync` ou de `mkdir` dû à un manque d'espace disque.
2. **Permission Denied** : Simuler des fichiers de configuration protégés ou des répertoires de log non scriptables.
3. **Dependency Failure** : Simuler la disparition soudaine d'un binaire (`jq`) ou d'un service (`redis`).
4. **Signal Interruption** : Envoyer un `SIGINT` ou `SIGTERM` pendant une opération critique (ex: backup) et vérifier le cleanup.
5. **High Load** : Simuler une charge système élevée pour tester le mécanisme d'évitement ("thundering herd").

## Mécanisme d'Injection

- Utiliser des variables d'environnement pour configurer les mocks (ex: `MOCK_PACMAN_FAIL=1`).
- Utiliser des "wrappers" qui ajoutent de la latence ou des erreurs aléatoires.

## Critères d'Acceptation

- [ ] Le script ne crashe jamais de manière "sale" (toujours un message d'erreur clair et un code de sortie non-zéro).
- [ ] Le mécanisme de fallback (récupération minimaliste) est déclenché en cas d'échec de l'orchestrateur.
- [ ] Aucun fichier temporaire n'est laissé en cas d'interruption brutale.
