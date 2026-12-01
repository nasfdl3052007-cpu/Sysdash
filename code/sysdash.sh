#!/usr/bin/env bash
# sysdash.sh - Tableau de bord système Linux
# Projet semestriel - Systèmes d'Exploitation

set -o nounset
IFS=$'\n\t'

APP_NAME="sysdash"
VERSION="1.0"
LOG_DIR="/var/log"
PASSWD_FILE="/etc/passwd"

# Affichage des erreurs inattendues sans interrompre brutalement le menu.
on_error() {
    local code=$?
    printf '\n[ERREUR] Une commande a échoué (code %s, ligne %s).\n' "$code" "${BASH_LINENO[0]:-?}" >&2
    return 0
}
trap on_error ERR

pause() {
    printf '\nAppuyez sur Entrée pour continuer...'
    read -r _
}

header() {
    clear 2>/dev/null || true
    printf '%s\n' "========================================"
    printf '       %s - Tableau de bord v%s\n' "$APP_NAME" "$VERSION"
    printf '%s\n' "========================================"
}

need_linux() {
    if [[ ! -r /proc/meminfo || ! -r /proc/loadavg ]]; then
        printf '[ERREUR] Ce programme nécessite Linux et le système de fichiers /proc.\n' >&2
        return 1
    fi
}

show_cpu() {
    # Deux lectures de /proc/stat permettent d'estimer l'utilisation CPU.
    local -a first second
    local idle1 total1 idle2 total2 diff_total diff_idle usage
    read -r -a first < <(grep '^cpu ' /proc/stat)
    sleep 1
    read -r -a second < <(grep '^cpu ' /proc/stat)

    idle1=$(( first[4] + first[5] ))
    idle2=$(( second[4] + second[5] ))
    total1=0; total2=0
    local value
    for value in "${first[@]:1}"; do total1=$((total1 + value)); done
    for value in "${second[@]:1}"; do total2=$((total2 + value)); done
    diff_total=$((total2 - total1))
    diff_idle=$((idle2 - idle1))
    if (( diff_total > 0 )); then
        usage=$(( (100 * (diff_total - diff_idle)) / diff_total ))
    else
        usage=0
    fi
    printf 'Utilisation CPU (approx.) : %s%%\n' "$usage"
}

show_memory() {
    awk '
        /^MemTotal:/     { total=$2 }
        /^MemAvailable:/ { available=$2 }
        /^SwapTotal:/    { swap_total=$2 }
        /^SwapFree:/     { swap_free=$2 }
        END {
            used=total-available
            if (total>0) printf "RAM : %.2f GiB utilisées / %.2f GiB (%.1f%%)\n", used/1048576, total/1048576, used*100/total
            if (swap_total>0) printf "Swap : %.2f GiB utilisées / %.2f GiB\n", (swap_total-swap_free)/1048576, swap_total/1048576
            else print "Swap : non configurée"
        }' /proc/meminfo
}

show_processes() {
    printf '\nCharge système (1, 5, 15 minutes) : '
    awk '{print $1 ", " $2 ", " $3}' /proc/loadavg
    printf '\nProcessus :\n'
    ps -eo pid,comm,%cpu,%mem --sort=-%cpu 2>/dev/null | head -n 11 || {
        printf '[INFO] La commande ps est indisponible.\n'
        return 1
    }
}

monitor_menu() {
    while true; do
        header
        printf '%s\n' "MONITEUR SYSTÈME"
        printf '1) CPU\n2) Mémoire RAM / Swap\n3) Charge et processus\n4) Tout afficher\n0) Retour\n'
        read -r -p "Votre choix : " choice
        case "$choice" in
            1) show_cpu ;;
            2) show_memory ;;
            3) show_processes ;;
            4) show_cpu; show_memory; show_processes ;;
            0) return ;;
            *) printf '[INFO] Choix invalide.\n' ;;
        esac
        pause
    done
}

choose_log_file() {
    local candidate
    for candidate in "$LOG_DIR/auth.log" "$LOG_DIR/secure" "$LOG_DIR/syslog" "$LOG_DIR/nginx/access.log" "$LOG_DIR/apache2/access.log"; do
        if [[ -r "$candidate" ]]; then
            printf '%s\n' "$candidate"
            return 0
        fi
    done
    return 1
}

analyze_access_log() {
    local file="$1"
    printf '\nTop 10 des adresses IP :\n'
    awk '
        {
            ip=$1
            if (ip ~ /^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$/) count[ip]++
        }
        END {
            for (ip in count) print count[ip], ip
        }' "$file" | sort -nr | head -n 10

    printf '\nNombre de réponses HTTP 404 : '
    awk '$9 == 404 {n++} END {print n+0}' "$file"
}

