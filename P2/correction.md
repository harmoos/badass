# Correction de la P2 — Tester le VXLAN

Ce guide permet de vérifier le VXLAN statique puis le VXLAN multicast dans une VM Linux avec **Docker, GNS3, Python 3 et Wireshark**. Les deux modes ont été testés dans la VM avec des pings dans les deux sens.

## 1. Ouvrir le projet

Dans le **terminal de la VM**, place-toi dans le dossier qui contient `p2-vloth.zip`. Extrais le ZIP et charge les deux images Docker :

```bash
python3 -m zipfile -t p2-vloth.zip
repertoire=$(mktemp -d)
python3 -m zipfile -e p2-vloth.zip "$repertoire"
cd "$repertoire"
docker load -i p2-vloth-images.tar
realpath p2-vloth.gns3project
```

Docker doit afficher `host_vloth:latest` et `router_vloth:latest`. Dans GNS3, utilise **File → Import portable project**, ouvre le fichier indiqué par `realpath` et nomme le projet `p2-correction`. Démarre les deux hôtes et les deux routeurs.

## 2. Appliquer la configuration statique

Dans le **terminal de la VM**, toujours dans le dossier extrait, affiche les conteneurs :

```bash
docker ps --format '{{.Names}}'
```

Repère les quatre noms qui se terminent par le même identifiant de projet, par exemple `GNS3.router-vloth-2.<identifiant>`. Copie la partie après le dernier point dans `P2_ID`, puis applique le script de chaque nœud :

```bash
P2_ID='COLLE_ICI_IDENTIFIANT_DU_PROJET'
for node in router-vloth-1 router-vloth-2 host-vloth-1 host-vloth-2; do
    docker exec -i "GNS3.$node.$P2_ID" /bin/sh < "static/$node.sh" || break
done
```

La boucle envoie à chaque conteneur le script qui porte son nom. Si une commande échoue, corrige l’erreur avant de poursuivre.

## 3. Vérifier le statique

Dans GNS3, ouvre **Console AUX** pour les routeurs et **Console** pour les hôtes.

| Depuis | Commande | Résultat attendu |
| --- | --- | --- |
| `router-vloth-2` | `ping -c 3 10.0.0.1` | 3 réponses. Le réseau entre les routeurs fonctionne. |
| Les deux routeurs | `/sbin/ip -d link show vxlan10` | `master br0`, `vxlan id 10`, `dstport 4789` et l’IP de l’autre routeur dans `remote`. |
| `host-vloth-2` | `ping -c 3 30.1.1.1` | 3 réponses. Le trafic passe dans le tunnel. |
| `host-vloth-1` | `ping -c 3 30.1.1.2` | 3 réponses dans l’autre sens. |

Fais une capture sur un lien **routeur ↔ switch**, ou ouvre `vxlan-statique.pcapng`. Filtre avec `vxlan && icmp`, puis compare l’en-tête externe (`10.0.0.x`) avec le ping interne (`30.1.1.x`).

## 4. Passer au multicast

Après avoir validé le statique, applique les deux scripts multicast depuis le **terminal de la VM**, avec la même valeur de `P2_ID` :

```bash
for node in router-vloth-1 router-vloth-2; do
    docker exec -i "GNS3.$node.$P2_ID" /bin/sh < "multicast/$node.sh" || break
done
```

Les hôtes conservent leurs adresses. Refais les pings dans les deux sens et attends trois réponses par test. Sur chaque routeur, lance `/sbin/ip -d link show vxlan10` pour voir `group 239.1.1.1`, puis `/sbin/bridge fdb show dev vxlan10` pour afficher les adresses MAC apprises.

Dans Wireshark, ouvre `vxlan-multicast.pcapng` et applique le filtre `vxlan && arp && ip.dst == 239.1.1.1` pour voir la requête ARP envoyée au groupe. Pour reproduire cette capture, démarre une capture sur le lien routeur–switch, lance `/sbin/ip neigh flush dev eth0` dans la console de `host-vloth-2`, puis relance son ping.

Pour revenir au statique, rejoue les quatre scripts de l’étape 2.
