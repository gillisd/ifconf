module InterfaceFactories
  def build_eth0_flags
    Ifconf::InterfaceFlags.parse(4163, %w[UP BROADCAST RUNNING MULTICAST], 1500)
  end

  def build_eth0_link
    Ifconf::LinkLayer.build("Ethernet", Ifconf::MacAddress.parse("08:00:27:4e:66:a1"), 1000)
  end

  def build_eth0_inet
    Ifconf::Ipv4Config.build(addr: "192.168.1.42", prefix: 24, bcast: "192.168.1.255")
  end

  def build_eth0_inet_addrs
    [
      Ifconf::Ipv6Config.build(addr: "fe80::a00:27ff:fe4e:66a1", prefix: 64, scope: :link),
      Ifconf::Ipv6Config.build(addr: "2001:db8::1", prefix: 64, scope: :global),
    ]
  end

  def build_eth0_stats
    Ifconf::InterfaceStatistics.build(
      rx: { packets: 154_823, bytes: 114_523_789, errors: 3, dropped: 1 },
      tx: { packets: 98_234, bytes: 8_765_432 },
    )
  end

  def build_eth0
    Ifconf::NetworkInterface.build(
      name: "eth0",
      flags: build_eth0_flags,
      link_layer: build_eth0_link,
      ipv4_config: build_eth0_inet,
      ipv6_configs: build_eth0_inet_addrs,
      statistics: build_eth0_stats,
    )
  end

  def build_lo_flags
    Ifconf::InterfaceFlags.parse(73, %w[UP LOOPBACK RUNNING], 65_536)
  end

  def build_lo_link
    Ifconf::LinkLayer.build("Local Loopback", nil, 1000)
  end

  def build_lo_inet
    Ifconf::Ipv4Config.build(addr: "127.0.0.1", prefix: 8)
  end

  def build_lo_inet_addrs
    [Ifconf::Ipv6Config.build(addr: "::1", prefix: 128, scope: :host)]
  end

  def build_lo_stats
    Ifconf::InterfaceStatistics.build(
      rx: { packets: 1024, bytes: 82_432 },
      tx: { packets: 1024, bytes: 82_432 },
    )
  end

  def build_lo
    Ifconf::NetworkInterface.build(
      name: "lo",
      flags: build_lo_flags,
      link_layer: build_lo_link,
      ipv4_config: build_lo_inet,
      ipv6_configs: build_lo_inet_addrs,
      statistics: build_lo_stats,
    )
  end

  def build_down_flags
    Ifconf::InterfaceFlags.parse(4098, %w[BROADCAST MULTICAST], 1500)
  end

  def build_down_link
    Ifconf::LinkLayer.build("Ethernet", Ifconf::MacAddress.parse("08:00:27:aa:bb:cc"), 1000)
  end

  def build_enp0s8
    Ifconf::NetworkInterface.build(
      name: "enp0s8",
      flags: build_down_flags,
      link_layer: build_down_link,
      statistics: Ifconf::InterfaceStatistics.zero,
    )
  end
end
