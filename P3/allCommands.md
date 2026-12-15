P3 


Connexion       Interface      Adresse IP

RR              eth0            10.0.1.1/30
RR              eth1            10.0.2.1/30
RR              eth2            10.0.3.1/30
R1              eth0            10.0.1.2/30
R2              eth0            10.0.2.2/30
R3              eth0            10.0.3.2/30


Routeur     Loopback

RR          1.1.1.1/32
R1          1.1.1.2/32
R2          1.1.1.3/32
R3          1.1.1.4/32


-- RR setting IPs:

ip addr add 10.0.1.1/30 dev eth0
ip addr add 10.0.2.1/30 dev eth1
ip addr add 10.0.3.1/30 dev eth2

ip addr add 1.1.1.1/32 dev lo

ip link set eth0 up
ip link set eth2 up
ip link set lo up

-- Then we'll set R1 R2 R3 IPs and interfaces up



-- In RR we'll configure OSPF:

vtysh

configure terminal

router ospf
 ospf router-id 1.1.1.1
 network 10.0.1.0/30 area 0
 network 10.0.2.0/30 area 0
 network 10.0.3.0/30 area 0
 network 1.1.1.1/32 area 0

end
write memory


-- And for each router R1 R2 R3:

vtysh

configure terminal

router ospf
 ospf router-id 1.1.1.2
 network 10.0.1.0/30 area 0
 network 1.1.1.2/32 area 0

end
write memory


-- Verify that all the router can see each others (RR can see all three and each R1 R2 R3 can see RR) with:

show ip ospf neighbor


-- Creating vxlan10 and br0 for all R1 R2 R3:

ip link add br0 type bridge

ip link add vxlan10 type vxlan \
id 10 \
local 1.1.1.2 \
dstport 4789 \
nolearning

ip link set eth1 master br0
ip link set vxlan10 master br0

ip link set br0 up
ip link set eth1 up
ip link set vxlan10 up

-- And "bridge link" for checking if everything is ok

-- BGP EVPN config for RR:

vtysh

configure terminal

router bgp 65001
 bgp router-id 1.1.1.1
 no bgp default ipv4-unicast

 neighbor 1.1.1.2 remote-as 65001
 neighbor 1.1.1.2 update-source lo

 neighbor 1.1.1.3 remote-as 65001
 neighbor 1.1.1.3 update-source lo

 neighbor 1.1.1.4 remote-as 65001
 neighbor 1.1.1.4 update-source lo

 address-family l2vpn evpn
  neighbor 1.1.1.2 activate
  neighbor 1.1.1.2 route-reflector-client

  neighbor 1.1.1.3 activate
  neighbor 1.1.1.3 route-reflector-client

  neighbor 1.1.1.4 activate
  neighbor 1.1.1.4 route-reflector-client
 exit-address-family

end
write memory


-- And all others R1 R2 R3:

vtysh 

configure terminal

router bgp 65001
 bgp router-id 1.1.1.2
 no bgp default ipv4-unicast

 neighbor 1.1.1.1 remote-as 65001
 neighbor 1.1.1.1 update-source lo

 address-family l2vpn evpn
  neighbor 1.1.1.1 activate
  advertise-all-vni
 exit-address-family

end
write memory

-- For checking:

show bgp l2vpn evpn summary
show evpn vni
show bgp l2vpn evpn route

-- After that:

bridge link set dev vxlan10 learning off

-- We can set the hosts:

Connexion       Interface      Adresse IP

H1              eth0            30.1.1.1/24
H2              eth0            30.1.1.2/24
H3              eth0            30.1.1.3/24

-- Ping and for check:

bridge fdb show br br0
vtysh -c "show bgp l2vpn evpn route"
