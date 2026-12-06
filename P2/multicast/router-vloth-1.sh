#!/bin/sh
set -eu

# La configuration statique a préparé eth0, eth1 et br0.
# Remplace le tunnel point à point par un tunnel vers le groupe multicast.
if /sbin/ip link show dev vxlan10 >/dev/null 2>&1; then
    /sbin/ip link del dev vxlan10
fi
/sbin/ip link add vxlan10 type vxlan id 10 local 10.0.0.1 group 239.1.1.1 dev eth0 dstport 4789
/sbin/ip link set dev vxlan10 master br0
/sbin/ip link set dev vxlan10 up
