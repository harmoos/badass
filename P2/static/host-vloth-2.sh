#!/bin/sh
set -eu

# Adresse de l'hôte 2 dans le réseau transporté par VXLAN.
/sbin/ip link set dev eth0 up
/sbin/ip addr replace 30.1.1.2/24 dev eth0
