class Links < Formula
  desc "Lynx-like WWW browser that supports tables, menus, etc."
  homepage "https://links.twibright.com/"
  url "https://links.twibright.com/download/links-2.30.tar.bz2"
  sha256 "c4631c6b5a11527cdc3cb7872fc23b7f2b25c2b021d596be410dadb40315f166"
  license "GPL-2.0-or-later" => { with: "cryptsetup-OpenSSL-exception" }

  livecheck do
    url "https://links.twibright.com/download.php"
    regex(/Current version is v?(\d+(?:\.\d+)+)\. /i)
  end

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "9de04b7dd2e76b37438d01fa2c8136ca5c09593cc1e412a2c40eaaa13aed85ca"
    sha256 wasm32_kandelo: "11284d6d5b1688c52fec508e2e4d964fa6e966d896dcc56f598b8217baeaae8b"
  end

  depends_on "pkgconf" => :build
  depends_on "openssl@4"

  uses_from_macos "bzip2"

  on_linux do
    depends_on "zlib-ng-compat"
  end

  allow_network_access! :test

  def install
    openssl_prefix = dep("openssl").opt_prefix
    system "./configure", "--mandir=#{man}",
                          "--with-ssl=#{openssl_prefix}",
                          "--without-lzma",
                          *std_configure_args
    system "make", "install"
    doc.install Dir["doc/*"]
  end

  test do
    system bin/"links", "-dump", "https://duckduckgo.com"
  end
end
