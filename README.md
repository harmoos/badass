# BADASS

# P1

Le but de la P1 est de créer deux images Docker, de les utiliser dans GNS3 et de vérifier que les deux machines démarrent et qu’on peut ouvrir leur console.

- **`host-vloth-1`** est la machine hôte. Elle utilise Alpine Linux avec BusyBox, qui fournit les commandes de base comme `sh` et `hostname`.
- **`router-vloth-1`** est le routeur. Il utilise aussi Alpine et lance FRRouting. `zebra` gère les routes du système, tandis que `bgpd`, `ospfd` et `isisd` correspondent aux protocoles BGP, OSPF et IS-IS.

Pour la P1, les deux machines restent sans câble et leurs interfaces réseau n’ont pas d’adresse IP configurée par défaut. Le but est de vérifier les conteneurs et leurs services. La configuration des liens et des adresses vient dans les parties suivantes.

### Les fichiers à connaître

- `Dockerfile.host` et `Dockerfile.router` expliquent à Docker comment construire les deux images.
- `daemons.conf` indique quels services de FRRouting démarrer. `start-router.sh` les lance au démarrage du conteneur.
- `frr.conf` contient la configuration de base de BGP et OSPF. `65001` est le numéro d’AS choisi pour BGP. `192.0.2.1` sert d’identifiant pour les deux protocoles et n’est attribuée à aucune interface.

Pour test :

```bash
docker load -i correction-p1/p1-vloth-image.tar
```

Dans la console de **`router-vloth-1`**, lance ces deux commandes.

```bash
vtysh -c 'show daemons'
vtysh -c 'show running-config'
```

# P2 — Tester le VXLAN

Ce guide permet de vérifier le VXLAN statique puis le VXLAN multicast dans une VM Linux avec **Docker, GNS3 et Wireshark**. Les deux modes ont été testés dans la VM avec des pings dans les deux sens.

```bash
docker load -i p2-vloth-images.tar
```

```bash
    docker exec -i "GNS3.$node.$P2_ID" /bin/sh < "static/$node.sh" || break
```

`/sbin/ip link show vxlan10` | `master br0`, `vxlan id 10`, `dstport 4789` et l’IP de l’autre routeur dans `remote`.

```bash
    docker exec -i "GNS3.$node.$P2_ID" /bin/sh < "multicast/$node.sh" || break
```

`/sbin/bridge fdb show dev vxlan10` pour voir les addresses MAC apprises.

# P3 — BGP EVPN et VXLAN

La P3 fait communiquer trois hôtes à travers un même réseau Ethernet virtuel. Comme en P2, **VXLAN transporte les trames**. En P3, **BGP EVPN annonce quel routeur connaît chaque adresse MAC**. Les trois routeurs qui terminent les tunnels s’appellent les **VTEP**, ou **leaves**.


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

```
sh load-p3.sh "$P3_ID" routers
```

## Vérifier OSPF, BGP et les routes de type 3

- Le **RR** doit afficher trois voisins **OSPF** à l’état `Full`.
- Le ping de **R1 vers la loopback de R3** doit répondre. Il valide le réseau de transport.
- Le résumé **BGP EVPN** doit montrer les trois voisins avec un chiffre dans `State/PfxRcd` une fois les sessions établies.
- Dans la table EVPN, retrouve les lignes **`[3]:`** pour `1.1.1.2`, `1.1.1.3` et `1.1.1.4`. Elles annoncent les trois extrémités du tunnel. Les MAC des hôtes seront apprises à l’étape suivante.
- Sur **R3**, l’interface doit afficher **`vxlan id 10`** et **`master br0`**.

## Faire apparaître une route de type 2 sans IPv4

Démarre **`host-vloth-1`** dans GNS3. Dans le terminal de la VM, vérifie que son interface `eth0` n’a pas d’IPv4, puis récupère sa MAC et émets une requête ARP depuis `0.0.0.0`.

```bash
H1="GNS3.host-vloth-1.$P3_ID"
docker exec "$H1" /sbin/ip -br -4 addr show dev eth0
MAC=$(docker exec "$H1" cat /sys/class/net/eth0/address)
docker exec "$H1" /usr/sbin/arping -D -I eth0 -c 1 -w 2 192.168.10.1
for node in "$R1" "$RR" "$R3"; do
    docker exec "$node" vtysh -c 'show bgp l2vpn evpn' | grep -F '[2]:' | grep -Fi "$MAC"
done
```

Le but d’`arping` est d’envoyer une trame qui contient la MAC source. La ligne **`[2]:`** doit apparaître sur R1, sur le RR puis sur R3. Tu peux refaire la même démo avec `host-vloth-3` en utilisant `192.168.10.3` comme adresse testée, puis vérifier sa MAC sur R3, le RR et R1.

## Attribuer les IP et tester les hôtes

Démarre les trois hôtes puis exécute :

```bash
sh load-p3.sh "$P3_ID" hosts
```