analyze_auth_log() {
    local file="$1"
    printf '\nÉchecs d’authentification détectés :\n'
    grep -Ei 'failed password|authentication failure|invalid user|failed login' "$file" | tail -n 20 || true
    printf '\nTotal (lignes correspondantes) : '
    grep -Eic 'failed password|authentication failure|invalid user|failed login' "$file" || true
}

logs_menu() {
    local file
    while true; do
        header
        printf '%s\n' "ANALYSE DES LOGS"
        printf '1) Choisir un fichier de logs\n2) Top IP et erreurs 404 (access log)\n3) Échecs d’authentification\n0) Retour\n'
        read -r -p "Votre choix : " choice
        case "$choice" in
            1)
                read -r -p "Chemin du fichier : " file
                if [[ -r "$file" && -f "$file" ]]; then
                    printf '[OK] Fichier accessible : %s\n' "$file"
                    printf 'Aperçu (5 dernières lignes) :\n'
                    tail -n 5 "$file"
                else
                    printf '[ERREUR] Fichier inexistant ou non lisible.\n'
                fi
                ;;
            2)
                read -r -p "Chemin du fichier access.log : " file
                if [[ -r "$file" && -f "$file" ]]; then analyze_access_log "$file"
                else printf '[ERREUR] Fichier inexistant ou non lisible.\n'; fi
                ;;
            3)
                read -r -p "Chemin du fichier auth.log / secure : " file
                if [[ -r "$file" && -f "$file" ]]; then analyze_auth_log "$file"
                else
                    printf '[INFO] Aucun fichier indiqué. Recherche d’un journal standard...\n'
                    file="$(choose_log_file || true)"
                    if [[ -n "$file" ]]; then analyze_auth_log "$file"
                    else printf '[ERREUR] Aucun journal standard lisible. Essayez avec sudo ou indiquez un fichier.\n'; fi
                fi
                ;;
            0) return ;;
            *) printf '[INFO] Choix invalide.\n' ;;
        esac
        pause
    done
}

audit_passwd() {
    printf '\nComptes locaux (nom : UID : GID : répertoire : shell) :\n'
    if [[ -r "$PASSWD_FILE" ]]; then
        awk -F: '{printf "%-20s UID=%-6s GID=%-6s HOME=%-25s SHELL=%s\n",$1,$3,$4,$6,$7}' "$PASSWD_FILE" | head -n 30
    else
        printf '[ERREUR] Impossible de lire %s\n' "$PASSWD_FILE"
    fi
}

audit_permissions() {
    printf '\nPermissions de fichiers sensibles :\n'
    for file in /etc/passwd /etc/shadow /etc/group /etc/sudoers; do
        if [[ -e "$file" ]]; then
            stat -c '%A (%a) %U:%G %n' "$file" 2>/dev/null || ls -l "$file"
        fi
    done
    printf '\nFichiers SUID/SGID dans les emplacements courants (recherche limitée) :\n'
    for dir in /usr/bin /usr/sbin /bin /sbin; do
        if [[ -d "$dir" && -r "$dir" ]]; then
            find "$dir" -xdev -maxdepth 2 -type f \( -perm -4000 -o -perm -2000 \) -printf '%M %u:%g %p\n' 2>/dev/null
        fi
    done | head -n 50
    printf '[INFO] Résultat limité aux 50 premières entrées.\n'
}

audit_umask() {
    printf '\nUmask du processus sysdash : '
    umask
    printf 'Exemple : avec umask 0022, un fichier créé avec 666 devient généralement 644.\n'
}

audit_menu() {
    while true; do
        header
        printf '%s\n' "AUDIT DE SÉCURITÉ"
        printf '1) Comptes /etc/passwd\n2) Permissions des fichiers sensibles et SUID/SGID\n3) Umask\n4) Audit complet\n0) Retour\n'
        read -r -p "Votre choix : " choice
        case "$choice" in
            1) audit_passwd ;;
            2) audit_permissions ;;
            3) audit_umask ;;
            4) audit_passwd; audit_permissions; audit_umask ;;
            0) return ;;
            *) printf '[INFO] Choix invalide.\n' ;;
        esac
        pause
    done
}

main_menu() {
    need_linux || exit 1
    while true; do
        header
        printf '1) Moniteur système\n'
        printf '2) Analyse des logs\n'
        printf '3) Audit de sécurité\n'
        printf '0) Quitter\n'
        read -r -p "Votre choix : " choice
        case "$choice" in
            1) monitor_menu ;;
            2) logs_menu ;;
            3) audit_menu ;;
            0) printf 'Merci d’avoir utilisé %s. Au revoir !\n' "$APP_NAME"; exit 0 ;;
            *) printf '[INFO] Choix invalide. Veuillez choisir 0, 1, 2 ou 3.\n'; pause ;;
        esac
    done
}

main_menu
