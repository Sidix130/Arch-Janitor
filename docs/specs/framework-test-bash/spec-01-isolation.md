# Spec 01: Sandbox & Environment Isolation

## Objectif

Garantir que l'exécution des tests ne pollue jamais le système de l'utilisateur et que chaque test démarre dans un état "vierge" et contrôlé.

## Stratégie d'Isolation

1. **User Namespaces (`unshare`)** : Utiliser les namespaces Linux pour simuler un environnement root sans privilèges réels.
2. **Fake Root Directory** : Créer une arborescence `/tmp/antigravity-test-XXXX/root` qui servira de base pour tous les chemins (`/etc`, `/var`, `/home`).
3. **Path Overriding** : Modifier le `PATH` au début de chaque test pour pointer vers nos mocks avant les binaires système.

## Composants à Isoler

- **Filesystem** : `/etc/systemd/system`, `/var/log/antigravity`, `/var/backups`, `~/.config/Antigravity`.
- **Processus** : `pgrep` et `kill` doivent être mockés pour ne pas affecter les vrais processus.
- **Réseau** : `curl` et `nc` doivent pointer vers des serveurs de mock locaux ou retourner des réponses pré-enregistrées.

## Critères d'Acceptation

- [ ] Un test peut supprimer `/etc/shadow` (dans la sandbox) sans affecter le vrai fichier.
- [ ] Chaque test nettoie intégralement son répertoire temporaire après exécution.
- [ ] Le script `sre-rescue.sh` croit s'exécuter sur un système Arch Linux complet.
