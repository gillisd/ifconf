module Fixtures
  ETH0_BLOCK = <<~BLOCK.freeze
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

  LO_BLOCK = <<~BLOCK.freeze
    lo: flags=73<UP,LOOPBACK,RUNNING>  mtu 65536
            inet 127.0.0.1  netmask 255.0.0.0
            inet6 ::1  prefixlen 128  scopeid 0x10<host>
            loop  txqueuelen 1000  (Local Loopback)
            RX packets 1024  bytes 82432 (80.5 KiB)
            RX errors 0  dropped 0  overruns 0  frame 0
            TX packets 1024  bytes 82432 (80.5 KiB)
            TX errors 0  dropped 0 overruns 0  carrier 0  collisions 0
  BLOCK

  DOWN_BLOCK = <<~BLOCK.freeze
    enp0s8: flags=4098<BROADCAST,MULTICAST>  mtu 1500
            ether 08:00:27:aa:bb:cc  txqueuelen 1000  (Ethernet)
            RX packets 0  bytes 0 (0.0 B)
            RX errors 0  dropped 0  overruns 0  frame 0
            TX packets 0  bytes 0 (0.0 B)
            TX errors 0  dropped 0 overruns 0  carrier 0  collisions 0
  BLOCK

  FULL_OUTPUT = "#{ETH0_BLOCK}\n#{LO_BLOCK}\n#{DOWN_BLOCK}".freeze

  MACOS_EN0_BLOCK = <<~BLOCK.freeze
    en0: flags=8863<UP,BROADCAST,SMART,RUNNING,SIMPLEX,MULTICAST> mtu 1500
    \toptions=400<CHANNEL_IO>
    \tether 88:66:5a:12:34:56
    \tinet6 fe80::1c9a:5bff:fe12:3456%en0 prefixlen 64 secured scopeid 0x6
    \tinet 192.168.1.5 netmask 0xffffff00 broadcast 192.168.1.255
    \tnd6 options=201<PERFORMNUD,DAD>
    \tmedia: autoselect
    \tstatus: active
  BLOCK

  MACOS_LO0_BLOCK = <<~BLOCK.freeze
    lo0: flags=8049<UP,LOOPBACK,RUNNING,MULTICAST> mtu 16384
    \toptions=1203<RXCSUM,TXCSUM,TXSTATUS,SW_TIMESTAMP>
    \tinet 127.0.0.1 netmask 0xff000000
    \tinet6 ::1 prefixlen 128
    \tinet6 fe80::1%lo0 prefixlen 64 scopeid 0x1
    \tnd6 options=201<PERFORMNUD,DAD>
  BLOCK

  MACOS_AP1_BLOCK = <<~BLOCK.freeze
    ap1: flags=8802<BROADCAST,SIMPLEX,MULTICAST> mtu 0
    \tether 88:66:5a:12:34:57
    \tmedia: autoselect
    \tstatus: inactive
  BLOCK

  MACOS_FULL_OUTPUT = "#{MACOS_EN0_BLOCK}\n#{MACOS_LO0_BLOCK}\n#{MACOS_AP1_BLOCK}".freeze

  MALFORMED_BLOCK = <<~BLOCK.freeze
    ???bogus: not_a_real_interface
            this line has no recognizable fields
            neither does this one
  BLOCK

  MALFORMED_THEN_ETH0 = "#{MALFORMED_BLOCK}\n#{ETH0_BLOCK}".freeze

  TWO_MALFORMED_THEN_LO = <<~BLOCK.freeze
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
