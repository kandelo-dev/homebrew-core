class Less < Formula
  desc "Pager program similar to more"
  homepage "https://www.greenwoodsoftware.com/less/index.html"
  url "https://www.greenwoodsoftware.com/less/less-710.tar.gz"
  sha256 "d1008fb78dcae1323ddab664bcb352a61f022b1b131bd8018548e021d975ec7a"
  license "GPL-3.0-or-later"
  compatibility_version 1

  livecheck do
    url :homepage
    regex(/less[._-]v?(\d+(?:\.\d+)*).+?released.+?general use/i)
  end

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "2f04aed386d882f3c7fc038e5ebf4480a1b76a9d61547974526d35c9bf718db3"
    sha256 wasm32_kandelo: "4802f634cac591672b194dec58ad8ec82ad5d12b0cd38ad386cc8b54a1a60458"
  end

  # KANDELO-REVISIT: restore `head`, as upstream's formula has it, once groff,
  # which it builds the documentation with, is a formula here.

  depends_on "ncurses"
  depends_on "pcre2"

  deny_network_access!

  def install
    system "make", "-f", "Makefile.aut", "distfiles" if build.head?
    system "./configure", "--prefix=#{prefix}", "--with-regex=pcre2"
    system "make", "install"
  end

  test do
    (testpath/"test.txt").write "Hello, Homebrew!\n"
    assert_equal "Hello, Homebrew!\n", shell_output("#{bin}/less test.txt")
  end
end
