# Correction de la P1 — GNS3 et Docker

Le test part du fichier `P1/p1-vloth.zip` publié sur la branche `nath`. Le but est de vérifier que le rendu permet de démarrer l’hôte et le routeur dans GNS3, puis d’ouvrir leurs consoles.

Utilise une VM Linux avec **Docker, GNS3, Git et Python 3**. Une VM qui n’a jamais chargé les images de la P1 permet de vérifier que le ZIP contient tout le nécessaire pour lancer les deux nœuds. Pour démarrer la VM du dépôt, consulte le [README à la racine](../README.md).

## 1. Récupérer le rendu dans la VM

Dans le **terminal de la VM**, exécute les commandes dans l’ordre.

```bash
git clone --branch nath --single-branch https://github.com/harmoos/badass.git badass-correction
cd badass-correction/P1
python3 -m zipfile -t p1-vloth.zip
python3 -m zipfile -e p1-vloth.zip correction-p1
docker load -i correction-p1/p1-vloth-image.tar
realpath correction-p1/p1-vloth.gns3project
```

- `zipfile -t` vérifie le ZIP. `zipfile -e` en extrait la topologie GNS3 et l’archive des images Docker.
- `docker load` importe `host_vloth:latest` et `router_vloth:latest`. Les deux noms doivent apparaître dans sa sortie.
- `realpath` affiche le chemin complet du fichier à sélectionner dans GNS3.

## 2. Importer le projet dans GNS3

1. Dans GNS3, ouvre **File → Import portable project** et sélectionne le fichier `p1-vloth.gns3project` affiché par `realpath`.
2. Nomme le projet `p1-correction`.
3. Vérifie que le projet contient `host-vloth-1` et `router-vloth-1`. Les deux nœuds sont sans câble, comme dans le schéma de la P1.
4. Clique sur le bouton vert **Start** pour démarrer les deux nœuds.

## 3. Vérifier les deux machines

Fais **clic droit → Console** sur chaque nœud. Dans chacune des deux consoles, lance ces commandes.

```bash
hostname
command -v busybox
ip -br -4 addr
```

| Commande | Résultat attendu |
| --- | --- |
| `hostname` | `host-vloth-1` sur l’hôte et `router-vloth-1` sur le routeur. |
| `command -v busybox` | Le chemin de BusyBox s’affiche sur les deux nœuds, par exemple `/bin/busybox`. |
| `ip -br -4 addr` | Seule la boucle locale `lo` a une IPv4, `127.0.0.1/8`. |

## 4. Vérifier FRRouting sur le routeur

Dans la console de **`router-vloth-1`**, lance ces deux commandes.

```bash
vtysh -c 'show daemons'
vtysh -c 'show running-config'
```

- `show daemons` doit afficher `zebra`, `bgpd`, `ospfd` et `isisd`.
- `show running-config` doit afficher les blocs `router bgp 65001` et `router ospf`. Tous les deux utilisent l’identifiant `192.0.2.1`. Cet identifiant sert aux protocoles de routage et n’assigne aucune adresse à une interface.

Les services et leur configuration doivent être disponibles dès le démarrage du routeur. Le [README de la P1](README.md) explique le rôle des Dockerfiles, de `start-router.sh` et de `frr.conf`.
