#!/bin/sh
set -eu

/sbin/ip link set dev lo up

case "$1" in
    rr)
        # Le RR route les paquets entre les trois réseaux de transport.
        /sbin/ip addr replace 1.1.1.1/32 dev lo
        for number in 1 2 3; do
            interface="eth$((number - 1))"
            /sbin/ip link set dev "$interface" up
            /sbin/ip addr replace "10.0.$number.1/30" dev "$interface"
        done
        /sbin/sysctl -w net.ipv4.ip_forward=1
        ;;
    1|2|3)
        number=$1
        local_ip="1.1.1.$((number + 1))"
        /sbin/ip addr replace "$local_ip/32" dev lo
        /sbin/ip link set dev eth0 up
        /sbin/ip addr replace "10.0.$number.2/30" dev eth0

        # Le bridge relie le port vers l'hôte au VNI 10.
        if ! /sbin/ip link show dev br0 >/dev/null 2>&1; then
            /sbin/ip link add br0 type bridge
        fi
        if /sbin/ip link show dev vxlan10 >/dev/null 2>&1; then
            /sbin/ip link del dev vxlan10
        fi
        # EVPN remplit les entrées MAC distantes. eth1 apprend les MAC locales.
        /sbin/ip link add vxlan10 type vxlan id 10 local "$local_ip" dstport 4789 nolearning
        /sbin/ip link set dev eth1 master br0
        /sbin/ip link set dev vxlan10 master br0
        /sbin/bridge link set dev vxlan10 learning off
        /sbin/ip link set dev eth1 up
        /sbin/ip link set dev vxlan10 up
        /sbin/ip link set dev br0 up
        ;;
    *)
        printf 'Routeur inconnu : %s\n' "$1" >&2
        exit 2
        ;;
esac
