class Gawk < Formula
  desc "GNU awk utility"
  homepage "https://www.gnu.org/software/gawk/"
  url "https://ftpmirror.gnu.org/gawk/gawk-5.4.2.tar.xz"
  mirror "https://ftp.gnu.org/gnu/gawk/gawk-5.4.2.tar.xz"
  sha256 "b95e4909533b5f988c6b5e5539b3b3ddf76e7d7df02ca2e5b5b7d6f62db78e6a"
  license "GPL-3.0-or-later"
  compatibility_version 1
  head "https://git.savannah.gnu.org/git/gawk.git", branch: "master"

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "434b2c07a21a1b74331afbfb3d6463a51fb9b74f2146082a39d769ec9ddccbd1"
    sha256 wasm32_kandelo: "714c5c1ef3e6ee05c0587c5bd02c8578cc3c17df55ad641372b92570881b1cc8"
  end

  depends_on "gmp"
  depends_on "mpfr"
  depends_on "readline"

  on_macos do
    depends_on "gettext"
  end

  # Give the extensions' configure Kandelo's shared library rules; see the patch.
  patch do
    file "Patches/libtool/configure-kandelo.patch"
    directory "extension"
    type :unofficial
  end

  deny_network_access!

  def install
    system "./bootstrap.sh" if build.head?

    # case-check needs libc to fold ẞ (U+1E9E) to ß, which Sonoma lacks
    if OS.mac? && MacOS.version <= :sonoma
      inreplace "test/Makefile.in", "callparam case-check childin", "callparam childin"
    end

    unless OS.mac?
      # These tests expect another C library than musl. It folds ß to ẞ, words
      # ECHILD's message differently, and clos1way6 prints in another order.
      inreplace "test/Makefile.in" do |s|
        s.gsub! "callparam case-check childin", "callparam childin"
        s.gsub! "clos1way6 colonwarn", "colonwarn"
      end
      inreplace "test/testext.ok", "No child processes", "No child process"

      # Keep the check that sends values too big for an integer to `%g`. The
      # conversion it tests is undefined, and LLVM otherwise removes the check.
      ENV.append_to_cflags "-fno-strict-float-cast-overflow"
    end

    args = %w[
      --disable-silent-rules
      --without-libsigsegv-prefix
    ]
    system "./configure", *args, *std_configure_args

    system "make"
    if which "cmp"
      # Cannot run pma tests in Docker container due to seccomp needed for personality syscall
      check_args = ["NEED_PMA="] if OS.linux?
      system "make", "check", *check_args
    else
      opoo "Skipping `make check` due to unavailable `cmp`"
    end
    system "make", "install"

    (bin/"awk").unlink if OS.mac?
    (libexec/"gnubin").install_symlink bin/"gawk" => "awk"
    (libexec/"gnuman/man1").install_symlink man1/"gawk.1" => "awk.1"
    (libexec/"gnubin").install_symlink "../gnuman" => "man"
  end

  def caveats
    on_macos do
      <<~EOS
        GNU "awk" has been installed as "gawk".
        If you need to use it as "awk", you can add a "gnubin" directory
        to your PATH from your ~/.bashrc and/or ~/.zshrc like:

            PATH="#{opt_libexec}/gnubin:$PATH"
      EOS
    end
  end

  test do
    output = pipe_output("#{bin}/gawk '{ gsub(/Macro/, \"Home\"); print }' -", "Macrobrew")
    assert_equal "Homebrew", output.strip
  end
end
