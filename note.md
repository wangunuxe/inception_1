# NOTE

## SUJET
Inception, c'est un projet où on construit un petit site web avec Docker, mais l'objectif n'est pas vraiment "faire un site web" — c'est apprendre à bien utiliser Docker pour construire une infrastructure propre et sécurisée.

Je construis trois conteneurs Docker à partir de zéro, chacun avec un seul rôle :

- NGINX : le seul point d'entrée, il gère le HTTPS
- WordPress : la logique du site
- MariaDB : la base de données

Ces trois conteneurs communiquent entre eux à travers un réseau Docker dédié, les données sont sauvegardées dans des volumes persistants, et les mots de passe sont gérés avec les secrets Docker plutôt qu'en clair.

## DOCKER
Docker, c'est un outil qui permet de mettre une application dans un "conteneur" — un environnement isolé et léger, qui contient tout ce dont l'application a besoin pour fonctionner (le code, les dépendances, la configuration), indépendamment de la machine sur laquelle on l'exécute.

### Dockerfile

Un fichier texte qui décrit, étape par étape, comment construire un environnement : quelle base utiliser, quels logiciels installer, quels fichiers copier, et quelle commande lancer au démarrage.

### Image

Le résultat construit à partir du Dockerfile — un modèle figé et en lecture seule, qui contient tout ce dont l'application a besoin. Une image ne fait rien toute seule, elle attend d'être utilisée.

### Container (conteneur)

Une instance en cours d'exécution d'une image. C'est l'image qui "prend vie" et qui tourne réellement.

### Docker Compose

Un outil qui permet de démarrer plusieurs conteneurs ensemble, avec leur réseau et leurs volumes déjà configurés, à partir d'un seul fichier (docker-compose.yml).

###  The difference between a Docker image used with docker compose and without docker compose
L'image ne change pas. Compose change juste la façon de démarrer et connecter les conteneurs

Sans Compose, il faut lancer chaque conteneur à la main avec docker run, et configurer le réseau, les volumes, les variables d'environnement soi-même, à chaque fois.

Avec Compose, tout ça (réseau, volumes, dépendances entre services) est écrit une fois dans docker-compose.yml, et une seule commande (docker compose up) fait tout automatiquement.

### The benefit of Docker compared to VMs

Avec une VM, chaque machine virtuelle a besoin de son propre système d'exploitation complet, ce qui consomme beaucoup de RAM, de CPU, et de stockage. Avec Docker, les conteneurs partagent le noyau du système hôte et n'isolent que les processus, le réseau, et le système de fichiers — donc on peut faire tourner plusieurs conteneurs avec très peu de ressources

Dans mon projet, la VM sert de frontière extérieure imposée par le sujet, et Docker sert à isoler chaque service à l'intérieur — les deux niveaux répondent à des besoins différents.
## The pertinence of the directory structure required for this project
Cette structure reflète directement le principe central du projet : chaque service est isolé et indépendant, donc chaque service a son propre dossier avec tout ce dont il a besoin.

- Makefile à la racine : un seul point d'entrée pour tout construire et lancer, avec une seule commande (make).
- secrets/ séparé de srcs/ : les mots de passe ne sont pas mélangés avec le code source — ça permet de les exclure facilement de git (.gitignore), et ça rend clair ce qui est "sensible" et ce qui ne l'est pas.
- srcs/docker-compose.yml + srcs/.env ensemble : Docker Compose charge automatiquement le fichier .env s'il est dans le même dossier que docker-compose.yml — donc les placer côte à côte n'est pas juste esthétique, c'est fonctionnel.
- requirements/<service>/, un dossier par service : exactement le même principe d'isolation qu'on applique aux conteneurs eux-mêmes — un service, un Dockerfile, sa propre configuration.
- Dockerfile / conf/ / tools/ séparés à l'intérieur de chaque service : le Dockerfile reste court et lisible (juste des COPY et des RUN), pendant que la configuration (conf/) et les scripts (tools/) vivent dans des fichiers séparés, plus faciles à modifier et à relire.

## PID 1

Le PID 1, c'est le processus principal du conteneur — celui qui reçoit les signaux d'arrêt. Chez moi, c'est toujours le vrai service (nginx, mariadbd, php-fpm), jamais un shell

## 