#!/usr/bin/env bash
# ============================================================================
# FICHIER: src/config/security_policies.sh
# RESPONSABILITÉ: Définition des règles de sécurité
# ============================================================================

# Liste des commandes autorisées
export ALLOWED_COMMANDS=("jq" "curl" "redis-cli" "pgrep" "pkill" "kill" "rsync" "systemctl" "journalctl" "free" "df" "lsof" "ls" "tar" "sha256sum" "uuidgen" "hostname" "whoami" "date" "mkdir" "rm" "chmod" "find" "btrfs" "findmnt" "ps" "awk" "tr" "sed" "cut" "tail" "head" "grep" "cat" "echo" "sleep")

# Permissions par défaut
export DEFAULT_FILE_PERM=644
export DEFAULT_DIR_PERM=755
export SENSITIVE_FILE_PERM=600

# Politique d'exécution root
# true = Autorisé, false = Interdit (sauf setup)
export ALLOW_ROOT_EXECUTION=false
