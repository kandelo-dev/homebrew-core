class Xorgproto < Formula
  desc "X.Org: Protocol Headers"
  homepage "https://www.x.org/"
  url "https://xorg.freedesktop.org/archive/individual/proto/xorgproto-2026.2.tar.gz"
  sha256 "0e015dd622e1e06fc6dade914623a4ab3438e2010d7462ac9b920b0b07de1ac1"
  license "MIT"
  compatibility_version 1

  livecheck do
    url :stable
    regex(/href=.*?xorgproto[._-]v?(\d+\.\d+(?:\.([0-8]\d*?)?\d(?:\.\d+)*)?)\.t/i)
  end

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "b8151a3c058f2d585c8761ab0b145dc342bbba472d5f349572542bb48e050e22"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo57: "92609863a6febb610fde4a9dcf9f19d1771d239e17217932c455667337de9be2"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo56: "3bf4d467487cdf454594da9c26c3b0e9299a7b6372c5348eb03eaa6e1b497113"
  end

  depends_on "pkgconf" => [:build, :test]
  depends_on "util-macros" => :build

  deny_network_access!

  def install
    args = %W[
      --sysconfdir=#{etc}
      --localstatedir=#{var}
      --disable-silent-rules
    ]

    system "./configure", *args, *std_configure_args
    system "make", "install"
  end

  test do
    assert_equal "-I#{include}", shell_output("pkg-config --cflags xproto").chomp
    assert_equal "-I#{include}/X11/dri", shell_output("pkg-config --cflags xf86driproto").chomp
  end
end
