# Projet Docker Swarm — Application distribuée

**Réalisé par :** Ben helal Mahdi 
**Établissement :** SESAME  
**Année universitaire :** 2026–2027

---

## 🎥 Vidéo de démonstration

**Lien de la vidéo :** https://drive.google.com/drive/folders/1z-CJtd0o-VFZYQS3ZNaD4VAVYHwp_htD?usp=sharing

La vidéo présente le déploiement de la stack, le fonctionnement du cluster, les tests de disponibilité, les mises à jour, le rollback et les mécanismes de sécurité.

---

## 1. Présentation du projet

Ce projet consiste à déployer une application web distribuée avec Docker Swarm sur un cluster de trois machines virtuelles Ubuntu.

L'application utilise :
- **Flask (Python)** pour le serveur applicatif.
- **Redis** pour stocker le compteur de visites.
- **Nginx** comme reverse proxy.
- **Docker Swarm** pour l'orchestration et la gestion des conteneurs.
- **Docker Secrets** pour protéger le mot de passe Redis.
- **Overlay Network chiffré** pour sécuriser les communications entre les services.

L'objectif est d'obtenir une application disponible sur le port `8080` des trois nœuds du cluster, avec une architecture distribuée, une gestion des pannes et une persistance des données.

## 2. Architecture du cluster

Le cluster est composé de trois machines virtuelles :

| Machine | Adresse IP | Rôle |
|---|---|---|
| manager1 | 192.168.56.10 | Manager |
| worker1 | 192.168.56.11 | Manager |
| worker2 | 192.168.56.12 | Manager |

Les trois nœuds participent à la gestion du cluster. Le cluster utilise un quorum de deux managers sur trois pour maintenir son plan de contrôle.

### Services déployés

| Service | Réplicas | Fonction |
|---|---:|---|
| app | 3 | Application Flask |
| web | 2 | Reverse proxy Nginx |
| redis | 1 | Stockage du compteur |
| registry | 1 | Registre privé d'images |
| visualizer | 1 | Visualisation du cluster |

### Réseaux

- `frontnet` : communication entre Nginx et l'application.
- `backnet` : communication entre l'application et Redis. Ce réseau Overlay est chiffré.

Redis est placé sur le nœud portant le label `db=true`.

## 3. Structure du dépôt

```text
projet-swarm-nom1-nom2/
├── README.md
├── app/
│   ├── app.py
│   ├── requirements.txt
│   ├── Dockerfile
│   └── .dockerignore
├── nginx/
│   └── nginx.conf
├── docker-stack.yml
├── scripts/
│   ├── install-node.sh
│   ├── init-cluster.sh
│   ├── deploy.sh
│   └── mesure.sh
├── preuves/
│   ├── lot1/
│   ├── lot2/
│   ├── lot3/
│   ├── lot4/
│   ├── lot5/
│   └── lot6/
└── rapport.pdf
```

## 4. Prérequis

Avant de commencer, il faut disposer de :

- Trois machines virtuelles Ubuntu.
- Une connectivité réseau entre les trois machines.
- Des adresses IP fixes et accessibles entre les nœuds.
- Docker Engine installé sur chaque machine.
- Un utilisateur autorisé à exécuter les commandes Docker.
- Un accès SSH ou un accès terminal aux trois machines.

Les ports nécessaires à Docker Swarm doivent être autorisés entre les nœuds, notamment :
- TCP 2377 : gestion du cluster.
- TCP et UDP 7946 : communication entre les nœuds.
- UDP 4789 : trafic Overlay VXLAN.

Les ports de l'application et du registre doivent également être accessibles selon les besoins du déploiement.

## 5. Installation et initialisation

Les commandes suivantes décrivent l'ordre de préparation du cluster.

### 5.1 Installer Docker

Sur chaque machine Ubuntu, exécuter :

```bash
chmod +x scripts/install-node.sh
./scripts/install-node.sh
```

Vérifier l'installation :

```bash
docker --version
docker info
```

### 5.2 Initialiser le cluster

Sur `manager1`, exécuter :

```bash
chmod +x scripts/init-cluster.sh
./scripts/init-cluster.sh
```

Le script initialise le Swarm, configure les nœuds et prépare le registre selon la configuration du projet.

Les autres machines rejoignent le cluster avec les commandes `docker swarm join` fournies par le manager.

Vérifier les nœuds :

```bash
docker node ls
```

Le résultat attendu est un cluster avec trois nœuds en état `Ready`.

### 5.3 Préparer le placement de Redis

Le nœud choisi pour héberger Redis doit porter le label `db=true`.

Exemple :

```bash
docker node update --label-add db=true worker1
```

Vérifier :

```bash
docker node inspect worker1 --pretty
```

## 6. Déploiement de l'application

### 6.1 Créer le secret Redis

Le mot de passe Redis ne doit jamais être écrit en clair dans le dépôt Git.

Si le secret n'existe pas encore, le créer depuis un manager :

