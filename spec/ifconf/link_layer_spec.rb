RSpec.describe Ifconf::LinkLayer do
  describe ".build" do
    context "with Ethernet" do
      let(:mac) { Ifconf::MacAddress.parse("08:00:27:4e:66:a1") }
      let(:ll) { described_class.build("Ethernet", mac, 1000) }

      it "builds EthernetLinkLayer with correct type and attributes" do
        expect(ll).to be_a(Ifconf::EthernetLinkLayer)
        expect(ll).to have_attributes(encapsulation: :ethernet, tx_queue_len: 1000)
      end

      it "stores the hardware address" do
        expect(ll.hardware_addr).to eq(mac)
      end
    end

    it "builds LoopbackLinkLayer" do
      ll = described_class.build("Local Loopback", nil, 1000)
      expect(ll).to be_a(Ifconf::LoopbackLinkLayer)
      expect(ll).to have_attributes(encapsulation: :loopback, hardware_addr: nil, tx_queue_len: 1000)
    end

    it "builds TunnelLinkLayer" do
      ll = described_class.build("IPIP Tunnel", nil, nil)
      expect(ll).to be_a(Ifconf::TunnelLinkLayer)
      expect(ll).to have_attributes(encapsulation: :tunnel, hardware_addr: nil, tx_queue_len: nil)
    end

    it "builds PppLinkLayer" do
      ll = described_class.build("Point-to-Point Protocol", nil, nil)
      expect(ll).to be_a(Ifconf::PppLinkLayer)
      expect(ll).to have_attributes(encapsulation: :ppp)
    end

    it "builds UnknownLinkLayer for unrecognized encap" do
      ll = described_class.build("SomeNewEncap", nil, nil)
      expect(ll).to be_a(Ifconf::UnknownLinkLayer)
      expect(ll).to have_attributes(encapsulation: :unknown)
    end
  end

  describe "invariants" do
    it "raises for Ethernet without MAC" do
      expect { described_class.build("Ethernet", nil, 1000) }
        .to raise_error(Ifconf::Error)
    end

    it "raises for Loopback with MAC" do
      mac = Ifconf::MacAddress.parse("08:00:27:4e:66:a1")
      expect { described_class.build("Local Loopback", mac, 1000) }
        .to raise_error(Ifconf::Error)
    end
  end
end
