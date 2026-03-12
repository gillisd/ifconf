# frozen_string_literal: true

RSpec.describe Ifconfig::Snapshot do
  let(:eth0_flags) { Ifconfig::InterfaceFlags.parse(4163, %w[UP BROADCAST RUNNING MULTICAST], 1500) }
  let(:eth0_link) { Ifconfig::LinkLayer.build("Ethernet", Ifconfig::MacAddress.parse("08:00:27:4e:66:a1"), 1000) }
  let(:eth0_ipv4) { Ifconfig::Ipv4Config.build(addr: "192.168.1.42", prefix: 24, bcast: "192.168.1.255") }
  let(:eth0_ipv6s) do
    [
      Ifconfig::Ipv6Config.build(addr: "fe80::a00:27ff:fe4e:66a1", prefix: 64, scope: :link),
      Ifconfig::Ipv6Config.build(addr: "2001:db8::1", prefix: 64, scope: :global)
    ]
  end
  let(:eth0_stats) do
    Ifconfig::InterfaceStatistics.build(
      rx: { packets: 154_823, bytes: 114_523_789, errors: 3, dropped: 1 },
      tx: { packets: 98_234, bytes: 8_765_432 }
    )
  end
  let(:eth0) do
    Ifconfig::NetworkInterface.build(
      name: "eth0", flags: eth0_flags, link_layer: eth0_link,
      ipv4_config: eth0_ipv4, ipv6_configs: eth0_ipv6s, statistics: eth0_stats
    )
  end

  let(:lo_flags) { Ifconfig::InterfaceFlags.parse(73, %w[UP LOOPBACK RUNNING], 65_536) }
  let(:lo_link) { Ifconfig::LinkLayer.build("Local Loopback", nil, 1000) }
  let(:lo_ipv4) { Ifconfig::Ipv4Config.build(addr: "127.0.0.1", prefix: 8) }
  let(:lo_ipv6s) { [Ifconfig::Ipv6Config.build(addr: "::1", prefix: 128, scope: :host)] }
  let(:lo_stats) { Ifconfig::InterfaceStatistics.build(rx: { packets: 1024, bytes: 82_432 }, tx: { packets: 1024, bytes: 82_432 }) }
  let(:lo) do
    Ifconfig::NetworkInterface.build(
      name: "lo", flags: lo_flags, link_layer: lo_link,
      ipv4_config: lo_ipv4, ipv6_configs: lo_ipv6s, statistics: lo_stats
    )
  end

  let(:down_flags) { Ifconfig::InterfaceFlags.parse(4098, %w[BROADCAST MULTICAST], 1500) }
  let(:down_link) { Ifconfig::LinkLayer.build("Ethernet", Ifconfig::MacAddress.parse("08:00:27:aa:bb:cc"), 1000) }
  let(:enp0s8) do
    Ifconfig::NetworkInterface.build(
      name: "enp0s8", flags: down_flags, link_layer: down_link,
      statistics: Ifconfig::InterfaceStatistics.zero
    )
  end

  let(:snapshot) { described_class.build(interfaces: [eth0, lo, enp0s8], errors: []) }

  describe ".build" do
    it "sets captured_at within 1 second" do
      expect(snapshot.captured_at).to be_within(1).of(Time.now)
    end

    it "stores count and errors" do
      expect(snapshot.count).to eq(3)
      expect(snapshot.error_count).to eq(0)
      expect(snapshot.errors?).to be false
    end

    it "raises for duplicate names" do
      expect {
        described_class.build(interfaces: [eth0, eth0], errors: [])
      }.to raise_error(Ifconfig::Error, /duplicate/)
    end
  end

  describe "lookup by name" do
    it { expect(snapshot["eth0"].name).to eq("eth0") }
    it { expect(snapshot["lo"].name).to eq("lo") }
    it { expect(snapshot["enp0s8"].name).to eq("enp0s8") }
    it { expect(snapshot["nonexistent"]).to be_nil }
    it { expect(snapshot[:eth0].name).to eq("eth0") }
    it { expect(snapshot[:nonexistent]).to be_nil }
  end

  describe "#deconstruct_keys" do
    it "returns all interfaces as symbol-keyed hash when keys is nil" do
      result = snapshot.deconstruct_keys(nil)
      expect(result.keys).to contain_exactly(:eth0, :lo, :enp0s8)
      expect(result[:eth0]).to eq(eth0)
    end

    it "returns only requested keys" do
      result = snapshot.deconstruct_keys([:eth0, :lo])
      expect(result.keys).to contain_exactly(:eth0, :lo)
    end

    it "omits keys that do not match an interface" do
      result = snapshot.deconstruct_keys([:eth0, :missing])
      expect(result.keys).to contain_exactly(:eth0)
    end

    it "works with pattern matching" do
      snapshot => { eth0: matched }
      expect(matched).to eq(eth0)
    end
  end

  describe "lookup by IP" do
    it { expect(snapshot.find_by_ip("192.168.1.42").name).to eq("eth0") }
    it { expect(snapshot.find_by_ip("127.0.0.1").name).to eq("lo") }
    it { expect(snapshot.find_by_ip("10.0.0.1")).to be_nil }
  end

  describe "lookup by MAC" do
    it { expect(snapshot.find_by_mac("08:00:27:4e:66:a1").name).to eq("eth0") }
    it { expect(snapshot.find_by_mac("08:00:27:aa:bb:cc").name).to eq("enp0s8") }
    it { expect(snapshot.find_by_mac("aa:bb:cc:dd:ee:ff")).to be_nil }
  end

  describe "name listing" do
    it "returns all names" do
      expect(snapshot.names).to contain_exactly("eth0", "lo", "enp0s8")
    end
  end

  describe "filters" do
    it "operational returns 2" do
      expect(snapshot.operational.map(&:name)).to contain_exactly("eth0", "lo")
    end

    it { expect(snapshot.with_ipv4.map(&:name)).to contain_exactly("eth0", "lo") }
    it { expect(snapshot.with_ipv6.map(&:name)).to contain_exactly("eth0", "lo") }
    it { expect(snapshot.with_ip.map(&:name)).to contain_exactly("eth0", "lo") }
    it { expect(snapshot.ethernet_interfaces.map(&:name)).to contain_exactly("eth0", "enp0s8") }

    it "loopback returns lo" do
      expect(snapshot.loopback.name).to eq("lo")
    end

    it "up returns 2" do
      expect(snapshot.up.map(&:name)).to contain_exactly("eth0", "lo")
    end

    it "down returns 1" do
      expect(snapshot.down.map(&:name)).to contain_exactly("enp0s8")
    end
  end

  describe "aggregates" do
    it "all_ipv4_addresses" do
      expected = [Network::IP.new("192.168.1.42"),
                  Network::IP.new("127.0.0.1")]
      expect(snapshot.all_ipv4_addresses).to contain_exactly(*expected)
    end

    it "all_ipv6_addresses" do
      expected = [Network::IP.new("fe80::a00:27ff:fe4e:66a1"),
                  Network::IP.new("2001:db8::1"),
                  Network::IP.new("::1")]
      expect(snapshot.all_ipv6_addresses).to contain_exactly(*expected)
    end

    it "all_mac_addresses" do
      expected = [Ifconfig::MacAddress.parse("08:00:27:4e:66:a1"),
                  Ifconfig::MacAddress.parse("08:00:27:aa:bb:cc")]
      expect(snapshot.all_mac_addresses).to contain_exactly(*expected)
    end

    it "total_rx_bytes" do
      expect(snapshot.total_rx_bytes).to eq(114_606_221)
    end

    it "total_tx_bytes" do
      expect(snapshot.total_tx_bytes).to eq(8_847_864)
    end

    it "unhealthy returns 1" do
      expect(snapshot.unhealthy_interfaces.map(&:name)).to contain_exactly("eth0")
    end
  end

  describe "error queries" do
    let(:error_a) { Ifconfig::ParseError.build(raw: "x", reason: "no flags= pattern found in header line", line: 0) }
    let(:error_b) { Ifconfig::ParseError.build(raw: "y", reason: "missing RX packets line", line: 10, severity: :warning) }
    let(:snapshot_with_errors) { described_class.build(interfaces: [eth0], errors: [error_a, error_b]) }

    it "has 2 errors" do
      expect(snapshot_with_errors.error_count).to eq(2)
    end

    it "warnings returns 1" do
      expect(snapshot_with_errors.warnings.length).to eq(1)
      expect(snapshot_with_errors.warnings.first.reason).to eq("missing RX packets line")
    end

    it "hard_errors returns 1" do
      expect(snapshot_with_errors.hard_errors.length).to eq(1)
      expect(snapshot_with_errors.hard_errors.first.reason).to eq("no flags= pattern found in header line")
    end
  end

  describe "enumerable" do
    it "responds to each, map, select" do
      expect(snapshot).to respond_to(:each)
      expect(snapshot).to respond_to(:map)
      expect(snapshot).to respond_to(:select)
    end

    it "maps names" do
      expect(snapshot.map(&:name)).to contain_exactly("eth0", "lo", "enp0s8")
    end
  end
end
