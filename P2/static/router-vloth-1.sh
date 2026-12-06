#!/bin/sh
set -eu

# eth0 transporte le tunnel entre les deux routeurs.
/sbin/ip link set dev eth0 up
/sbin/ip addr replace 10.0.0.1/24 dev eth0

# br0 relie l'hôte local (eth1) au tunnel (vxlan10).
if ! /sbin/ip link show dev br0 >/dev/null 2>&1; then
    /sbin/ip link add br0 type bridge
fi

# Recrée le tunnel pour pouvoir appliquer le mode statique à nouveau.
if /sbin/ip link show dev vxlan10 >/dev/null 2>&1; then
    /sbin/ip link del dev vxlan10
fi
/sbin/ip link add vxlan10 type vxlan id 10 local 10.0.0.1 remote 10.0.0.2 dev eth0 dstport 4789
/sbin/ip link set dev eth1 master br0
/sbin/ip link set dev vxlan10 master br0
/sbin/ip link set dev eth1 up
/sbin/ip link set dev vxlan10 up
/sbin/ip link set dev br0 up
