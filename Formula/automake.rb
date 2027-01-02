class Automake < Formula
  desc "Tool for generating GNU Standards-compliant Makefiles"
  homepage "https://www.gnu.org/software/automake/"
  url "https://ftpmirror.gnu.org/automake/automake-1.20.tar.xz"
  mirror "https://ftp.gnu.org/gnu/automake/automake-1.20.tar.xz"
  sha256 "f6f34dad4cbe395715762b0710f7c511e39bd5cf777e6b95818ccbecf7714248"
  license "GPL-3.0-or-later"
  compatibility_version 1

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "8aaeb6becb836e9e121dd83e695fb5dc2abcd3d33be9c8c790fa63ea4054a211"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo57: "a3c3e637df13f481dcd74d850283c17e71a93bbe949cf649fbad269140ed3ca3"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo:   "cba04a760a90baac6168cd694b6f1516a2b671ad03bde57af192e9d9910f7a48"
  end

  depends_on "autoconf"

  # Recognise Kandelo in the GNU config files automake uses and installs;
  # see the patch.
  patch do
    file "Patches/automake/config-kandelo.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    # Use a versioned perl so the shebang is relocated to `@@HOMEBREW_PERL@@`
    # like on Linux, and match Linux's configure shell, for an `:all` bottle.
    ENV["PERL"] = "/usr/bin/perl#{MacOS.preferred_perl_version}" if OS.mac?
    ENV["CONFIG_SHELL"] = "/bin/bash"

    # We specify `HOMEBREW_PREFIX` so that aclocal is compiled with the
    # correct system value for acdir (`HOMEBREW_PREFIX/share/aclocal`)
    # We also patch `configure` so that the normal installation prefix
    # is used when we call `make install`
    inreplace "configure", "${datadir}", "${datarootdir}"
    system "./configure", "--sysconfdir=#{etc}",
                          "--localstatedir=#{var}",
                          "--datarootdir=#{share}",
                          "--datadir=#{HOMEBREW_PREFIX}/share",
                          *std_configure_args
    system "make", "install"

    # Use dirlist to add common search dirs for aclocal
    (share/"aclocal/dirlist").write <<~EOS
      /usr/share/aclocal
    EOS
  end

  test do
    # Check that the compiled system value for acdir does not use automake's versioned path
    assert_equal "#{HOMEBREW_PREFIX}/share/aclocal", shell_output("#{bin}/aclocal --print-ac-dir").chomp

    (testpath/"test.c").write <<~C
      int main() { return 0; }
    C
    (testpath/"configure.ac").write <<~M4
      AC_INIT(test, 1.0)
      AM_INIT_AUTOMAKE
      AC_PROG_CC
      AC_CONFIG_FILES(Makefile)
      AC_OUTPUT
    M4
    (testpath/"Makefile.am").write <<~MAKE
      bin_PROGRAMS = test
      test_SOURCES = test.c
    MAKE
    system bin/"aclocal"
    system bin/"automake", "--add-missing", "--foreign"
    system "autoconf"
    system "./configure"
    system "make"
    system "./test"
  end
end
