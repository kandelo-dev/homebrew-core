class Ncurses < Formula
  desc "Text-based UI library"
  homepage "https://invisible-island.net/ncurses/announce.html"
  url "https://invisible-mirror.net/archives/ncurses/ncurses-6.6.tar.gz"
  mirror "https://ftpmirror.gnu.org/ncurses/ncurses-6.6.tar.gz"
  mirror "http://invisible-mirror.net/archives/ncurses/ncurses-6.6.tar.gz"
  sha256 "355b4cbbed880b0381a04c46617b7656e362585d52e9cf84a67e2009b749ff11"
  license "X11-distribute-modifications-variant"
  compatibility_version 1

  livecheck do
    url "https://invisible-mirror.net/archives/ncurses/"
    regex(/href=.*?ncurses[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    rebuild 2
    manifest_sha256 "65753571a3623f4a924693a3cd64667242de13e365ed81c3c211021d7161c80d"
    sha256 wasm32_kandelo: "cde7282a5d556214dafa1c6a9895320f97a824fef0642ee67e14cf4ba2327b06"
  end

  deny_network_access!

  def install
    ENV.delete("TERMINFO")

    # KANDELO-REVISIT: GNU config doesn't recognise Kandelo yet, so neither
    # do ncurses' config.guess and config.sub. Use the copies Kandelo's
    # Automake installs, which do; drop this once ncurses' release ships
    # GNU config files that recognise Kandelo.
    cp Dir["/usr/share/automake-*/config.{guess,sub}"], "."

    # Kandelo links programs statically: it has no shared libraries.
    args = %W[
      --enable-pc-files
      --with-pkg-config-libdir=#{lib}/pkgconfig
      --enable-sigwinch
      --enable-symlinks
      --enable-widec
      --without-shared
      --with-gpm=no
      --without-ada
      --with-terminfo-dirs=#{share}/terminfo:/etc/terminfo:/lib/terminfo:/usr/share/terminfo
    ]

    system "./configure", *args, *std_configure_args
    system "make", "install"
    make_libncurses_symlinks

    # Avoid hardcoding Cellar paths in client software.
    inreplace bin/"ncursesw6-config", prefix, opt_prefix
    pkgshare.install "test"
    (pkgshare/"test").install "install-sh", "config.sub", "config.guess"
  end

  def make_libncurses_symlinks
    major = version.major.to_s

    %w[form menu ncurses panel ncurses++].each do |name|
      lib.install_symlink "lib#{name}w.a" => "lib#{name}.a"
      lib.install_symlink "lib#{name}w_g.a" => "lib#{name}_g.a"
    end

    lib.install_symlink "libncurses.a" => "libcurses.a"

    (lib/"pkgconfig").install_symlink "ncursesw.pc" => "ncurses.pc"
    (lib/"pkgconfig").install_symlink "formw.pc" => "form.pc"
    (lib/"pkgconfig").install_symlink "menuw.pc" => "menu.pc"
    (lib/"pkgconfig").install_symlink "panelw.pc" => "panel.pc"

    bin.install_symlink "ncursesw#{major}-config" => "ncurses#{major}-config"

    include.install_symlink "ncursesw" => "ncurses"
    include.install_symlink [
      "ncursesw/curses.h", "ncursesw/form.h", "ncursesw/ncurses.h",
      "ncursesw/panel.h", "ncursesw/term.h", "ncursesw/termcap.h"
    ]
  end

  test do
    refute_match prefix.to_s, shell_output("#{bin}/ncursesw6-config --prefix")
    refute_match share.to_s, shell_output("#{bin}/ncursesw6-config --terminfo-dirs")

    ENV["TERM"] = "xterm"

    system pkgshare/"test/configure", "--prefix=#{testpath}",
                                      "--with-curses-dir=#{prefix}"
    system "make", "install"
    system testpath/"bin/ncurses-examples"
  end
end
