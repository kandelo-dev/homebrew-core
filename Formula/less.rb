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
