RSpec.describe "Ifconf.parse integration (macOS fixtures)" do
  describe "pipeline 13 macOS bridge100 with hex-letter flags (issue E03CE320)" do
    let(:raw) do
      <<~BLOCK
        bridge100: flags=8a63<UP,BROADCAST,SMART,RUNNING,ALLMULTI,SIMPLEX,MULTICAST> mtu 1500
        \tether fa:4d:89:46:b7:64
        \tinet 192.168.64.1 netmask 0xffffff00 broadcast 192.168.64.255
        \tinet6 fe80::f84d:89ff:fe46:b764%bridge100 prefixlen 64 scopeid 0x1d
        \tinet6 fd5d:deba:d747:e140:1848:9f13:c3d7:5b15 prefixlen 64 autoconf secured
        \tnd6 options=201<PERFORMNUD,DAD>
        \tmedia: autoselect
        \tstatus: active
      BLOCK
    end

    let(:snapshot) { Ifconf.parse(raw) }
    let(:iface) { snapshot["bridge100"] }

    it "parses bridge100 without producing a ParseError" do
      expect(snapshot.error_count).to eq(0)
    end

    it "records bridge100 in the snapshot" do
      expect(snapshot.names).to contain_exactly("bridge100")
    end

    it "reports the expected IPv4 address" do
      expect(iface.ipv4_address).to eq(Network::IP.new("192.168.64.1"))
    end

    it "reports the expected MAC address" do
      expect(iface.mac_address).to eq(Ifconf::MacAddress.parse("fa:4d:89:46:b7:64"))
    end

    it "captures both IPv6 addresses" do
      expect(iface.ipv6_configs.size).to eq(2)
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

      it "is operational" do
        expect(iface).to be_operational
      end

      it "reports ethernet encapsulation" do
        expect(iface.encapsulation).to eq(:ethernet)
      end

      it "has MTU 1500" do
        expect(iface.mtu).to eq(1500)
      end

      it "reports the IPv4 address" do
        expect(iface.ipv4_address).to eq(Network::IP.new("192.168.1.5"))
      end

      it "has prefix length 24" do
        expect(iface.ipv4_config.prefix_length).to eq(24)
      end

      it "reports the broadcast address" do
        expect(iface.ipv4_config.broadcast).to eq(Network::IP.new("192.168.1.255"))
      end

      it "reports the MAC address" do
        expect(iface.mac_address).to eq(Ifconf::MacAddress.parse("88:66:5a:12:34:56"))
      end

      it "has one IPv6 config" do
        expect(iface.ipv6_configs.size).to eq(1)
      end

      it "marks its only IPv6 config as link scope" do
        expect(iface.ipv6_configs[0].scope).to eq(:link)
      end

      it "has zero statistics" do
        expect(iface.statistics).to eq(Ifconf::InterfaceStatistics.zero)
      end
    end

    describe "lo0" do
      let(:iface) { snapshot["lo0"] }

      it "is operational" do
        expect(iface).to be_operational
      end

      it "has MTU 16384" do
        expect(iface.mtu).to eq(16_384)
      end

      it "reports the loopback IPv4 address" do
        expect(iface.ipv4_address).to eq(Network::IP.new("127.0.0.1"))
      end

      it "has prefix length 8" do
        expect(iface.ipv4_config.prefix_length).to eq(8)
      end

      it "has two IPv6 configs" do
        expect(iface.ipv6_configs.size).to eq(2)
      end

      it "has zero statistics" do
        expect(iface.statistics).to eq(Ifconf::InterfaceStatistics.zero)
      end
    end

    describe "ap1 (mtu 0, inactive)" do
      let(:iface) { snapshot["ap1"] }

      it "has MTU 0" do
        expect(iface.mtu).to eq(0)
      end

      it "is not up" do
        expect(iface).not_to be_up
      end

      it "reports ethernet encapsulation" do
        expect(iface.encapsulation).to eq(:ethernet)
      end

      it "reports the MAC address" do
        expect(iface.mac_address).to eq(Ifconf::MacAddress.parse("88:66:5a:12:34:57"))
      end

      it "has no IPv4 config" do
        expect(iface.ipv4_config).not_to be_present
      end

      it "has no IPv6 configs" do
        expect(iface.ipv6_configs).to be_empty
      end

      it "has zero statistics" do
        expect(iface.statistics).to eq(Ifconf::InterfaceStatistics.zero)
      end
    end
  end
end
