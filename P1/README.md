# P1 — GNS3 et Docker

Le but de la P1 est de créer deux images Docker, de les utiliser dans GNS3 et de vérifier que les deux machines démarrent et qu’on peut ouvrir leur console.

- **`host-vloth-1`** est la machine hôte. Elle utilise Alpine Linux avec BusyBox, qui fournit les commandes de base comme `sh` et `hostname`.
- **`router-vloth-1`** est le routeur. Il utilise aussi Alpine et lance FRRouting. `zebra` gère les routes du système, tandis que `bgpd`, `ospfd` et `isisd` correspondent aux protocoles BGP, OSPF et IS-IS.

Pour la P1, les deux machines restent sans câble et leurs interfaces réseau n’ont pas d’adresse IP configurée par défaut. Le but est de vérifier les conteneurs et leurs services. La configuration des liens et des adresses vient dans les parties suivantes.

### Les fichiers à connaître

- `Dockerfile.host` et `Dockerfile.router` expliquent à Docker comment construire les deux images.
- `daemons.conf` indique quels services de FRRouting démarrer. `start-router.sh` les lance au démarrage du conteneur.
- `frr.conf` contient la configuration de base de BGP et OSPF. `65001` est le numéro d’AS choisi pour BGP. `192.0.2.1` sert d’identifiant pour les deux protocoles et n’est attribuée à aucune interface.

### Vérifier les machines dans GNS3

Démarre les deux nœuds avec le bouton vert **Start**, puis fais un clic droit sur chaque machine → **Console**. Tape ces commandes dans les consoles des machines.

```bash
hostname
command -v busybox
ip -br -4 addr
```

`hostname` affiche le nom du nœud, `command -v busybox` indique où BusyBox est installé et `ip -br -4 addr` liste les adresses IPv4. Dans ce projet, tu dois seulement voir `127.0.0.1` sur `lo`, l’interface de boucle locale.

Dans la console du routeur, lance aussi ces commandes.

```bash
vtysh -c 'show daemons'
vtysh -c 'show running-config'
```

La première affiche les démons actifs. Cherche `zebra`, `bgpd`, `ospfd` et `isisd`. La seconde affiche les réglages chargés, dont les blocs `router bgp` et `router ospf`.

## Préparer le rendu

### 1. Dans la VM — exporter le projet dans GNS3

1. Ouvre le projet `p1` avec `host-vloth-1` et `router-vloth-1`.
2. Dans **File → Export portable project**, clique sur **Browse…** et choisis `/vagrant/P1/p1-vloth.gns3project`.
3. Garde **Zstandard compression**, niveau **3**, et laisse les cases décochées.
4. Clique sur **Next**, puis termine l’assistant.

Le fichier `.gns3project` contient la topologie. GNS3 3.0.6 laisse les images des nœuds Docker de côté, même avec **Include base images**. On les récupère donc avec `docker save`. [Code d’export de GNS3 3.0.6](https://github.com/GNS3/gns3-server/blob/v3.0.6/gns3server/controller/export_project.py#L216-L236)

### 2. Dans la VM — créer le ZIP

Dans le terminal de la VM, exécute les commandes dans l’ordre. Si l’une échoue, corrige l’erreur avant de continuer.

```bash
cd /vagrant/P1
ls -lh p1-vloth.gns3project
docker build -f Dockerfile.host -t host_vloth:latest .
docker build -f Dockerfile.router -t router_vloth:latest .
docker save -o p1-vloth-image.tar host_vloth:latest router_vloth:latest
python3 -m zipfile -c p1-vloth.zip p1-vloth.gns3project p1-vloth-image.tar
python3 -m zipfile -l p1-vloth.zip
```

- `docker build` construit une image. `-f` choisit le Dockerfile, `-t` donne un nom à l’image et `.` indique le dossier courant comme source des fichiers.
- `docker save` enregistre les deux images dans le même fichier `.tar`.
- `zipfile -c` crée le ZIP, puis `zipfile -l` affiche son contenu. Tu dois voir `p1-vloth.gns3project` et `p1-vloth-image.tar`.

### 3. Sur ton PC — retrouver le rendu

`/vagrant` dans la VM correspond à `~/Documents/badass2` sur ton PC. Le fichier à rendre est `P1/p1-vloth.zip`. Depuis le terminal de ton PC, vérifie qu’il est visible dans le dépôt.

```bash
cd ~/Documents/badass2
ls -lh P1/p1-vloth.zip
git status --short
```

Prépare le ZIP et les sources de la P1 pour Git. Les fichiers `.gns3project` et `.tar` générés séparément sont déjà dans le ZIP.

```bash
git add -- P1/p1-vloth.zip P1/README.md P1/Dockerfile.host P1/Dockerfile.router P1/daemons.conf P1/frr.conf P1/start-router.sh
git diff --cached --name-only
```

Si le fichier `debian-13.5-x86_64.virtualbox.box` apparaît dans cette dernière liste, retire-le de l’index avant de faire le commit. Il reste sur ton PC.

```bash
git restore --staged -- debian-13.5-x86_64.virtualbox.box
```

## Réouvrir le rendu

Dans une VM avec Docker et GNS3, place-toi dans le dossier qui contient le ZIP.

```bash
python3 -m zipfile -e p1-vloth.zip p1-vloth
docker load -i p1-vloth/p1-vloth-image.tar
```

`zipfile -e` extrait le contenu du ZIP. `docker load` remet les images dans Docker. Dans GNS3, importe ensuite `p1-vloth/p1-vloth.gns3project` avec **File → Import portable project**, puis démarre les deux nœuds et refais les vérifications dans leurs consoles.
