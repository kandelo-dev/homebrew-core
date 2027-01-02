class Libtool < Formula
  desc "Generic library support script"
  homepage "https://www.gnu.org/software/libtool/"
  url "https://ftpmirror.gnu.org/libtool/libtool-2.6.2.tar.xz"
  mirror "https://ftp.gnu.org/gnu/libtool/libtool-2.6.2.tar.xz"
  sha256 "2ef1067c16c97db930fd740cc9bc3d3ba9a583804ae5ac42cc3e8719e49e191e"
  license "GPL-2.0-or-later"
  revision 1
  compatibility_version 1

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "b654f5eab3b8380f8d38c65861593213508737acb32578af3e094ae62fa164f4"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo57: "2340e0073c453d6d857a8c8e9ab4426edc263357388e82e6346dc588cba81b97"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo:   "71fe959c7597ea0fed6fcc29b9608c929351170298656b1e0e741730cd0e0f56"
  end

  depends_on "autoconf" => :build
  depends_on "automake" => :build
  depends_on "m4"

  # Describe Kandelo's shared libraries; see the patch.
  patch do
    file "Patches/libtool/kandelo-shared-libraries.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    ENV["M4"] = formula_opt_bin("m4")/"m4"

    args = %w[
      --disable-silent-rules
      --enable-ltdl-install
    ]
    args << "--program-prefix=g" if OS.mac?

    # Regenerate configure from the patched libtool.m4. Automake adds its
    # config.guess and config.sub, which recognise Kandelo. Skip libtoolize,
    # which would replace libtool.m4 with an installed libtool's.
    with_env(LIBTOOLIZE: "true") do
      system "autoreconf", "--force", "--install", "--verbose"
    end
    system "./configure", *args, *std_configure_args
    system "make", "install"

    if OS.mac?
      %w[libtool libtoolize].each do |prog|
        (libexec/"gnubin").install_symlink bin/"g#{prog}" => prog
        (libexec/"gnuman/man1").install_symlink man1/"g#{prog}.1" => "#{prog}.1"
      end
      (libexec/"gnubin").install_symlink "../gnuman" => "man"
    else
      bin.install_symlink "libtool" => "glibtool"
      bin.install_symlink "libtoolize" => "glibtoolize"

      # Avoid references to the Homebrew shims directory. Kandelo's clang
      # names the linker by its full path, as macOS's does, so its libtool
      # has none.
      inreplace bin/"libtool", Superenv.shims_path, "/usr/bin" if OS.linux?
    end
  end

  def caveats
    on_macos do
      <<~EOS
        All commands have been installed with the prefix "g".
        If you need to use these commands with their normal names, you
        can add a "gnubin" directory to your PATH from your bashrc like:
          PATH="#{opt_libexec}/gnubin:$PATH"
      EOS
    end
  end

  test do
    system bin/"glibtool", "execute", File.executable?("/usr/bin/true") ? "/usr/bin/true" : "/bin/true"

    (testpath/"hello.c").write <<~C
      #include <stdio.h>
      int main() { puts("Hello, world!"); return 0; }
    C

    system bin/"glibtool", "--mode=compile", "--tag=CC",
      ENV.cc, "-c", "hello.c", "-o", "hello.o"
    system bin/"glibtool", "--mode=link", "--tag=CC",
      ENV.cc, "hello.o", "-o", "hello"
    assert_match "Hello, world!", shell_output("./hello")

    system bin/"glibtoolize", "--ltdl"
  end
end
