# sysdash — Tableau de bord système Linux

## Présentation
`sysdash` est un tableau de bord interactif écrit en Bash. Il interroge le système Linux réel et propose trois modules : monitoring, analyse de journaux et audit de sécurité.

## Prérequis
- Une distribution Linux (Ubuntu, Debian, Fedora, etc.)
- Bash 4 ou supérieur
- Les outils usuels : `awk`, `grep`, `sed`, `sort`, `head`, `tail`, `ps`, `find`, `stat`
- Le système de fichiers `/proc` monté

## Installation et lancement
Depuis le dossier `code` :

```bash
chmod +x sysdash.sh
./sysdash.sh
```

Certaines informations de journaux ou permissions peuvent nécessiter des privilèges supplémentaires :

```bash
sudo ./sysdash.sh
```

Ne lancez pas un script avec `sudo` si ce n'est pas nécessaire. Le programme ne modifie pas la configuration du système.

## Fonctionnalités
1. **Moniteur système** : estimation de l'utilisation CPU à partir de deux lectures de `/proc/stat`, mémoire et swap depuis `/proc/meminfo`, charge depuis `/proc/loadavg`, processus triés par CPU avec `ps`.
2. **Analyse des logs** : chemin de fichier configurable, top IP depuis un journal d'accès au format courant, nombre de réponses HTTP 404, recherche de messages d'échec d'authentification.
3. **Audit** : lecture de `/etc/passwd`, inspection des permissions de fichiers sensibles, recherche limitée de fichiers SUID/SGID dans les répertoires système usuels, affichage de l'umask.

## Démonstration rapide
- Lancer `./sysdash.sh`.
- Choisir `1`, puis `4` pour afficher les informations système.
- Revenir au menu et choisir `2`, puis fournir un fichier access log si disponible.
- Choisir `3`, puis `4` pour afficher les éléments d'audit.
- Choisir `0` pour quitter.

Pour tester l'analyse des logs sans dépendre de journaux présents, créez un petit fichier d'exemple :

```bash
cat > access-test.log <<'EOF'
192.0.2.10 - - [26/Nov/2026:08:00:00 +0000] "GET / HTTP/1.1" 200 123
192.0.2.11 - - [26/Nov/2026:08:01:00 +0000] "GET /missing HTTP/1.1" 404 20
192.0.2.10 - - [26/Nov/2026:08:02:00 +0000] "GET /login HTTP/1.1" 404 20
EOF
```

Dans le menu Analyse des logs, choisir l'option 2 et saisir `access-test.log`.

## Limites connues
- Le calcul CPU est une estimation sur un intervalle d'une seconde.
- Les champs HTTP supposent un format de journal d'accès de type Combined Log Format, où le code HTTP est le 9e champ.
- Les journaux d'authentification et leurs chemins varient selon la distribution. Certains fichiers nécessitent `sudo`.
- La recherche SUID/SGID est volontairement limitée aux répertoires `/usr/bin`, `/usr/sbin`, `/bin`, `/sbin` et à une profondeur de deux niveaux.
- La liste `/etc/passwd` est limitée aux 30 premières entrées à l'écran.

## Arborescence
```text
sysdash_project/
├── code/
│   └── sysdash.sh
├── README.md
└── report.md
```
