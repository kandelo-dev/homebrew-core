class Findutils < Formula
  desc "Collection of GNU find, xargs, and locate"
  homepage "https://www.gnu.org/software/findutils/"
  url "https://ftpmirror.gnu.org/findutils/findutils-4.11.0.tar.xz"
  mirror "https://ftp.gnu.org/gnu/findutils/findutils-4.11.0.tar.xz"
  sha256 "bfd19cb06cc71f3352d567e90284d8cdac02ac89774bbeadf0b533b0c11432fd"
  license "GPL-3.0-or-later"

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "46e839429ac2e47e2700118ac4d446719c5f8f22cbaafb41f72f38a6da57657a"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo57: "441c50a75c7625d73c7bc42bbc81163336202f3fba4f0d77f99c5634d084ebc3"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo:   "927023c3f228ad21eb38257ac5c71f07c45c632940be0e663f1185b65ca73634"
  end

  # Let gnulib find musl's locale names on Kandelo; see the patch.
  patch do
    file "Patches/findutils/getlocalename_l-unsafe.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    args = %W[
      --disable-nls
      --localstatedir=#{var}/locate
      --with-packager=Homebrew
      --with-packager-bug-reports=#{tap.issues_url}
    ]
    args << "--program-prefix=g" if OS.mac?

    system "./configure", *args, *std_configure_args
    system "make", "install"

    if OS.mac?
      [[prefix, bin], [share, man/"*"]].each do |base, path|
        Dir[path/"g*"].each do |p|
          f = Pathname.new(p)
          gnupath = "gnu" + f.relative_path_from(base).dirname
          (libexec/gnupath).install_symlink f => f.basename.sub(/^g/, "")
        end
      end
    end

    (libexec/"gnubin").install_symlink "../gnuman" => "man"
    (var/"locate").mkpath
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
    touch "HOMEBREW"
    if OS.mac?
      assert_match "HOMEBREW", shell_output("#{bin}/gfind .")
      assert_match "HOMEBREW", shell_output("#{opt_libexec}/gnubin/find .")
    else
      assert_match "HOMEBREW", shell_output("#{bin}/find .")
    end
  end
end
