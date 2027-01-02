class GnuWhich < Formula
  desc "GNU implementation of which utility"
  # Previous homepage is dead. Have linked to the GNU Projects page for now.
  homepage "https://savannah.gnu.org/projects/which/"
  url "https://ftpmirror.gnu.org/which/which-2.26.tar.gz"
  mirror "https://ftp.gnu.org/gnu/which/which-2.26.tar.gz"
  sha256 "758dc7d6fb44b9a2812a2884cacc6d19227dd3258d165357381a752cfa94f4b2"
  license "GPL-3.0-or-later"
  compatibility_version 1

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "f051ae33e67a91300f1c23c692a2145036a74bed69464c7ba33b8f320456dcef"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo57: "4c4f4801f1b17092d445385aa930fc3758244e304cb3e4898357bd8e75639f73"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo:   "a02e5562569275ed49568af07fd3bd2c5436e29ed1e5c547fb4a8a6705804ee7"
  end

  deny_network_access!

  def install
    ENV.append "CFLAGS", "-std=gnu17" if DevelopmentTools.clang_build_version >= 1700

    args = %W[
      --prefix=#{prefix}
      --disable-dependency-tracking
    ]

    args << "--program-prefix=g" if OS.mac?
    system "./configure", *args
    system "make", "install"

    if OS.mac?
      (libexec/"gnubin").install_symlink bin/"gwhich" => "which"
      (libexec/"gnuman/man1").install_symlink man1/"gwhich.1" => "which.1"
      (libexec/"gnubin").install_symlink "../gnuman" => "man"
    end
  end

  def caveats
    on_macos do
      <<~EOS
        GNU "which" has been installed as "gwhich".
        If you need to use it as "which", you can add a "gnubin" directory
        to your PATH from your bashrc like:

            PATH="#{opt_libexec}/gnubin:$PATH"
      EOS
    end
  end

  test do
    if OS.mac?
      system bin/"gwhich", "gcc"
      system opt_libexec/"gnubin/which", "gcc"
    else
      system bin/"which", "gcc"
    end
  end
end
