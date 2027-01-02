class Gdbm < Formula
  desc "GNU database manager"
  homepage "https://www.gnu.org.ua/software/gdbm/"
  url "https://ftpmirror.gnu.org/gdbm/gdbm-1.26.tar.gz"
  mirror "https://ftp.gnu.org/gnu/gdbm/gdbm-1.26.tar.gz"
  mirror "http://ftp.gnu.org/gnu/gdbm/gdbm-1.26.tar.gz"
  sha256 "6a24504a14de4a744103dcb936be976df6fbe88ccff26065e54c1c47946f4a5e"
  license "GPL-3.0-or-later"
  revision 1
  compatibility_version 1

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "88e5ddd7e22d73b28b1d90aaf80db71ecaae8829cb76c853c3706a94c04b9ab4"
    sha256 wasm32_kandelo57: "cd89bcfbc37652ce8e1a44f1a6c32e7b8e4b64fead2c4b94231ba857672dbdfc"
    sha256 wasm32_kandelo:   "7ff4fdedaadf658222cdee398874855cd6902e53b4d73e35449541dd8b0282af"
  end

  # Give gdbm's configure Kandelo's shared library rules; see the patch.
  patch do
    file "Patches/libtool/configure-kandelo.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    # --enable-libgdbm-compat for dbm.h / gdbm-ndbm.h compatibility:
    #   https://www.gnu.org.ua/software/gdbm/manual/html_chapter/gdbm_19.html
    # Use --without-readline because readline detection is broken in 1.13
    # https://github.com/Homebrew/homebrew-core/pull/10903
    args = %w[
      --disable-silent-rules
      --enable-libgdbm-compat
      --without-readline
    ]

    system "./configure", *args, *std_configure_args
    system "make", "install"

    # Avoid conflicting with macOS SDK's ndbm.h.  Renaming to gdbm-ndbm.h
    # matches Debian's convention for gdbm's ndbm.h (libgdbm-compat-dev).
    mv include/"ndbm.h", include/"gdbm-ndbm.h"
  end

  test do
    pipe_output("#{bin}/gdbmtool --norc --newdb test", "store 1 2\nquit\n")
    assert_path_exists testpath/"test"
    assert_match "2", pipe_output("#{bin}/gdbmtool --norc test", "fetch 1\nquit\n")
  end
end
