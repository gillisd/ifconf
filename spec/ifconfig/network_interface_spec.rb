# frozen_string_literal: true

RSpec.describe Ifconfig::NetworkInterface do
  let(:eth0_flags) { Ifconfig::InterfaceFlags.parse(4163, %w[UP BROADCAST RUNNING MULTICAST], 1500) }
  let(:eth0_link) { Ifconfig::LinkLayer.build("Ethernet", Ifconfig::MacAddress.parse("08:00:27:4e:66:a1"), 1000) }
  let(:eth0_ipv4) { Ifconfig::Ipv4Config.build(addr: "192.168.1.42", prefix: 24, bcast: "192.168.1.255") }
  let(:eth0_ipv6_link) { Ifconfig::Ipv6Config.build(addr: "fe80::a00:27ff:fe4e:66a1", prefix: 64, scope: :link) }
  let(:eth0_ipv6_global) { Ifconfig::Ipv6Config.build(addr: "2001:db8::1", prefix: 64, scope: :global) }
  let(:eth0_stats) do
    Ifconfig::InterfaceStatistics.build(
      rx: { packets: 154_823, bytes: 114_523_789, errors: 3, dropped: 1 },
      tx: { packets: 98_234, bytes: 8_765_432 }
    )
  end
  let(:eth0) do
    described_class.build(
      name: "eth0", flags: eth0_flags, link_layer: eth0_link,
      ipv4_config: eth0_ipv4, ipv6_configs: [eth0_ipv6_link, eth0_ipv6_global],
      statistics: eth0_stats
    )
  end

  let(:lo_flags) { Ifconfig::InterfaceFlags.parse(73, %w[UP LOOPBACK RUNNING], 65_536) }
  let(:lo_link) { Ifconfig::LinkLayer.build("Local Loopback", nil, 1000) }
  let(:lo_ipv4) { Ifconfig::Ipv4Config.build(addr: "127.0.0.1", prefix: 8) }
  let(:lo_ipv6) { Ifconfig::Ipv6Config.build(addr: "::1", prefix: 128, scope: :host) }
  let(:lo_stats) do
    Ifconfig::InterfaceStatistics.build(
      rx: { packets: 1024, bytes: 82_432 },
      tx: { packets: 1024, bytes: 82_432 }
    )
  end
  let(:lo) do
    described_class.build(
      name: "lo", flags: lo_flags, link_layer: lo_link,
      ipv4_config: lo_ipv4, ipv6_configs: [lo_ipv6],
      statistics: lo_stats
    )
  end

  let(:down_flags) { Ifconfig::InterfaceFlags.parse(4098, %w[BROADCAST MULTICAST], 1500) }
  let(:down_link) { Ifconfig::LinkLayer.build("Ethernet", Ifconfig::MacAddress.parse("08:00:27:aa:bb:cc"), 1000) }
  let(:down_stats) { Ifconfig::InterfaceStatistics.zero }
  let(:enp0s8) do
    described_class.build(
      name: "enp0s8", flags: down_flags, link_layer: down_link,
      statistics: down_stats
    )
  end

  describe "name validation" do
    it "raises for name with space" do
      expect {
        described_class.build(name: "eth 0", flags: eth0_flags, link_layer: eth0_link, statistics: eth0_stats)
      }.to raise_error(Ifconfig::InvalidInterfaceName) { |e|
        expect(e.raw_value).to eq("eth 0")
      }
    end

    it "raises for empty name" do
      expect {
        described_class.build(name: "", flags: eth0_flags, link_layer: eth0_link, statistics: eth0_stats)
      }.to raise_error(Ifconfig::InvalidInterfaceName)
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
    it { expect(eth0.mac_address).to eq(Ifconfig::MacAddress.parse("08:00:27:4e:66:a1")) }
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
      expect(eth0.subnet_size).to eq(eth0_ipv4.host_count)
    end

    it "returns nil when no IPv4 is configured" do
      expect(enp0s8.subnet_size).to be_nil
    end
  end

  describe "identity" do
    it "two interfaces with same name are equal regardless of MTU" do
      other_flags = Ifconfig::InterfaceFlags.parse(4163, %w[UP BROADCAST RUNNING MULTICAST], 9000)
      other = described_class.build(
        name: "eth0", flags: other_flags, link_layer: eth0_link, statistics: eth0_stats
      )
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
    it { expect(eth0.inspect).to eq("#<Ifconfig::NetworkInterface name=eth0>") }
  end
end
