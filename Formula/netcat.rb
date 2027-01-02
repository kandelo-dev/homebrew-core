class Netcat < Formula
  desc "Utility for managing network connections"
  homepage "https://netcat.sourceforge.net/"
  url "https://downloads.sourceforge.net/project/netcat/netcat/0.7.1/netcat-0.7.1.tar.bz2"
  sha256 "b55af0bbdf5acc02d1eb6ab18da2acd77a400bafd074489003f3df09676332bb"
  license "GPL-2.0-or-later"
  compatibility_version 1

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "2eee09eba62e9e975fa5f7918094ac73f3d029fd1d7e2a4909fb2e7516bce281"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo57: "3bbacfd7c49a68d087b4baa93eef95ebdd12785cd110bbfa4c54c43ebc0952b1"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo:   "0d79ae39d584f4ddacd7a7a571cfb6b102e41a7c0ab1b6dd97b4888c3a7ac614"
  end

  depends_on "autoconf" => :build
  depends_on "automake" => :build

  # Fix running on Linux ARM64, using patch from Arch Linux ARM.
  patch do
    on_arm do
      url "https://raw.githubusercontent.com/archlinuxarm/PKGBUILDs/05ebc1439262e7622ba4ab0c15c2a3bad1ac64c4/extra/gnu-netcat/gnu-netcat-flagcount.patch"
      sha256 "63ffd690c586b164ec2f80723f5bcc46d009ffd5e0dd78bbe56fd1b770fd0788"
      type :unofficial
      resolves "https://sourceforge.net/p/netcat/bugs/51/"
    end
  end

  allow_network_access! :test

  def install
    # Regenerate configure script for arm64/Apple Silicon support.
    system "autoreconf", "--force", "--install", "--verbose"

    system "./configure", "--mandir=#{man}", "--infodir=#{info}", *std_configure_args
    system "make", "install"
    man1.install_symlink "netcat.1" => "nc.1"
  end

  test do
    output = pipe_output("#{bin}/nc google.com 80", "GET / HTTP/1.0\r\n\r\n")
    assert_equal "HTTP/1.0 200 OK", output.lines.first.chomp
  end
end
