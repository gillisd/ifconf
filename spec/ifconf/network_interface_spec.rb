RSpec.describe Ifconf::NetworkInterface do
  let(:eth0_flags) { build_eth0_flags }
  let(:eth0_link) { build_eth0_link }
  let(:eth0_stats) { build_eth0_stats }
  let(:eth0) { build_eth0 }
  let(:lo) { build_lo }
  let(:enp0s8) { build_enp0s8 }

  describe "name validation" do
    it "raises for name with space" do
      expect {
        described_class.build(name: "eth 0", flags: eth0_flags, link_layer: eth0_link, statistics: eth0_stats)
      }.to raise_error(Ifconf::InvalidInterfaceName) { |e|
        expect(e.raw_value).to eq("eth 0")
      }
    end

    it "raises for empty name" do
      expect {
        described_class.build(name: "", flags: eth0_flags, link_layer: eth0_link, statistics: eth0_stats)
      }.to raise_error(Ifconf::InvalidInterfaceName)
    end

    %w[eth0 enp0s3 wlan0 br-1234abcd veth1234567 docker0 lo bond0.100].each do |name|
      it "accepts #{name}" do
        expect {
          described_class.build(name: name, flags: eth0_flags, link_layer: eth0_link, statistics: eth0_stats)
        }.not_to raise_error
      end
    end
  end

  describe "queries on eth0" do
    it { expect(eth0).to be_up }
    it { expect(eth0).to be_running }
    it { expect(eth0).to be_operational }
    it { expect(eth0).not_to be_loopback }
    it { expect(eth0.encapsulation).to eq(:ethernet) }
    it { expect(eth0.ipv4_config).to be_present }
    it { expect(eth0.ipv4_address).to eq(Network::IP.new("192.168.1.42")) }
    it { expect(eth0.ipv6_configs.size).to eq(2) }
    it { expect(eth0.all_addresses.size).to eq(3) }
    it { expect(eth0.mac_address).to eq(Ifconf::MacAddress.parse("08:00:27:4e:66:a1")) }
    it { expect(eth0.mtu).to eq(1500) }
    it { expect(eth0).not_to be_healthy }
  end

  describe "queries on lo" do
    it { expect(lo).to be_loopback }
    it { expect(lo.ipv4_config).to be_present }
    it { expect(lo.ipv4_address).to eq(Network::IP.new("127.0.0.1")) }
    it { expect(lo.mac_address).to be_nil }
    it { expect(lo.mtu).to eq(65_536) }
    it { expect(lo).to be_healthy }
  end

  describe "queries on enp0s8 (down, no IP)" do
    it { expect(enp0s8).not_to be_up }
    it { expect(enp0s8).not_to be_operational }
    it { expect(enp0s8.ipv4_config).not_to be_present }
    it { expect(enp0s8.ipv4_address).to be_nil }
    it { expect(enp0s8.ipv6_configs).to be_empty }
  end

  describe "#owns_ip?" do
    it { expect(eth0.owns_ip?("192.168.1.42")).to be true }
    it { expect(eth0.owns_ip?("192.168.1.1")).to be true }
    it { expect(eth0.owns_ip?("10.0.0.1")).to be false }
    it { expect(eth0.owns_ip?("fe80::1")).to be true }
    it { expect(eth0.owns_ip?("2001:db8::99")).to be true }
    it { expect(eth0.owns_ip?("2001:db9::1")).to be false }
  end

  describe "#subnet_size" do
    it "returns host count for configured IPv4" do
      expect(eth0.subnet_size).to eq(build_eth0_inet.host_count)
    end

    it "returns nil when no IPv4 is configured" do
      expect(enp0s8.subnet_size).to be_nil
    end
  end

  describe "identity" do
    it "two interfaces with same name are equal regardless of MTU" do
      other_flags = Ifconf::InterfaceFlags.parse(4163, %w[UP BROADCAST RUNNING MULTICAST], 9000)
      other = described_class.build(name: "eth0", flags: other_flags, link_layer: eth0_link, statistics: eth0_stats)
      expect(eth0).to eq(other)
      expect(eth0.hash).to eq(other.hash)
    end

    it "eth0 and lo are not equal" do
      expect(eth0).not_to eq(lo)
    end
  end

  describe "frozen after construction" do
    it { expect(eth0).to be_frozen }
    it { expect(eth0.ipv6_configs).to be_frozen }
  end

  describe "#to_s and #inspect" do
    it { expect(eth0.to_s).to eq("eth0") }
    it { expect(eth0.inspect).to eq("#<Ifconf::NetworkInterface name=eth0>") }
  end

  describe "pattern matching and conversion (issues A3B4304A, F9C301BE)" do
    describe "#deconstruct_keys" do
      it "responds to deconstruct_keys on an instance" do
        expect(eth0).to respond_to(:deconstruct_keys)
      end

      it "returns the full attribute hash when called with nil" do
        expect(eth0.deconstruct_keys(nil)).to eq(eth0.to_h)
      end

      it "returns only requested keys when called with an array" do
        expect(eth0.deconstruct_keys(%i[name statistics]).keys).to contain_exactly(:name, :statistics)
      end
    end

    describe "#to_h" do
      it "returns the six core attributes as a hash" do
        expect(eth0.to_h.keys)
          .to contain_exactly(:name, :flags, :link_layer, :ipv4_config, :ipv6_configs, :statistics)
      end

      it "pairs each key with its reader value" do
        expect(eth0.to_h).to include(name: "eth0", flags: eth0.flags, statistics: eth0.statistics)
      end
    end

    describe "case/in pattern matching" do
      it "matches on top-level attributes" do
        matched = case eth0
                  in { name: "eth0", flags:, statistics: } then true
                  end
        expect(matched).to be true
      end

      it "matches recursively through sub-objects" do
        matched = case eth0
                  in { flags: { up: true }, ipv4_config: { present: true, address: Network::IP => ip } }
                    ip.to_s
                  end
        expect(matched).to eq("192.168.1.42")
      end

      it "matches against a null ipv4 config for a down interface" do
        matched = case enp0s8
                  in { ipv4_config: { present: false, address: nil } } then :null
                  in { ipv4_config: { present: true } } then :present
                  end
        expect(matched).to eq(:null)
      end
    end
  end
end
