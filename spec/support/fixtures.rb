# frozen_string_literal: true

module Fixtures
  ETH0_BLOCK = <<~BLOCK
    eth0: flags=4163<UP,BROADCAST,RUNNING,MULTICAST>  mtu 1500
            inet 192.168.1.42  netmask 255.255.255.0  broadcast 192.168.1.255
            inet6 fe80::a00:27ff:fe4e:66a1  prefixlen 64  scopeid 0x20<link>
            inet6 2001:db8::1  prefixlen 64  scopeid 0x0<global>
            ether 08:00:27:4e:66:a1  txqueuelen 1000  (Ethernet)
            RX packets 154823  bytes 114523789 (109.2 MiB)
            RX errors 3  dropped 1  overruns 0  frame 0
            TX packets 98234  bytes 8765432 (8.3 MiB)
            TX errors 0  dropped 0 overruns 0  carrier 0  collisions 0
  BLOCK

  LO_BLOCK = <<~BLOCK
    lo: flags=73<UP,LOOPBACK,RUNNING>  mtu 65536
            inet 127.0.0.1  netmask 255.0.0.0
            inet6 ::1  prefixlen 128  scopeid 0x10<host>
            loop  txqueuelen 1000  (Local Loopback)
            RX packets 1024  bytes 82432 (80.5 KiB)
            RX errors 0  dropped 0  overruns 0  frame 0
            TX packets 1024  bytes 82432 (80.5 KiB)
            TX errors 0  dropped 0 overruns 0  carrier 0  collisions 0
  BLOCK

  DOWN_BLOCK = <<~BLOCK
    enp0s8: flags=4098<BROADCAST,MULTICAST>  mtu 1500
            ether 08:00:27:aa:bb:cc  txqueuelen 1000  (Ethernet)
            RX packets 0  bytes 0 (0.0 B)
            RX errors 0  dropped 0  overruns 0  frame 0
            TX packets 0  bytes 0 (0.0 B)
            TX errors 0  dropped 0 overruns 0  carrier 0  collisions 0
  BLOCK

  FULL_OUTPUT = "#{ETH0_BLOCK}\n#{LO_BLOCK}\n#{DOWN_BLOCK}"

  MALFORMED_BLOCK = <<~BLOCK
    ???bogus: not_a_real_interface
            this line has no recognizable fields
            neither does this one
  BLOCK

  MALFORMED_THEN_ETH0 = "#{MALFORMED_BLOCK}\n#{ETH0_BLOCK}"

  TWO_MALFORMED_THEN_LO = <<~BLOCK
    ???bogus: not_a_real_interface
            this line has no recognizable fields
            neither does this one

    !!!also_broken: what even is this
            more garbage
            even more garbage

    lo: flags=73<UP,LOOPBACK,RUNNING>  mtu 65536
            inet 127.0.0.1  netmask 255.0.0.0
            inet6 ::1  prefixlen 128  scopeid 0x10<host>
            loop  txqueuelen 1000  (Local Loopback)
            RX packets 1024  bytes 82432 (80.5 KiB)
            RX errors 0  dropped 0  overruns 0  frame 0
            TX packets 1024  bytes 82432 (80.5 KiB)
            TX errors 0  dropped 0 overruns 0  carrier 0  collisions 0
  BLOCK
end
