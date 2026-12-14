P2

Static mode

-- delete old config:

ip link del vxlan10 2>/dev/null
ip link del br0 2>/dev/null
ip addr flush dev eth0
ip addr flush dev eth1


host-1:

/sbin/ip addr replace 30.1.1.1/24 dev eth0
/sbin/ip link set eth0 up

host-2:

/sbin/ip addr replace 30.1.1.2/24 dev eth0
/sbin/ip link set eth0 up

router-1:

/sbin/ip addr replace 10.0.0.1/24 dev eth0
/sbin/ip link set eth0 up

/sbin/ip link add br0 type bridge
/sbin/ip link set br0 up

/sbin/ip link set eth1 up
/sbin/ip link set eth1 master br0

/sbin/ip link add vxlan10 type vxlan id 10 local 10.0.0.1 remote 10.0.0.2 dev eth0 dstport 4789
/sbin/ip link set vxlan10 up

/sbin/ip link set vxlan10 master br0


router-2:

/sbin/ip addr replace 10.0.0.2/24 dev eth0
/sbin/ip link set eth0 up

/sbin/ip link add br0 type bridge
/sbin/ip link set br0 up

/sbin/ip link set eth1 up
/sbin/ip link set eth1 master br0

/sbin/ip link add vxlan10 type vxlan id 10 local 10.0.0.2 remote 10.0.0.1 dev eth0 dstport 4789
/sbin/ip link set vxlan10 up

/sbin/ip link set vxlan10 master br0