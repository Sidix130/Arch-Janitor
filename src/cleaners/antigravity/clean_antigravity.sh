#!/bin/bash

# Script de nettoyage sélectif, idempotent et modulaire pour les cache antigravity
# Auteur: Claude Code
# Date: 2026-01-22

set -euo pipefail

# Configuration
DRY_RUN=true
VERBOSE=false
LOG_FILE="/tmp/antigravity_cleanup_$(date +%Y%m%d_%H%M%S).log"

# Couleurs pour l'output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Compteurs
DELETED_COUNT=0
TOTAL_SIZE=0

# Fonction de logging
log() {
    local level=$1
    shift
    local message="$@"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo "[${timestamp}] [${level}] ${message}" >> "$LOG_FILE"

    if [ "$VERBOSE" = true ] || [ "$level" = "INFO" ] || [ "$level" = "ERROR" ]; then
        case $level in
            INFO)  echo -e "${GREEN}[INFO]${NC} ${message}" ;;
            WARN)  echo -e "${YELLOW}[WARN]${NC} ${message}" ;;
            ERROR) echo -e "${RED}[ERROR]${NC} ${message}" ;;
            DEBUG) echo -e "${BLUE}[DEBUG]${NC} ${message}" ;;
        esac
    fi
}

# Fonction pour afficher l'aide
show_help() {
    cat << EOF
Usage: $0 [OPTIONS]

Script de nettoyage sélectif des fichiers cache antigravity

OPTIONS:
    -h, --help              Afficher cette aide
    -n, --dry-run           Mode simulation (défaut)
    -f, --force             Exécuter réellement les suppressions
    -v, --verbose           Mode verbeux
    -a, --all               Tout nettoyer
    --temp                  Nettoyer cache temporaire (/tmp, .cache)
    --containers            Nettoyer overlays conteneurs
    --trash                 Vider corbeille
    --umu                   Nettoyer UMU/SteamRT
    --log FILE              Fichier de log personnalisé

EXEMPLES:
    $0 -n --temp            Simuler nettoyage cache temporaire
    $0 -f --temp --trash    Nettoyer cache temporaire et corbeille
    $0 -f -a                Tout nettoyer (ATTENTION!)

EOF
}

# Fonction pour supprimer un fichier de manière idempotente
safe_delete() {
    local file="$1"

    # Vérifier si le fichier existe (idempotence)
    if [ ! -e "$file" ]; then
        log "DEBUG" "Fichier déjà absent: $file"
        return 0
    fi

    # Calculer la taille
    local size=0
    if [ -f "$file" ]; then
        size=$(stat -c %s "$file" 2>/dev/null || stat -f %z "$file" 2>/dev/null || echo 0)
    fi

    if [ "$DRY_RUN" = true ]; then
        log "INFO" "[DRY-RUN] Supprimerais: $file ($(numfmt --to=iec-i --suffix=B $size 2>/dev/null || echo ${size}B))"
    else
        if rm -rf "$file" 2>/dev/null; then
            log "INFO" "Supprimé: $file ($(numfmt --to=iec-i --suffix=B $size 2>/dev/null || echo ${size}B))"
            DELETED_COUNT=$((DELETED_COUNT + 1))
            TOTAL_SIZE=$((TOTAL_SIZE + size))
        else
            log "ERROR" "Échec suppression: $file"
            return 1
        fi
    fi
    return 0
}

# Module 1: Nettoyage cache temporaire
clean_temp_cache() {
    log "INFO" "=== Nettoyage cache temporaire ==="

    local files=(
        "/tmp/sidix-antigravity-zsh"
        "/home/sidix/.cache/pre-commit/reposj60sm5p/py_env-python3.13/lib/python3.13/site-packages/mypy/typeshed/stdlib/antigravity.pyi"
    )

    for file in "${files[@]}"; do
        safe_delete "$file"
    done

    log "INFO" "Cache temporaire: terminé"
}

# Module 2: Nettoyage overlays conteneurs
clean_containers() {
    log "INFO" "=== Nettoyage overlays conteneurs ==="
    log "WARN" "ATTENTION: Ceci peut affecter des conteneurs actifs!"

    local overlay_base="/home/sidix/.local/share/containers/storage/overlay"
    local overlays=(
        "0daa6e486c49f48b3f2f9789b69d76a8823c311679d554257f455c52ad3324d7"
        "060aa3079a0cf044c12177e5bb02452625efed6eed09a5d200da477a134bb02c"
        "caedce21ec4cceab4cdad7f9f941aa84ad6021356c00e8a3f50c963fbd701319"
        "67b9cc1dfbc2c15e4d491b684a058771806e8416f190786d0e0313516a059be0"
        "5aa21a1b37e4c87e0667df72fa9407f6e02671aa7fb83b8fea47d126bfb31a25"
        "bb084e798cfc7f6a3f836851fcedf877ad447675076663c992b2c4eb5d6ebecf"
        "5941c1328eb0f85a08cec704dc332193f7a9b09e627d331bf5c378d365d9839f"
    )

    for overlay in "${overlays[@]}"; do
        local pycache_dir="${overlay_base}/${overlay}/diff/usr/lib/python3.13/__pycache__"
        if [ -d "$pycache_dir" ]; then
            find "$pycache_dir" -name "*antigravity*.pyc" -type f | while read -r file; do
                safe_delete "$file"
            done
        fi
    done

    log "INFO" "Overlays conteneurs: terminé"
}

