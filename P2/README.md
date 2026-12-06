# P2 — Découvrir VXLAN

VXLAN permet à deux hôtes de communiquer comme s’ils étaient sur le même réseau local. Les deux routeurs encapsulent leurs trames Ethernet et les transportent à travers le switch.

```text
host-vloth-1 ── router-vloth-1 ── switch ── router-vloth-2 ── host-vloth-2
```

| Équipement | Interface | Adresse et rôle |
| --- | --- | --- |
| `router-vloth-1` | `eth0` | `10.0.0.1/24`, vers le switch |
| `router-vloth-2` | `eth0` | `10.0.0.2/24`, vers le switch |
| Les deux routeurs | `eth1` | Câble vers leur hôte, relié au bridge `br0` |
| `host-vloth-1` | `eth0` | `30.1.1.1/24` |
| `host-vloth-2` | `eth0` | `30.1.1.2/24` |

Le réseau `10.0.0.0/24` transporte le tunnel. Le réseau `30.1.1.0/24` est celui des hôtes, à l’intérieur du tunnel.

## Reprendre le VXLAN statique

Le fichier [`p2-vloth.gns3project`](p2-vloth.gns3project) contient les machines et les câbles. Les quatre scripts de [`static/`](static/) remettent la configuration réseau après le démarrage des nœuds. Pour importer le projet et appliquer les scripts, suis le [guide de correction](correction.md#1-ouvrir-le-projet).

Voici ce que font les commandes des scripts :

- `/sbin/ip addr replace … dev eth0` attribue l’adresse IPv4 à l’interface `eth0`. Le chemin `/sbin/ip` sélectionne la version complète de `ip` dans les images.
- `/sbin/ip link add br0 type bridge` crée un petit switch logiciel sur chaque routeur.
- `/sbin/ip link add vxlan10 type vxlan id 10 … dev eth0 dstport 4789` crée le tunnel avec le **VNI 10** et le **port UDP 4789**. En statique, `local` est l’adresse du routeur et `remote` est celle de l’autre routeur.
- `/sbin/ip link set eth1 master br0` et `/sbin/ip link set vxlan10 master br0` relient l’hôte et le tunnel au même bridge. Les commandes `link set … up` activent les interfaces.

Dans la console de `router-vloth-2`, `ping -c 3 10.0.0.1` vérifie le lien entre les routeurs. Dans la console de `host-vloth-2`, `ping -c 3 30.1.1.1` vérifie le trajet complet à travers le VXLAN. L’option `-c 3` envoie trois paquets.

## Observer les paquets

Dans GNS3, fais clic droit sur le câble entre un routeur et le switch, puis **Start capture**. Relance le ping entre les hôtes et applique le filtre `vxlan && icmp` dans Wireshark. Dans une requête émise par `host-vloth-2`, tu dois voir l’IP externe `10.0.0.2 → 10.0.0.1`, le **VNI 10**, et le ping interne `30.1.1.2 → 30.1.1.1`. Tu peux aussi ouvrir [la capture statique](vxlan-statique.pcapng) directement.

## Passer au multicast

Les scripts de [`multicast/`](multicast/) remplacent les tunnels des deux routeurs après la configuration statique. Ils gardent le bridge `br0`, le VNI 10 et les mêmes IP. Le groupe `239.1.1.1` prend la place de l’adresse `remote`.

Les pings ont été validés dans les deux sens en statique et en multicast. Dans [la capture multicast](vxlan-multicast.pcapng), filtre avec `vxlan && arp && ip.dst == 239.1.1.1` pour voir une requête ARP envoyée au groupe. Une fois les adresses MAC apprises, les pings peuvent être transmis directement entre les routeurs.

## Rendu

Le fichier [`p2-vloth.zip`](p2-vloth.zip) contient le projet GNS3, les deux images Docker, les scripts des deux modes, les captures et le guide de correction.
