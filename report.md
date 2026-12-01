# Rapport de projet — sysdash

## 1. Objectif
L'objectif est de développer un tableau de bord système en Bash, exécuté en boucle, avec plusieurs options qui interrogent le système Linux réel. Le projet met en pratique les commandes Linux, l'organisation des fichiers, les permissions et le traitement de texte.

## 2. Approche et architecture
Le programme est organisé en fonctions afin de séparer les responsabilités :
- `main_menu` gère le menu principal et la navigation.
- `monitor_menu` et ses fonctions associées affichent les informations système.
- `logs_menu` traite les journaux et appelle les fonctions d'analyse.
- `audit_menu` regroupe les vérifications liées aux comptes et aux permissions.
- `pause`, `header` et `on_error` assurent une interface cohérente et une gestion simple des erreurs.

Le menu principal utilise une boucle `while true` et une structure `case` pour interpréter le choix de l'utilisateur.

## 3. Réalisation technique

### 3.1 Monitoring
- `/proc/stat` : deux lectures successives des compteurs CPU permettent de calculer une estimation du pourcentage d'activité.
- `/proc/meminfo` : `awk` calcule la mémoire utilisée à partir de `MemTotal` et `MemAvailable`, et affiche également l'utilisation du swap.
- `/proc/loadavg` : fournit les charges moyennes sur 1, 5 et 15 minutes.
- `ps` : affiche les dix processus les plus consommateurs en CPU.

### 3.2 Analyse des journaux
- `awk` compte les occurrences d'adresses IPv4 dans la première colonne et affiche les dix plus fréquentes.
- `awk` compte les lignes dont le code HTTP (champ 9 dans le format pris en charge) vaut 404.
- `grep -Ei` recherche des expressions courantes signalant un échec d'authentification.
- `tail` limite l'affichage des résultats pour garder une sortie lisible.

### 3.3 Audit
- `awk -F:` lit les champs de `/etc/passwd` : nom, UID, GID, répertoire personnel et shell.
- `stat` affiche les droits numériques et symboliques ainsi que le propriétaire des fichiers sensibles.
- `find` recherche les bits SUID (`-perm -4000`) et SGID (`-perm -2000`) dans des répertoires système courants.
- `umask` affiche le masque de création des fichiers du processus.

## 4. Difficultés et solutions
- **Variété des distributions Linux** : les journaux peuvent se trouver dans `auth.log`, `secure` ou ailleurs. Le programme permet donc de saisir le chemin manuellement.
- **Droits d'accès** : certains journaux et `/etc/shadow` ne sont pas lisibles par un utilisateur ordinaire. Le programme vérifie l'accès avant lecture et indique quand des privilèges sont nécessaires.
- **Différences de format des logs** : l'analyse HTTP suppose le format courant où le code de statut est le neuvième champ. Cette limite est indiquée dans le README.
- **Robustesse** : les entrées utilisateur sont lues avec `read -r`, les chemins sont toujours cités et les fichiers sont vérifiés avant traitement.

## 5. Tests à effectuer
1. Lancer le programme et vérifier que les choix 0, 1, 2 et 3 fonctionnent.
2. Dans le moniteur, afficher CPU, RAM/Swap, charge et processus.
3. Tester l'analyse HTTP avec un fichier access log réel ou le fichier d'exemple du README.
4. Tester l'analyse d'authentification avec un fichier lisible contenant des messages d'échec.
5. Vérifier l'affichage des comptes, permissions, SUID/SGID et umask.
6. Saisir un chemin inexistant et un choix de menu invalide pour vérifier les messages d'erreur.

## 6. Résultats attendus
Le programme fournit une interface en terminal qui rassemble les principales informations demandées. Les résultats dépendent de la machine Linux et des journaux disponibles. L'outil est en lecture seule : il n'altère pas les comptes, les permissions ou les fichiers journaux.

## 7. Conclusion
`sysdash` réunit les notions de Bash, `/proc`, processus, permissions Unix, expressions régulières et outils de traitement de texte. Il constitue une base fonctionnelle pour observer et auditer un système Linux depuis un menu unique.
