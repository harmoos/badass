# Correction de la P3 — Démo pas à pas

La démo suit quatre étapes. Vérifier le réseau entre les routeurs, voir les routes EVPN de **type 3**, apprendre une MAC **sans IPv4**, puis faire passer un **ping dans le VXLAN 10**.

## Importer le ZIP dans une VM de correction

Dans une VM avec Docker, GNS3 et Python 3, place-toi dans le dossier qui contient `p3-vloth.zip`, puis tape :

```bash
python3 -m zipfile -t p3-vloth.zip
repertoire=$(mktemp -d)
python3 -m zipfile -e p3-vloth.zip "$repertoire"
cd "$repertoire"
docker load -i p3-vloth-images.tar
realpath p3-vloth.gns3project
```

Dans GNS3, utilise **File → Import portable project** et sélectionne le fichier affiché par `realpath`. Garde ce terminal ouvert dans le dossier extrait pour exécuter les scripts.

## 1. Ouvrir le projet et configurer les routeurs

Dans GNS3, ouvre **`p3-vloth`**. Démarre uniquement les quatre routeurs. Si les hôtes tournent déjà, arrête-les pour repartir d’une démo sans trafic d’hôte.

Dans le **terminal de la VM**, utilise le dossier extrait ou `cd /vagrant/P3` pour ton projet de travail. Affiche les noms des conteneurs et repère la partie qui suit le dernier point dans le nom du routeur central. Cet identifiant est partagé par les nœuds du projet. Pour le projet de travail, c’est `5d180a33-fe6f-486d-a045-9f4276d3df40`. Après un nouvel import, utilise celui affiché dans Docker.

```bash
docker ps --format '{{.Names}}'
P3_ID=5d180a33-fe6f-486d-a045-9f4276d3df40
sh load-p3.sh "$P3_ID" routers
```

Les commandes suivantes se tapent dans le même terminal. Laisse OSPF et BGP converger. Dans la VM, cette étape peut prendre environ une minute.

## 2. Vérifier OSPF, BGP et les routes de type 3

```bash
RR="GNS3.router-reflector-vloth-1.$P3_ID"
R1="GNS3.router-vloth-1.$P3_ID"
R3="GNS3.router-vloth-3.$P3_ID"
docker exec "$RR" vtysh -c 'show ip ospf neighbor'
docker exec "$R1" ping -c 3 1.1.1.4
docker exec "$RR" vtysh -c 'show bgp l2vpn evpn summary'
docker exec "$RR" vtysh -c 'show bgp l2vpn evpn'
docker exec "$R3" /sbin/ip -d link show dev vxlan10
```

- Le **RR** doit afficher trois voisins **OSPF** à l’état `Full`.
- Le ping de **R1 vers la loopback de R3** doit répondre. Il valide le réseau de transport.
- Le résumé **BGP EVPN** doit montrer les trois voisins avec un chiffre dans `State/PfxRcd` une fois les sessions établies.
- Dans la table EVPN, retrouve les lignes **`[3]:`** pour `1.1.1.2`, `1.1.1.3` et `1.1.1.4`. Elles annoncent les trois extrémités du tunnel. Les MAC des hôtes seront apprises à l’étape suivante.
- Sur **R3**, l’interface doit afficher **`vxlan id 10`** et **`master br0`**.

## 3. Faire apparaître une route de type 2 sans IPv4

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

## 4. Attribuer les IP et tester les hôtes

Démarre les trois hôtes puis exécute :

```bash
sh load-p3.sh "$P3_ID" hosts
docker exec "$H1" ping -c 3 192.168.10.3
```

Le ping doit donner **3 réponses**. Pour vérifier tous les trajets, lance ce bloc :

```bash
for source in 1 2 3; do
    for destination in 1 2 3; do
        if [ "$source" != "$destination" ]; then
            docker exec "GNS3.host-vloth-$source.$P3_ID" ping -c 3 -W 2 "192.168.10.$destination"
        fi
    done
done
```

## 5. Montrer les paquets dans Wireshark

Ouvre [la capture fournie](p3-vloth.pcapng) dans Wireshark. Pour la reproduire, fais clic droit dans GNS3 sur le lien entre le RR et `router-vloth-1` → **Start capture**, puis relance le ping de l’hôte 1 vers l’hôte 3. Saisis les filtres dans la barre **Apply a display filter**.

| Filtre | Ce qu’on cherche |
| --- | --- |
| `vxlan.vni == 10 && icmp` | Le ping entre les hôtes, encapsulé dans le VNI 10. |
| `ospf` | Les échanges OSPF entre les routeurs. |
| `bgp` | Les échanges entre le leaf et le RR. Pour voir les annonces initiales, commence la capture avant de lancer la phase `routers`. |

Le test dans la VM a confirmé les trois sessions EVPN, les routes de type 3, l’annonce des MAC des hôtes 1 et 3 sans IPv4 et les six trajets de ping entre les hôtes.
