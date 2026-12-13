# P3 — BGP EVPN et VXLAN

La P3 fait communiquer trois hôtes à travers un même réseau Ethernet virtuel. Comme en P2, **VXLAN transporte les trames**. En P3, **BGP EVPN annonce quel routeur connaît chaque adresse MAC**. Les trois routeurs qui terminent les tunnels s’appellent les **VTEP**, ou **leaves**.

```text
                  router-reflector-vloth-1
                 eth0         eth1        eth2
                   │            │           │
                  eth0         eth0        eth0
             router-vloth-1   router-vloth-2   router-vloth-3
                  eth1         eth1        eth1
                   │            │           │
                  eth0         eth0        eth0
              host-vloth-1    host-vloth-2   host-vloth-3
```

Le projet de travail s’appelle **`p3-vloth`** dans la VM. Il utilise les images `host_vloth:latest` et `router_vloth:latest` de la P1.

## Les adresses utilisées

| Équipement | Adresses entre routeurs | Loopback |
| --- | --- | --- |
| Routeur central | `eth0` → `10.0.1.1/30`, `eth1` → `10.0.2.1/30`, `eth2` → `10.0.3.1/30` | `1.1.1.1/32` |
| `router-vloth-1` | `eth0` → `10.0.1.2/30` | `1.1.1.2/32` |
| `router-vloth-2` | `eth0` → `10.0.2.2/30` | `1.1.1.3/32` |
| `router-vloth-3` | `eth0` → `10.0.3.2/30` | `1.1.1.4/32` |

Un **`/30`** donne deux adresses utilisables sur chaque lien entre routeurs. Une **loopback `/32`** identifie un seul routeur et sert d’adresse stable pour les sessions BGP et les extrémités VXLAN. Les adresses `1.1.1.x` sont utilisées dans le labo isolé.

À la fin de la démo, les hôtes reçoivent **`192.168.10.1/24`**, **`192.168.10.2/24`** et **`192.168.10.3/24`** sur `eth0`. Ils sont dans le même sous-réseau et communiquent directement à travers le VXLAN.

## Ce que fait chaque protocole

| Élément | Rôle dans le projet |
| --- | --- |
| **OSPF** | Échange les routes IP dans l’aire 0 pour que chaque routeur puisse atteindre les loopbacks des autres. Ce réseau de transport est l’**underlay**. |
| **BGP EVPN** | Échange dans l’AS `65000` les informations sur les VTEP et les MAC des hôtes. |
| **Route Reflector (RR)** | Reçoit les annonces EVPN de chaque leaf et les transmet aux deux autres. Il route aussi les paquets IP entre les trois liens de la topologie. Les tunnels se terminent sur les leaves. |
| **Bridge `br0`** | Relie le port vers l’hôte (`eth1`) au tunnel (`vxlan10`) sur chaque leaf. |
| **VXLAN** | Transporte les trames des hôtes dans des paquets UDP sur le port `4789`. Le **VNI 10** identifie le réseau virtuel, ou **overlay**. |

Une **route EVPN de type 3** annonce qu’un VTEP participe au VNI 10. Les leaves peuvent ainsi déterminer où diffuser une trame comme une requête ARP. Une **route de type 2** annonce derrière quel VTEP se trouve une MAC. L’IPv4 de l’hôte est facultative dans cette annonce.

Quand l’hôte 1 pingue l’hôte 3, son leaf peut apprendre via EVPN que la MAC distante est derrière `1.1.1.4`. Il encapsule la trame dans le VXLAN. Le paquet IP traverse le routeur central grâce à OSPF, puis le leaf 3 retire l’encapsulation et envoie la trame à son hôte. **OSPF et BGP EVPN échangent les informations de contrôle. VXLAN transporte le trafic.**

## Les fichiers et les commandes

- [`load-p3.sh`](load-p3.sh) envoie les réglages au bon conteneur. La phase `routers` configure les quatre routeurs. La phase `hosts` attribue les IPv4 aux trois hôtes pour le test final.
- [`network-router.sh`](network-router.sh) donne leurs IP aux liens de transport, active le transfert IPv4 sur le RR et crée `br0` et `vxlan10` sur les leaves.
- [`configs/`](configs/) contient un `frr.conf` par routeur. `update-source lo` fait partir la session BGP de la loopback. `route-reflector-client` indique au RR quels voisins sont ses clients. `advertise-all-vni` permet aux leaves d’annoncer leur VNI.

Le script sélectionne `/sbin/ip`, la version complète de la commande `ip` présente dans les images. Il recrée le tunnel lors d’une nouvelle exécution de la phase `routers`. Après redémarrage des nœuds, rejoue cette phase pour remettre les IP et interfaces Linux, puis applique la phase `hosts` au moment voulu.

## Rendu

`p3-vloth.zip` contient le [projet GNS3 portable](p3-vloth.gns3project), les deux images Docker, les scripts, les configurations et la [capture Wireshark](p3-vloth.pcapng). Suis le [guide de correction](correction.md) pour importer le rendu dans une VM et reproduire les tests.
