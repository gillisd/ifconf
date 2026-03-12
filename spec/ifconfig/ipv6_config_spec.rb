# frozen_string_literal: true

RSpec.describe Ifconfig::Ipv6Config do
  describe ".build" do
    it "builds link-local config" do
      c = described_class.build(addr: "fe80::a00:27ff:fe4e:66a1", prefix: 64, scope: :link)
      expect(c.address).to eq(Ronin::Support::Network::IP.new("fe80::a00:27ff:fe4e:66a1"))
      expect(c).to have_attributes(prefix_length: 64, scope: :link)
    end

    it "builds global config" do
      c = described_class.build(addr: "2001:db8::1", prefix: 64, scope: :global)
      expect(c.address).to eq(Ronin::Support::Network::IP.new("2001:db8::1"))
      expect(c).to have_attributes(scope: :global)
    end

    it "builds host config" do
      c = described_class.build(addr: "::1", prefix: 128, scope: :host)
      expect(c.address).to eq(Ronin::Support::Network::IP.new("::1"))
      expect(c).to have_attributes(scope: :host)
    end

    it "derives :link scope for fe80:: when scope is nil" do
      c = described_class.build(addr: "fe80::1", prefix: 64)
      expect(c).to have_attributes(scope: :link)
    end

    it "derives :global scope for 2001:db8:: when scope is nil" do
      c = described_class.build(addr: "2001:db8::1", prefix: 64)
      expect(c).to have_attributes(scope: :global)
    end

    it "derives :host scope for ::1 when scope is nil" do
      c = described_class.build(addr: "::1", prefix: 128)
      expect(c).to have_attributes(scope: :host)
    end
  end

  describe "predicates" do
    it "link scope is link_local" do
      c = described_class.build(addr: "fe80::1", prefix: 64, scope: :link)
      expect(c).to be_link_local
      expect(c).not_to be_global
    end

    it "global scope is global" do
      c = described_class.build(addr: "2001:db8::1", prefix: 64, scope: :global)
      expect(c).to be_global
      expect(c).not_to be_link_local
    end
  end

  describe "#includes_ip?" do
    let(:config) { described_class.build(addr: "fe80::a00:27ff:fe4e:66a1", prefix: 64, scope: :link) }

    it { expect(config.includes_ip?("fe80::1")).to be true }
    it { expect(config.includes_ip?("2001:db8::1")).to be false }
  end

  describe "#to_cidr_string" do
    it "formats correctly" do
      c = described_class.build(addr: "fe80::a00:27ff:fe4e:66a1", prefix: 64, scope: :link)
      expect(c.to_cidr_string).to eq("fe80::a00:27ff:fe4e:66a1/64")
    end
  end

  it "is frozen after construction" do
    c = described_class.build(addr: "fe80::1", prefix: 64, scope: :link)
    expect(c).to be_frozen
  end
end