# Module 3: Nettoyage corbeille
clean_trash() {
    log "INFO" "=== Nettoyage corbeille ==="

    local trash_files=(
        "/home/sidix/.local/share/Trash/info/post-mortem_antigravity-podman.md.trashinfo"
        "/home/sidix/.local/share/Trash/files/infra_vautour/tests/post-mortem_antigravity-podman.md"
        "/home/sidix/.local/share/Trash/files/infra_vautour/docs/autopsie/antigravity_podman.md"
        "/home/sidix/.local/share/Trash/files/post-mortem_antigravity-podman.md"
    )

    for file in "${trash_files[@]}"; do
        safe_delete "$file"
    done

    # Nettoyer les répertoires vides
    if [ "$DRY_RUN" = false ]; then
        find /home/sidix/.local/share/Trash/files/infra_vautour -type d -empty -delete 2>/dev/null || true
    fi

    log "INFO" "Corbeille: terminé"
}

# Module 4: Nettoyage UMU/SteamRT
clean_umu() {
    log "INFO" "=== Nettoyage UMU/SteamRT ==="
    log "WARN" "Ceci peut affecter les jeux Steam"

    local umu_files=(
        "/home/sidix/.local/share/umu/steamrt3/sniper_platform_3.0.20251216.191774/files/lib/python3.9/antigravity.py"
        "/home/sidix/.local/share/umu/steamrt3/var/tmp-ZH29I3/usr/lib/python3.9/__pycache__/antigravity.cpython-39.pyc"
        "/home/sidix/.local/share/umu/steamrt3/var/tmp-ZH29I3/usr/lib/python3.9/antigravity.py"
    )

    for file in "${umu_files[@]}"; do
        safe_delete "$file"
    done

    log "INFO" "UMU/SteamRT: terminé"
}

# Parse arguments
CLEAN_TEMP=false
CLEAN_CONTAINERS=false
CLEAN_TRASH=false
CLEAN_UMU=false
CLEAN_ALL=false

while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--help)
            show_help
            exit 0
            ;;
        -n|--dry-run)
            DRY_RUN=true
            shift
            ;;
        -f|--force)
            DRY_RUN=false
            shift
            ;;
        -v|--verbose)
            VERBOSE=true
            shift
            ;;
        -a|--all)
            CLEAN_ALL=true
            shift
            ;;
        --temp)
            CLEAN_TEMP=true
            shift
            ;;
        --containers)
            CLEAN_CONTAINERS=true
            shift
            ;;
        --trash)
            CLEAN_TRASH=true
            shift
            ;;
        --umu)
            CLEAN_UMU=true
            shift
            ;;
        --log)
            LOG_FILE="$2"
            shift 2
            ;;
        *)
            echo "Option inconnue: $1"
            show_help
            exit 1
            ;;
    esac
done

# Validation: au moins une option de nettoyage
if [ "$CLEAN_ALL" = false ] && [ "$CLEAN_TEMP" = false ] && [ "$CLEAN_CONTAINERS" = false ] && [ "$CLEAN_TRASH" = false ] && [ "$CLEAN_UMU" = false ]; then
    echo -e "${RED}Erreur:${NC} Aucune cible de nettoyage spécifiée"
    echo "Utilisez --help pour voir les options"
    exit 1
fi

# Si --all est spécifié, activer tous les modules
if [ "$CLEAN_ALL" = true ]; then
    CLEAN_TEMP=true
    CLEAN_CONTAINERS=true
    CLEAN_TRASH=true
    CLEAN_UMU=true
fi

# Bannière
echo "=================================="
echo "  Nettoyage Antigravity Cache"
echo "=================================="
echo ""
log "INFO" "Début du nettoyage (DRY_RUN=$DRY_RUN)"

if [ "$DRY_RUN" = true ]; then
    echo -e "${YELLOW}Mode DRY-RUN activé - Aucune suppression réelle${NC}"
    echo ""
fi

# Exécution des modules sélectionnés
[ "$CLEAN_TEMP" = true ] && clean_temp_cache
[ "$CLEAN_CONTAINERS" = true ] && clean_containers
[ "$CLEAN_TRASH" = true ] && clean_trash
[ "$CLEAN_UMU" = true ] && clean_umu

# Résumé
echo ""
echo "=================================="
echo "  Résumé"
echo "=================================="
if [ "$DRY_RUN" = true ]; then
    echo -e "${YELLOW}Mode simulation${NC} - Aucune suppression effectuée"
    echo "Relancez avec ${GREEN}--force${NC} pour supprimer réellement"
else
    echo -e "Fichiers supprimés: ${GREEN}${DELETED_COUNT}${NC}"
    if [ $TOTAL_SIZE -gt 0 ]; then
        echo -e "Espace libéré: ${GREEN}$(numfmt --to=iec-i --suffix=B $TOTAL_SIZE 2>/dev/null || echo ${TOTAL_SIZE}B)${NC}"
    fi
fi
echo -e "Log complet: ${BLUE}${LOG_FILE}${NC}"
echo ""

log "INFO" "Nettoyage terminé (supprimés: $DELETED_COUNT, taille: $TOTAL_SIZE bytes)"
