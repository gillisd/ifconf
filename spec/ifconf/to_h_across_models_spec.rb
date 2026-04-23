RSpec.describe "F9C301BE: #to_h on every model" do
  describe Ifconf::InterfaceFlags do
    it "exposes mtu and common flag predicates via to_h" do
      flags = described_class.parse(4163, %w[UP BROADCAST RUNNING MULTICAST], 1500)
      expect(flags.to_h).to include(mtu: 1500, up: true, running: true, loopback: false)
    end
  end

  describe Ifconf::Ipv4Config do
    it "exposes address, prefix_length, and present via to_h" do
      config = described_class.build(addr: "192.168.1.1", prefix: 24)
      expect(config.to_h).to include(prefix_length: 24, present: true)
    end
  end

  describe Ifconf::NullIpv4Config do
    it "reports present: false via to_h" do
      expect(described_class.new.to_h).to include(present: false, address: nil)
    end
  end

  describe Ifconf::Ipv6Config do
    it "exposes scope and link_local via to_h" do
      config = described_class.build(addr: "fe80::1", prefix: 64, scope: :link)
      expect(config.to_h).to include(scope: :link, link_local: true)
    end
  end

  describe Ifconf::MacAddress do
    it "exposes octets and vendor_prefix via to_h" do
      mac = described_class.parse("08:00:27:aa:bb:cc")
      expect(mac.to_h).to include(octets: "08:00:27:aa:bb:cc", vendor_prefix: "08:00:27")
    end
  end

  describe Ifconf::LinkLayer do
    it "exposes encapsulation via to_h" do
      link = described_class.build("Ethernet", Ifconf::MacAddress.parse("aa:bb:cc:dd:ee:ff"), nil)
      expect(link.to_h).to include(encapsulation: :ethernet)
    end
  end

  describe Ifconf::NetworkInterface do
    it "exposes the six core attributes via to_h" do
      expect(build_eth0.to_h.keys)
        .to contain_exactly(:name, :flags, :link_layer, :ipv4_config, :ipv6_configs, :statistics)
    end
  end

  describe Ifconf::Snapshot do
    it "returns interfaces as a symbol-keyed hash via to_h" do
      snap = described_class.build(interfaces: [build_eth0], errors: [])
      expect(snap.to_h.keys).to contain_exactly(:eth0)
    end
  end
end
