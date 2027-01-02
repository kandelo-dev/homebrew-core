class Autoconf < Formula
  desc "Automatic configure script builder"
  homepage "https://www.gnu.org/software/autoconf/"
  url "https://ftpmirror.gnu.org/autoconf/autoconf-2.73.tar.gz"
  mirror "https://ftp.gnu.org/gnu/autoconf/autoconf-2.73.tar.gz"
  sha256 "259ddfa3bddc799cfb81489cc0f17dfdf1bd6d1505dda53c0f45ff60d6a4f9a7"
  license all_of: [
    "GPL-3.0-or-later",
    "GPL-3.0-or-later" => { with: "Autoconf-exception-3.0" },
  ]
  compatibility_version 1

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "f6280fb7e88955dc44cdbcb4eed6ce3721c56080dc0c193de94726cff24af787"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo57: "4bf19c511121f2a53faa3dfcf32142053bf9dd8162634bdc7947c1749f553f27"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo:   "bd876602d42faae05641ff7fa33f7ed22d9dafcb209b2aa673b0992e5b9e26e4"
  end

  depends_on "m4"
  uses_from_macos "perl"

  # Recognise Kandelo in the GNU config files autoconf installs; see the
  # patch.
  patch do
    file "Patches/autoconf/config-kandelo.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    if OS.mac?
      ENV["PERL"] = "/usr/bin/perl"

      # force autoreconf to look for and use our glibtoolize
      inreplace "bin/autoreconf.in", "libtoolize", "glibtoolize"
      # also touch the man page so that it isn't rebuilt
      inreplace "man/autoreconf.1", "libtoolize", "glibtoolize"
    end

    system "./configure", "--prefix=#{prefix}", "--with-lispdir=#{elisp}"
    system "make", "install"

    rm(info/"standards.info")
  end

  test do
    cp pkgshare/"autotest/autotest.m4", "autotest.m4"
    system bin/"autoconf", "autotest.m4"

    (testpath/"configure.ac").write <<~M4
      AC_INIT([hello], [1.0])
      AC_CONFIG_SRCDIR([hello.c])
      AC_PROG_CC
      AC_OUTPUT
    M4
    (testpath/"hello.c").write "int foo(void) { return 42; }"

    system bin/"autoconf"
    system "./configure"
    assert_path_exists testpath/"config.status"
    assert_match(/\nCC=.*#{ENV.cc}/, (testpath/"config.log").read)
  end
end
