RSpec.describe Ifconf::Snapshot do
  let(:eth0) { build_eth0 }
  let(:lo) { build_lo }
  let(:enp0s8) { build_enp0s8 }
  let(:snapshot) { described_class.build(interfaces: [eth0, lo, enp0s8], errors: []) }

  describe ".build" do
    it "sets captured_at within 1 second" do
      expect(snapshot.captured_at).to be_within(1).of(Time.now)
    end

    it "stores count" do
      expect(snapshot.count).to eq(3)
      expect(snapshot.error_count).to eq(0)
    end

    it "reports no errors" do
      expect(snapshot.errors?).to be false
    end

    it "raises for duplicate names" do
      expect {
        described_class.build(interfaces: [eth0, eth0], errors: [])
      }.to raise_error(Ifconf::Error, /duplicate/)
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
    it "returns all names as symbols" do
      expect(snapshot.names).to contain_exactly(:eth0, :lo, :enp0s8)
    end
  end

  describe "symbol-keyed storage (issue DCF32D3C)" do
    it "#interfaces is keyed by symbols" do
      expect(snapshot.interfaces.keys).to all(be_a(Symbol))
    end

    it "#names contains only symbols" do
      expect(snapshot.names).to all(be_a(Symbol))
    end

    it "lookup works via string or symbol interchangeably" do
      expect(snapshot[:eth0]).to eq(snapshot["eth0"])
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
      expect(snapshot.all_ipv4_addresses).to match_array(expected)
    end

    it "all_ipv6_addresses" do
      expected = [Network::IP.new("fe80::a00:27ff:fe4e:66a1"),
                  Network::IP.new("2001:db8::1"),
                  Network::IP.new("::1")]
      expect(snapshot.all_ipv6_addresses).to match_array(expected)
    end

    it "all_mac_addresses" do
      expected = [Ifconf::MacAddress.parse("08:00:27:4e:66:a1"),
                  Ifconf::MacAddress.parse("08:00:27:aa:bb:cc")]
      expect(snapshot.all_mac_addresses).to match_array(expected)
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
    let(:error_a) { Ifconf::ParseError.build(raw: "x", reason: "no flags= pattern found in header line", line: 0) }
    let(:error_b) { Ifconf::ParseError.build(raw: "y", reason: "missing RX packets line", line: 10, severity: :warning) }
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
    it "responds to each and map" do
      expect(snapshot).to respond_to(:each)
      expect(snapshot).to respond_to(:map)
    end

    it "responds to select" do
      expect(snapshot).to respond_to(:select)
    end

    it "maps names" do
      expect(snapshot.map(&:name)).to contain_exactly("eth0", "lo", "enp0s8")
    end
  end
end
