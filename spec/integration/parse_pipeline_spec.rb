RSpec.describe "Ifconf.parse integration (generic)" do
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
