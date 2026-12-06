P2

Static mode

-- delete old config:

ip link del vxlan10 2>/dev/null
ip link del br0 2>/dev/null
ip addr flush dev eth0
ip addr flush dev eth1


host-1:

ip link set eth1 up
ip addr add 30.1.1.1/24 dev eth1

host-2:

ip link set eth1 up
ip addr add 30.1.1.2/24 dev eth1

router-1:

ip link set eth0 up
ip addr add 10.0.0.1/24 dev eth0

ip link set eth1 up

ip link add name br0 type bridge
ip link set br0 up

ip link add vxlan10 type vxlan id 10 local 10.0.0.1 remote 10.0.0.2 dev eth0 dstport 4789
ip link set vxlan10 up

ip link set eth1 master br0
ip link set vxlan10 master br0

bridge fdb append 00:00:00:00:00:00 dev vxlan10 dst 10.0.0.2 vni 10 self permanent


router-2:

ip link set eth0 up
ip addr add 10.0.0.2/24 dev eth0

ip link set eth1 up

ip link add name br0 type bridge
ip link set br0 up

ip link add vxlan10 type vxlan id 10 local 10.0.0.2 remote 10.0.0.1 dev eth0 dstport 4789
ip link set vxlan10 up

ip link set eth1 master br0
ip link set vxlan10 master br0

bridge fdb append 00:00:00:00:00:00 dev vxlan10 dst 10.0.0.1 vni 10 self permanent
