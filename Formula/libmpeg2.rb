class Libmpeg2 < Formula
  desc "Library to decode mpeg-2 and mpeg-1 video streams"
  homepage "https://libmpeg2.sourceforge.io/"
  url "https://download.videolan.org/contrib/libmpeg2/libmpeg2-0.5.1.tar.gz"
  mirror "https://libmpeg2.sourceforge.io/files/libmpeg2-0.5.1.tar.gz"
  sha256 "dee22e893cb5fc2b2b6ebd60b88478ab8556cb3b93f9a0d7ce8f3b61851871d4"
  license "GPL-2.0-or-later"
  compatibility_version 1

  livecheck do
    url "https://libmpeg2.sourceforge.io/downloads.html"
    regex(/href=.*?libmpeg2[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  depends_on "autoconf" => :build
  depends_on "automake" => :build
  depends_on "libtool" => :build

  # On Linux, homebrew-core builds the mpeg2dec player's X11 output. The
  # library doesn't use it, and Kandelo's desktop is Wayland.

  deny_network_access!

  def install
    # Otherwise compilation fails in clang with `duplicate symbol ___sputc`
    ENV.append "CFLAGS", "-std=gnu89"

    system "autoreconf", "--force", "--install", "--verbose"
    # Build without old SDL 1.2 similar to Debian and Arch Linux
    system "./configure", "--disable-sdl", "--without-x", *std_configure_args
    system "make", "install"
    pkgshare.install "doc/sample1.c"
  end

  test do
    system ENV.cc, "-I#{include}/mpeg2dec", pkgshare/"sample1.c", "-L#{lib}", "-lmpeg2"
  end
end
