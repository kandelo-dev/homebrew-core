class Hwdata < Formula
  desc "Names of PCI, USB and display vendors and devices"
  homepage "https://github.com/vcrhonek/hwdata"
  url "https://github.com/vcrhonek/hwdata/archive/refs/tags/v0.414.tar.gz"
  sha256 "553944a95d4ffedab13745a16a9fa552394f05b273b4a8318b11b0d456b23159"
  license "GPL-2.0-or-later"
  compatibility_version 1

  depends_on "pkgconf" => :test

  deny_network_access!

  def install
    # The blacklist is for Linux's kernel modules.
    system "./configure", "--prefix=#{prefix}", "--disable-blacklist"
    system "make", "install"
  end

  test do
    data = shell_output("pkgconf --variable=pkgdatadir hwdata").chomp
    assert_match(/^DEL\tDell/, File.read("#{data}/pnp.ids"))
  end
end
