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
    manifest_sha256 "8388fd3f3935311b58329f5e10d32618e57e12307bbf3772ff0acfaf183ff71a"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo: "cd3cfc6e271e6db57749d77d24f075d91e4dccf6dd4d8c9e842f62a9b5d3c866"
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
