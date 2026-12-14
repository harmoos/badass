# Correction de la P1 — GNS3 et Docker

```bash
unzip p1-vloth.zip
docker load -i correction-p1/p1-vloth-image.tar
```

- `docker load` importe `host_vloth:latest` et `router_vloth:latest`. Les deux noms doivent apparaître dans sa sortie.

## 1. Importer le projet dans GNS3

1. Dans GNS3, ouvre **File → Import portable project** et sélectionne le fichier `p1-vloth.gns3project`.
2. Vérifie que le projet contient `host-vloth-1` et `router-vloth-1`. Les deux nœuds sont sans câble, comme dans le schéma de la P1.
3. Clique sur le bouton vert **Start** pour démarrer les deux nœuds.

## 2. Vérifier FRRouting sur le routeur

Dans la console de **`router-vloth-1`**, lance ces deux commandes.

```bash
vtysh -c 'show daemons'
vtysh -c 'show running-config'
```

- `show daemons` doit afficher `zebra`, `bgpd`, `ospfd` et `isisd`.
- `show running-config` doit afficher les blocs `router bgp 65001` et `router ospf`. Tous les deux utilisent l’identifiant `192.0.2.1`. Cet identifiant sert aux protocoles de routage et n’assigne aucune adresse à une interface.

Les services et leur configuration doivent être disponibles dès le démarrage du routeur. Le [README de la P1](README.md) explique le rôle des Dockerfiles, de `start-router.sh` et de `frr.conf`.
