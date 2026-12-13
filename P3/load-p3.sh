#!/bin/sh
set -eu

if [ "$#" -ne 2 ]; then
    printf 'Usage : sh %s IDENTIFIANT_GNS3 routers|hosts\n' "$0" >&2
    exit 2
fi

base_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
project_id=$1
phase=$2

case "$phase" in
    routers)
        docker exec -i "GNS3.router-reflector-vloth-1.$project_id" /bin/sh -s rr < "$base_dir/network-router.sh"
        for number in 1 2 3; do
            docker exec -i "GNS3.router-vloth-$number.$project_id" /bin/sh -s "$number" < "$base_dir/network-router.sh"
        done

        # Applique les réglages aux démons actifs et les sauvegarde pour le prochain démarrage.
        for node in router-reflector-vloth-1 router-vloth-1 router-vloth-2 router-vloth-3; do
            printf 'Configuration FRRouting de %s\n' "$node"
            docker exec -i "GNS3.$node.$project_id" /bin/sh -eu -c '
                temporary=$(mktemp /etc/frr/frr.conf.XXXXXX)
                trap '\''rm -f -- "$temporary"'\'' EXIT
                cat > "$temporary"
                chown frr:frr "$temporary"
                chmod 640 "$temporary"
                vtysh -C -f "$temporary"
                current=$(vtysh -c "show running-config")
                asn=$(printf "%s\n" "$current" | sed -n "s/^router bgp \([0-9][0-9]*\)$/\1/p")
                if [ -n "$asn" ]; then
                    vtysh -c "configure terminal" -c "no router bgp $asn"
                fi
                if printf "%s\n" "$current" | grep -qx "router ospf"; then
                    vtysh -c "configure terminal" -c "no router ospf"
                fi
                vtysh -f "$temporary"
                mv -f "$temporary" /etc/frr/frr.conf
            ' < "$base_dir/configs/$node/frr.conf"
        done
        ;;
    hosts)
        # Attribue les IPv4 après la démonstration EVPN des MAC seules.
        for number in 1 2 3; do
            node="GNS3.host-vloth-$number.$project_id"
            docker exec "$node" /sbin/ip link set dev eth0 up
            docker exec "$node" /sbin/ip addr replace "192.168.10.$number/24" dev eth0
        done
        ;;
    *)
        printf 'Phase inconnue : %s. Utilise routers ou hosts.\n' "$phase" >&2
        exit 2
        ;;
esac
