class Libidn < Formula
  desc "International domain name library"
  homepage "https://www.gnu.org/software/libidn/"
  url "https://ftpmirror.gnu.org/libidn/libidn-1.44.tar.gz"
  mirror "https://ftp.gnu.org/gnu/libidn/libidn-1.44.tar.gz"
  sha256 "499608bab3a65650a0ea52888c13a8deebe3f71408e319acd9ec52e02eb13959"
  license any_of: ["GPL-2.0-or-later", "LGPL-3.0-or-later"]
  compatibility_version 1

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "6f6f1f32f5ea2f2b1d8c9c87d50d2c67b0d4609b26080489f9d0ba0e4d477fd0"
    sha256 wasm32_kandelo: "7d1697e4ab865a55ef59cdce4d9bd6ee1a43b3a5d647051618090ccf38d5ff43"
  end

  depends_on "pkgconf" => :build

  # Give libidn's configure Kandelo's shared library rules; see the patch.
  patch do
    file "Patches/libtool/configure-kandelo.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    system "./configure", "--disable-csharp",
                          "--with-lispdir=#{elisp}",
                          *std_configure_args
    system "make", "install"
  end

  test do
    ENV["CHARSET"] = "UTF-8"
    system bin/"idn", "räksmörgås.se", "blåbærgrød.no"
  end
end
