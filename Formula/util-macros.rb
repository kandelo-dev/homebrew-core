class UtilMacros < Formula
  desc "X.Org: Set of autoconf macros used to build other xorg packages"
  homepage "https://www.x.org/"
  url "https://xorg.freedesktop.org/archive/individual/util/util-macros-1.20.2.tar.xz"
  sha256 "9ac269eba24f672d7d7b3574e4be5f333d13f04a7712303b1821b2a51ac82e8e"
  license "MIT"
  compatibility_version 1

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "419c4a18b1f8c9276891f4686e8a10cda0926a97f65c01c8e42ee389af6355db"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo: "f021bb18889fd6c7808c45a93a9a3419bc3c74ee89d042376efc1d7c333be9f8"
  end

  depends_on "pkgconf" => :test

  deny_network_access!

  def install
    args = %W[
      --disable-silent-rules
      --sysconfdir=#{etc}
      --localstatedir=#{var}
    ]

    system "./configure", *args, *std_configure_args
    system "make", "install"
  end

  test do
    assert_equal version.to_s, shell_output("pkgconf --modversion xorg-macros").chomp
  end
end