```bash
read -s -p "Mot de passe Redis : " REDIS_PASSWORD
echo
printf '%s' "$REDIS_PASSWORD" | docker secret create redis_password -
unset REDIS_PASSWORD
```

Vérifier son existence :

```bash
docker secret ls
```

### 6.2 Construire et publier l'image

Le script de déploiement prépare l'image applicative, la publie sur le registre et déploie la stack.

```bash
chmod +x scripts/deploy.sh
./scripts/deploy.sh
```

### 6.3 Déployer manuellement la stack

La stack peut également être déployée avec une seule commande :

```bash
docker stack deploy -c docker-stack.yml monapp
```

Vérifier les services :

```bash
docker stack services monapp
```

Vérifier les tâches :

```bash
docker stack ps monapp
```

## 7. Vérification de l'application

L'application est publiée sur le port `8080`.

Tester les trois nœuds :

```bash
curl http://192.168.56.10:8080
curl http://192.168.56.11:8080
curl http://192.168.56.12:8080
```

La réponse doit afficher la version de l'application, le nom du conteneur et le compteur de visites.

Le compteur est partagé entre les réplicas grâce à Redis.

## 8. Sécurité

### Docker Secrets

Le mot de passe Redis est stocké dans un secret Docker nommé `redis_password`.

L'application et Redis utilisent ce secret sans placer le mot de passe dans les variables d'environnement en clair.

### Réseau Overlay chiffré

Le réseau `backnet` utilise l'option :

```yaml
driver_opts:
  encrypted: "true"
```

Cette configuration chiffre le trafic Overlay entre les nœuds pour les communications concernées.

### Utilisateur non-root

L'image applicative crée un utilisateur `appuser` et exécute le processus Flask avec cet utilisateur plutôt qu'avec root.

### Contrôle de santé

L'image applicative contient un `HEALTHCHECK` qui vérifie le point de terminaison `/health`.

## 9. Haute disponibilité et gestion des pannes

Le projet utilise plusieurs mécanismes :
- Plusieurs réplicas pour l'application.
- Deux réplicas Nginx avec une contrainte de répartition.
- Une politique de redémarrage en cas d'échec.
- Une politique de mise à jour progressive.
- Un rollback automatique si une mise à jour échoue.
- Trois managers afin de tolérer la panne d'un manager tout en conservant le quorum.

Les tests de disponibilité et de panne sont documentés dans le dossier `preuves/`.

## 10. Mesure de disponibilité

Le script `scripts/mesure.sh` envoie régulièrement des requêtes HTTP à l'application et comptabilise les réponses réussies et les erreurs.

Exécution :

```bash
chmod +x scripts/mesure.sh
./scripts/mesure.sh
```

Le script affiche un bilan comprenant :
- La durée de mesure.
- Le nombre total de requêtes.
- Le nombre de requêtes réussies.
- Le nombre de requêtes en erreur.
- Le taux de disponibilité.

Appuyer sur `CTRL+C` pour terminer la mesure.

## 11. Persistance des données

Redis utilise un volume Docker nommé `compteur-data`, monté dans `/data`.

Le service Redis active la persistance AOF avec `--appendonly yes`.

Le compteur est ainsi conservé dans les données persistantes de Redis. La conservation effective du volume lors de la suppression puis du redéploiement de la stack doit être vérifiée par le test correspondant et documentée dans les preuves.

## 12. Visualisation du cluster

Docker Swarm Visualizer permet d'observer graphiquement les nœuds et la répartition des services.

Adresse :

```text
http://192.168.56.10:8081
```

Ce service est destiné à l'environnement de démonstration et ne doit pas être exposé publiquement sans protection adaptée.

## 13. Nettoyage

Pour supprimer la stack :

```bash
docker stack rm monapp
```

Vérifier sa suppression :

```bash
docker stack ls
docker service ls
```

Attention : la suppression de la stack ne signifie pas que les volumes persistants ou les secrets sont automatiquement supprimés.

Ne pas supprimer le volume `compteur-data` si l'on souhaite conserver le compteur.

Pour retirer le service Visualizer, si nécessaire :

```bash
docker service rm visualizer
```

La suppression du registre doit être réalisée séparément et uniquement si elle est souhaitée.

## 14. Preuves et rapport

Le dossier `preuves/` contient les captures d'écran et les sorties de commandes organisées par lot.

Le rapport PDF présente :
- L'architecture du cluster.
- Les choix techniques et les alternatives.
- Les réponses aux huit questions.
- Les résultats des tests de disponibilité du lot 4.
- Les difficultés rencontrées.
- Les limites de la solution.
- Les améliorations proposées.

## 15. Sécurité du dépôt

Aucun mot de passe, fichier contenant un secret, fichier temporaire ou fichier inutile ne doit être publié.

Les images Docker doivent utiliser des tags de version explicites et non le tag `latest`.

Les dossiers générés tels que `__pycache__/` ne doivent pas être ajoutés au dépôt.

---

**Fin du README — Projet Docker Swarm**
