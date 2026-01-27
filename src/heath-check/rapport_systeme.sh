#!/usr/bin/env bash
# The Coroner - Outil de diagnostic système pour Arch Linux
# Version: 1.3 (Production Ready)
# Description: Génère un rapport de santé système complet et autonome.

set -euo pipefail

# === CONFIGURATION ===
readonly SCRIPT_VERSION="1.3"
readonly REPORT_PREFIX="rapport_coroner"
readonly TIMESTAMP=$(date +"%Y-%m-%d_%H-%M-%S")
readonly REPORT_FILE="${REPORT_PREFIX}_${TIMESTAMP}.txt"
readonly ORIGINAL_USER="${SUDO_USER:-$(whoami)}"

# Codes de sortie
readonly EXIT_SUCCESS=0
readonly EXIT_MISSING_DEPS=1
readonly EXIT_NO_ROOT=2

# Accumulateurs pour le bilan synthétique
declare -a WARNINGS=()
declare -a FAILURES=()

# === GESTION DES ERREURS & CLEANUP ===
trap cleanup EXIT INT TERM

cleanup() {
    local exit_code=$?
    if [[ $exit_code -ne 0 ]]; then
        echo "Script interrompu (code $exit_code) à la ligne $BASH_LINENO." >&2
    fi
    exit $exit_code
}

error_exit() {
    echo "ERREUR: $1" >&2
    exit "${2:-1}"
}

