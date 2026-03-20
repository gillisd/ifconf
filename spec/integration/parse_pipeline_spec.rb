RSpec.describe "Ifconf.parse integration" do
  let(:snapshot) { Ifconf.parse(Fixtures::FULL_OUTPUT) }

  describe "pipeline 1 parse and count" do
    it "parses 3 interfaces with 0 errors" do
      expect(snapshot.count).to eq(3)
      expect(snapshot.error_count).to eq(0)
    end

    it "has expected interface names" do
      expect(snapshot.names).to contain_exactly("eth0", "lo", "enp0s8")
    end
  end

  describe "pipeline 2 lookup by name" do
    it { expect(snapshot["eth0"].name).to eq("eth0") }
    it { expect(snapshot["lo"].name).to eq("lo") }
    it { expect(snapshot["enp0s8"].name).to eq("enp0s8") }
    it { expect(snapshot["nonexistent"]).to be_nil }
  end

  describe "pipeline 3 lookup by IP" do
    it { expect(snapshot.find_by_ip("192.168.1.42").name).to eq("eth0") }
    it { expect(snapshot.find_by_ip("127.0.0.1").name).to eq("lo") }
    it { expect(snapshot.find_by_ip("fe80::a00:27ff:fe4e:66a1").name).to eq("eth0") }
    it { expect(snapshot.find_by_ip("::1").name).to eq("lo") }
    it { expect(snapshot.find_by_ip("10.0.0.99")).to be_nil }
  end

  describe "pipeline 4 lookup by MAC" do
    it { expect(snapshot.find_by_mac("08:00:27:4e:66:a1").name).to eq("eth0") }
    it { expect(snapshot.find_by_mac("08:00:27:aa:bb:cc").name).to eq("enp0s8") }
    it { expect(snapshot.find_by_mac("aa:bb:cc:dd:ee:ff")).to be_nil }
  end

  describe "pipeline 5 interface state" do
    describe "eth0" do
      let(:iface) { snapshot["eth0"] }

      it { expect(iface).to be_operational }
      it { expect(iface).not_to be_loopback }
      it { expect(iface.encapsulation).to eq(:ethernet) }
      it { expect(iface.ipv4_config).to be_present }
      it { expect(iface.ipv4_address).to eq(Network::IP.new("192.168.1.42")) }
      it { expect(iface.mac_address).to eq(Ifconf::MacAddress.parse("08:00:27:4e:66:a1")) }
      it { expect(iface.mtu).to eq(1500) }
      it { expect(iface.ipv6_configs.size).to eq(2) }
      it { expect(iface).not_to be_healthy }
    end

    describe "lo" do
      let(:iface) { snapshot["lo"] }

      it { expect(iface).to be_operational }
      it { expect(iface).to be_loopback }
      it { expect(iface.encapsulation).to eq(:loopback) }
      it { expect(iface.ipv4_config).to be_present }
      it { expect(iface.ipv4_address).to eq(Network::IP.new("127.0.0.1")) }
      it { expect(iface.mac_address).to be_nil }
      it { expect(iface.mtu).to eq(65_536) }
      it { expect(iface.ipv6_configs.size).to eq(1) }
      it { expect(iface).to be_healthy }
    end

    describe "enp0s8" do
      let(:iface) { snapshot["enp0s8"] }

      it { expect(iface).not_to be_operational }
      it { expect(iface).not_to be_up }
      it { expect(iface.encapsulation).to eq(:ethernet) }
      it { expect(iface.ipv4_config).not_to be_present }
      it { expect(iface.ipv4_address).to be_nil }
      it { expect(iface.mac_address).to eq(Ifconf::MacAddress.parse("08:00:27:aa:bb:cc")) }
      it { expect(iface.ipv6_configs).to be_empty }
    end
  end

  describe "pipeline 6 filters and aggregates" do
    it "operational" do
      expect(snapshot.operational.map(&:name)).to contain_exactly("eth0", "lo")
    end

    it "with_ipv4" do
      expect(snapshot.with_ipv4.map(&:name)).to contain_exactly("eth0", "lo")
    end

    it "with_ipv6" do
      expect(snapshot.with_ipv6.map(&:name)).to contain_exactly("eth0", "lo")
    end

    it "ethernet" do
      expect(snapshot.ethernet_interfaces.map(&:name)).to contain_exactly("eth0", "enp0s8")
    end

    it "loopback" do
      expect(snapshot.loopback.name).to eq("lo")
    end

    it "up" do
      expect(snapshot.up.map(&:name)).to contain_exactly("eth0", "lo")
    end

    it "down" do
      expect(snapshot.down.map(&:name)).to contain_exactly("enp0s8")
    end

    it "all IPv4 addresses" do
      expected = [Network::IP.new("192.168.1.42"), Network::IP.new("127.0.0.1")]
      expect(snapshot.all_ipv4_addresses).to match_array(expected)
    end

    it "all IPv6 addresses" do
      expected = [Network::IP.new("fe80::a00:27ff:fe4e:66a1"),
                  Network::IP.new("2001:db8::1"),
                  Network::IP.new("::1")]
      expect(snapshot.all_ipv6_addresses).to match_array(expected)
    end

    it "all MAC addresses" do
      expected = [Ifconf::MacAddress.parse("08:00:27:4e:66:a1"),
                  Ifconf::MacAddress.parse("08:00:27:aa:bb:cc")]
      expect(snapshot.all_mac_addresses).to match_array(expected)
    end

    it "total rx bytes" do
      expect(snapshot.total_rx_bytes).to eq(114_606_221)
    end

    it "total tx bytes" do
      expect(snapshot.total_tx_bytes).to eq(8_847_864)
    end

    it "unhealthy" do
      expect(snapshot.unhealthy_interfaces.map(&:name)).to contain_exactly("eth0")
    end
  end

  describe "pipeline 7 graceful degradation (single error)" do
    let(:snapshot) { Ifconf.parse(Fixtures::MALFORMED_THEN_ETH0) }

    it "has 1 interface and 1 error" do
      expect(snapshot.count).to eq(1)
      expect(snapshot.error_count).to eq(1)
    end

    it "reports errors present" do
      expect(snapshot.errors?).to be true
    end

    context "with the error" do
      let(:err) { snapshot.errors.first }

      it "has correct severity and reason" do
        expect(err.severity).to eq(:error)
        expect(err.reason).to eq("no flags= pattern found in header line")
      end

      it "has correct line_number and raw_fragment" do
        expect(err.line_number).to eq(0)
        expect(err.raw_fragment).to start_with("???bogus: not_a_real_interface")
      end

      it "formats the message" do
        expect(err.message).to eq("line 0: no flags= pattern found in header line")
      end
    end

    it "eth0 is still parsed correctly" do
      expect(snapshot["eth0"]).not_to be_nil
      expect(snapshot["eth0"].ipv4_address).to eq(Network::IP.new("192.168.1.42"))
    end
  end

  describe "pipeline 8 graceful degradation (multiple errors)" do
    let(:snapshot) { Ifconf.parse(Fixtures::TWO_MALFORMED_THEN_LO) }

    it "has 1 interface and 2 errors" do
      expect(snapshot.count).to eq(1)
      expect(snapshot.error_count).to eq(2)
    end

    it "lo is parsed correctly" do
      expect(snapshot["lo"]).not_to be_nil
      expect(snapshot["lo"].ipv4_address).to eq(Network::IP.new("127.0.0.1"))
    end

    context "with error 0" do
      let(:err) { snapshot.errors[0] }
      let(:expected_line) { 0 }

      it "has correct line and reason" do
        expect(err.line_number).to eq(expected_line)
        expect(err.reason).to eq("no flags= pattern found in header line")
      end

      it "has correct raw_fragment and message" do
        expect(err.raw_fragment).to start_with("???bogus")
        expect(err.message).to eq("line #{expected_line}: no flags= pattern found in header line")
      end
    end

    context "with error 1" do
      let(:err) { snapshot.errors[1] }
      let(:expected_line) { 4 }

      it "has correct line and reason" do
        expect(err.line_number).to eq(expected_line)
        expect(err.reason).to eq("no flags= pattern found in header line")
      end

      it "has correct raw_fragment and message" do
        expect(err.raw_fragment).to start_with("!!!also_broken")
        expect(err.message).to eq("line #{expected_line}: no flags= pattern found in header line")
      end
    end
  end

  describe "pipeline 9 macOS output" do
    let(:snapshot) { Ifconf.parse(Fixtures::MACOS_FULL_OUTPUT) }

    it "parses 3 interfaces with 0 errors" do
      expect(snapshot.count).to eq(3)
      expect(snapshot.error_count).to eq(0)
    end

    it "has expected interface names" do
      expect(snapshot.names).to contain_exactly("en0", "lo0", "ap1")
    end

    describe "en0" do
      let(:iface) { snapshot["en0"] }

      it { expect(iface).to be_operational }
      it { expect(iface.encapsulation).to eq(:ethernet) }
      it { expect(iface.mtu).to eq(1500) }
      it { expect(iface.ipv4_address).to eq(Network::IP.new("192.168.1.5")) }
      it { expect(iface.ipv4_config.prefix_length).to eq(24) }
      it { expect(iface.ipv4_config.broadcast).to eq(Network::IP.new("192.168.1.255")) }
      it { expect(iface.mac_address).to eq(Ifconf::MacAddress.parse("88:66:5a:12:34:56")) }
      it { expect(iface.ipv6_configs.size).to eq(1) }
      it { expect(iface.ipv6_configs[0].scope).to eq(:link) }
      it { expect(iface.statistics).to eq(Ifconf::InterfaceStatistics.zero) }
    end

    describe "lo0" do
      let(:iface) { snapshot["lo0"] }

      it { expect(iface).to be_operational }
      it { expect(iface.mtu).to eq(16_384) }
      it { expect(iface.ipv4_address).to eq(Network::IP.new("127.0.0.1")) }
      it { expect(iface.ipv4_config.prefix_length).to eq(8) }
      it { expect(iface.ipv6_configs.size).to eq(2) }
      it { expect(iface.statistics).to eq(Ifconf::InterfaceStatistics.zero) }
    end

    describe "ap1 (mtu 0, inactive)" do
      let(:iface) { snapshot["ap1"] }

      it { expect(iface.mtu).to eq(0) }
      it { expect(iface).not_to be_up }
      it { expect(iface.encapsulation).to eq(:ethernet) }
      it { expect(iface.mac_address).to eq(Ifconf::MacAddress.parse("88:66:5a:12:34:57")) }
      it { expect(iface.ipv4_config).not_to be_present }
      it { expect(iface.ipv6_configs).to be_empty }
      it { expect(iface.statistics).to eq(Ifconf::InterfaceStatistics.zero) }
    end
  end

  describe "pipeline 10 -- two inet lines (first wins)" do
    let(:raw) do
      <<~RAW
        test0: flags=4163<UP,BROADCAST,RUNNING,MULTICAST>  mtu 1500
                inet 192.168.1.42  netmask 255.255.255.0  broadcast 192.168.1.255
                inet 10.0.0.1  netmask 255.0.0.0
                ether 08:00:27:4e:66:a1  txqueuelen 1000  (Ethernet)
                RX packets 0  bytes 0 (0.0 B)
                RX errors 0  dropped 0  overruns 0  frame 0
                TX packets 0  bytes 0 (0.0 B)
                TX errors 0  dropped 0 overruns 0  carrier 0  collisions 0
      RAW
    end
    let(:snapshot) { Ifconf.parse(raw) }

    it "uses the first inet line" do
      expect(snapshot["test0"].ipv4_address).to eq(Network::IP.new("192.168.1.42"))
    end
  end

  describe "pipeline 11 -- invalid IPv4 address produces ParseError" do
    let(:raw) do
      <<~RAW
        test0: flags=4163<UP,BROADCAST,RUNNING,MULTICAST>  mtu 1500
                inet not-an-ip  netmask 255.255.255.0
                ether 08:00:27:4e:66:a1  txqueuelen 1000  (Ethernet)
                RX packets 0  bytes 0 (0.0 B)
                RX errors 0  dropped 0  overruns 0  frame 0
                TX packets 0  bytes 0 (0.0 B)
                TX errors 0  dropped 0 overruns 0  carrier 0  collisions 0
      RAW
    end
    let(:snapshot) { Ifconf.parse(raw) }

    it "produces a parse error instead of crashing" do
      expect(snapshot.count).to eq(0)
      expect(snapshot.error_count).to eq(1)
    end
  end

  describe "pipeline 12 -- empty input" do
    let(:snapshot) { Ifconf.parse("") }

    it "has 0 interfaces and 0 errors" do
      expect(snapshot.count).to eq(0)
      expect(snapshot.error_count).to eq(0)
    end

    it "has empty names and operational lists" do
      expect(snapshot.names).to be_empty
      expect(snapshot.operational).to be_empty
    end
  end
end