# === VÉRIFICATION DES DÉPENDANCES ===
check_dependencies() {
    local missing_deps=()
    local required_commands=(
        "bc:bc" "btrfs:btrfs-progs" "lsblk:util-linux" "lscpu:util-linux"
        "lspci:pciutils" "lsusb:usbutils" "pacman:pacman" "systemctl:systemd"
        "journalctl:systemd" "ip:iproute2"
    )
    
    for entry in "${required_commands[@]}"; do
        local cmd="${entry%%:*}"
        local pkg="${entry##*:}"
        if ! command -v "$cmd" &>/dev/null; then
            missing_deps+=("$cmd (paquet: $pkg)")
        fi
    done
    
    if [[ ${#missing_deps[@]} -gt 0 ]]; then
        (
            echo "Dépendances critiques manquantes:"
            printf '  - %s\n' "${missing_deps[@]}"
            echo "Veuillez les installer avant de continuer (ex: sudo pacman -S pciutils)."
        ) >&2
        error_exit "Dépendances manquantes." $EXIT_MISSING_DEPS
    fi
}

# === VÉRIFICATION DES PRIVILÈGES ===
check_privileges() {
    if ! sudo -n true 2>/dev/null; then
        echo "Ce script nécessite les privilèges sudo." >&2
        echo "Vous serez invité à entrer votre mot de passe." >&2
        sudo -v || error_exit "Impossible d'obtenir les privilèges sudo." $EXIT_NO_ROOT
    fi
}

# === WRAPPER INTELLIGENT POUR COMMANDES ===
# Usage: run_cmd "Description" [sudo] "commande..."
run_cmd() {
    local desc="$1"; shift
    local use_sudo=false
    if [[ "$1" == "sudo" ]]; then
        use_sudo=true; shift
    fi
    local cmd_string="$*"
    
    local full_cmd_string="$cmd_string"
    if $use_sudo; then
        full_cmd_string="sudo $cmd_string"
    fi

    local cmd_output
    local exit_code=0
    cmd_output=$(eval "$full_cmd_string" 2>&1) || exit_code=$?
    
    if [[ $exit_code -ne 0 ]]; then
        echo "[$desc] ÉCHEC (code $exit_code): $cmd_output"
    else
        echo "$cmd_output"
    fi
}

# === FONCTIONS D'AUDIT ===

audit_nvidia() {
    echo "  → Audit NVIDIA..." >&2
    if ! lsmod | grep -q "^nvidia "; then return 0; fi
    
    if sudo journalctl -b -p err --no-pager 2>/dev/null | grep -q "NVRM: API mismatch"; then
        FAILURES+=("NVIDIA: API mismatch détecté. Redémarrage requis après mise à jour du driver.")
    fi
    
    if command -v nvidia-smi &>/dev/null && ! sudo nvidia-smi -L &>/dev/null; then
        WARNINGS+=("NVIDIA: nvidia-smi échoue. Le driver pourrait être instable.")
    fi
}

audit_pacman() {
    echo "  → Audit Pacman (intégrité des fichiers)..." >&2
    
    # On crée deux fichiers temporaires pour nos compteurs
    local missing_file
    missing_file=$(mktemp)
    local modified_file
    modified_file=$(mktemp)
    
    echo "0" > "$missing_file"
    echo "0" > "$modified_file"

    # On exécute pacman une seule fois
    pacman -Qkk 2>&1 | while IFS= read -r line; do
        if [[ "$line" == *"Fichier manquant"* ]]; then
            # On incrémente la valeur dans le fichier
            echo "$(( $(cat "$missing_file") + 1 ))" > "$missing_file"
        elif [[ "$line" == *"ne correspondent pas"* ]]; then
            echo "$(( $(cat "$modified_file") + 1 ))" > "$modified_file"
        fi
    done || true # || true pour ignorer le code d'erreur de grep/pacman si le pipe échoue

    local missing_count
    missing_count=$(cat "$missing_file")
    local modified_count
    modified_count=$(cat "$modified_file")

    # On nettoie nos fichiers temporaires
    rm "$missing_file" "$modified_file"

    if (( missing_count > 0 )); then
        FAILURES+=("PACMAN: $missing_count fichier(s) système manquant(s). Action: sudo pacman -Syu")
    fi
    
    if (( modified_count > 0 )); then
        WARNINGS+=("PACMAN: $modified_count fichier(s) modifié(s). Normal pour /etc, à vérifier.")
    fi
}

audit_journal() {
    echo "  → Audit systemd-journal..." >&2
    local verify_output
    verify_output=$(sudo journalctl --verify 2>&1 || true)
    
    if echo "$verify_output" | grep -qi "fail\|corrupt\|error"; then
        FAILURES+=("SYSTEMD-JOURNAL: Corruption détectée. Action: journalctl --vacuum-time=7d")
    fi
}

audit_snapper() {
    echo "  → Audit Snapper (si présent)..." >&2
    if ! command -v snapper &>/dev/null; then return 0; fi
    
    local snapper_logs
    snapper_logs=$(sudo journalctl -u snapper-* --since "24 hours ago" 2>&1 || true)
    
    if echo "$snapper_logs" | grep -qi "parse error\|failed to parse\|syntax error"; then
        WARNINGS+=("SNAPPER: Erreurs de parsing détectées. Vérifiez la configuration.")
    fi
}

# === GÉNÉRATION & AFFICHAGE DU RAPPORT ===

get_health_summary() {
    local summary=""
    if [[ ${#FAILURES[@]} -eq 0 && ${#WARNINGS[@]} -eq 0 ]]; then
        summary+="✓ Aucun problème critique détecté\n"
    else
        if [[ ${#FAILURES[@]} -gt 0 ]]; then
            summary+="✗ ÉCHECS CRITIQUES (${#FAILURES[@]}):\n"
            for item in "${FAILURES[@]}"; do summary+="  - $item\n"; done
        fi
        if [[ ${#WARNINGS[@]} -gt 0 ]]; then
            summary+="\n⚠ AVERTISSEMENTS (${#WARNINGS[@]}):\n"
            for item in "${WARNINGS[@]}"; do summary+="  - $item\n"; done
        fi
    fi
    echo -e "$summary"
}

generate_full_report() {
    echo "  → Génération du rapport complet..." >&2
    
    {
        # --- HEADER ---
        echo "═══════════════════════════════════════════════════════════════"
        echo "║ THE CORONER - RAPPORT DE DIAGNOSTIC SYSTÈME"
        echo "║ Version: $SCRIPT_VERSION"
        echo "║ Date: $(date '+%Y-%m-%d %H:%M:%S')"
        echo "║ Hôte: $(cat /etc/hostname 2>/dev/null || echo "inconnu")"
        echo "║ Utilisateur: $ORIGINAL_USER"
        echo "═══════════════════════════════════════════════════════════════"
        echo
        
        # --- BILAN ---
        echo "╔═══════════════════════════════════════════════════════════════"
        echo "║ BILAN DE SANTÉ SYSTÈME"
        echo "╚═══════════════════════════════════════════════════════════════"
        echo
        get_health_summary
        
        # --- COLLECTE ---
        echo -e "\n\n═══════════════════════════════════════════════════════════════"
        echo "║ DONNÉES BRUTES"
        echo "═══════════════════════════════════════════════════════════════"
        
        echo -e "\n--- MATÉRIEL ---\n"
        echo -e "CPU:\n$(run_cmd "CPU" "lscpu")\n"
        echo -e "Mémoire:\n$(run_cmd "Mémoire" "free -h")\n"
        echo -e "PCI:\n$(run_cmd "PCI" "sudo" "lspci")\n"
        echo -e "USB:\n$(run_cmd "USB" "sudo" "lsusb")\n"
        
        echo -e "\n--- STOCKAGE ---\n"
        echo -e "Structure:\n$(run_cmd "lsblk" "lsblk -f")\n"
        echo -e "Utilisation:\n$(run_cmd "df" "df -hT")\n"
        
        if command -v btrfs &>/dev/null && findmnt -t btrfs / &>/dev/null; then
            echo -e "BTRFS Usage:\n$(run_cmd "BTRFS usage" "sudo" "btrfs filesystem usage /")\n"
            echo -e "BTRFS Subvolumes:\n$(run_cmd "BTRFS subvolumes" "sudo" "btrfs subvolume list /")\n"
        fi

        echo -e "\n--- NOYAU & DÉMARRAGE ---\n"
        echo -e "Version:\n$(run_cmd "uname" "uname -a")\n"
        echo -e "Paramètres:\n$(run_cmd "cmdline" "cat /proc/cmdline")\n"
        echo -e "Modules (50 premiers):\n$(run_cmd "lsmod" "lsmod | head -n 51")\n"

        echo -e "\n--- LOGICIELS & PROCESSUS ---\n"
        echo -e "Paquets explicites:\n$(run_cmd "pacman -Qe count" "echo \"Total: \$(pacman -Qe | wc -l)\"")\n"
        echo -e "$(run_cmd "pacman -Qe" "pacman -Qe | head -n 50")"
        echo -e "... (liste tronquée à 50)\n"
        
        echo -e "Services système en échec:\n$(run_cmd "systemctl system" "systemctl list-units --type=service --state=failed --no-pager")\n"
        
        # Gestion robuste du bus utilisateur
        local user_id=$(id -u "$ORIGINAL_USER" 2>/dev/null || echo "1000")
        local user_bus="unix:path=/run/user/${user_id}/bus"
        echo -e "Services utilisateur en échec:\n$(run_cmd "systemctl user" "sudo -u $ORIGINAL_USER DBUS_SESSION_BUS_ADDRESS=$user_bus systemctl --user list-units --type=service --state=failed --no-pager 2>/dev/null || echo 'Aucun service utilisateur accessible'")\n"
        
        echo -e "Configuration réseau:\n$(run_cmd "ip addr" "ip addr")\n"
        
        echo -e "Variables d'environnement (filtrées):\n$(run_cmd "env" "sudo -u $ORIGINAL_USER env | grep -v -i 'password\|secret\|key\|token\|api' | sort")\n"

        echo -e "\n--- LOGS SYSTÈME ---\n"
        echo -e "Erreurs depuis le boot (priorité 0-3):\n$(run_cmd "journalctl erreurs" "sudo" "journalctl -b -p 0..3 --no-pager | tail -n 200")\n"
        echo -e "Messages noyau récents:\n$(run_cmd "dmesg" "sudo" "dmesg -T | tail -n 100")\n"
        
        echo "═══════════════════════════════════════════════════════════════"
        echo "║ FIN DU RAPPORT"
        echo "═══════════════════════════════════════════════════════════════"
        echo
        echo "Ce rapport peut être partagé avec un technicien pour diagnostic."
        echo "Les informations sensibles ont été filtrées."
        echo
        echo "Généré par The Coroner v${SCRIPT_VERSION}"

    } > "$REPORT_FILE"
}

# === MAIN ===
main() {
    echo "═══════════════════════════════════════════════════════════════" >&2
    echo "║ THE CORONER v${SCRIPT_VERSION}" >&2
    echo "║ Diagnostic Système pour Arch Linux" >&2
    echo "═══════════════════════════════════════════════════════════════" >&2
    echo "" >&2
    
    echo -n "→ Vérification des dépendances..." >&2
    check_dependencies; echo " ✓" >&2
    
    echo -n "→ Vérification des privilèges sudo..." >&2
    check_privileges; echo " ✓" >&2
    
    echo "" >&2
    echo "→ Exécution des audits système :" >&2
    audit_nvidia
    audit_pacman
    audit_journal
    audit_snapper
    echo "" >&2
    echo "✓ Audits terminés" >&2
    
    generate_full_report
    
    echo "✓ Rapport complet généré" >&2
    echo "" >&2
    echo "═══════════════════════════════════════════════════════════════" >&2
    echo "✓ Fichier de rapport:" >&2
    echo "  → $(pwd)/$REPORT_FILE" >&2
    echo "" >&2
    echo "═══════════════════════════════════════════════════════════════" >&2
    echo "║ BILAN DE SANTÉ SYSTÈME" >&2
    echo "═══════════════════════════════════════════════════════════════" >&2
    get_health_summary >&2
    echo "═══════════════════════════════════════════════════════════════" >&2
}

main "$@"
