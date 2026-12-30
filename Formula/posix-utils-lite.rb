class PosixUtilsLite < Formula
  desc "Small versions of the POSIX utilities that Kandelo has no other program for"
  homepage "https://github.com/Automattic/kandelo"
  url "https://github.com/Automattic/kandelo/archive/refs/tags/v0.1.0.tar.gz"
  sha256 "a37dd0780a3f895aad6bdb1d1b94142d272b385507c757303616358f511ab354"
  license "GPL-2.0-or-later"

  keg_only "it provides minimal stand-ins for programs that other formulae provide in full"

  deny_network_access!

  def install
    cd "packages/registry/posix-utils-lite/src" do
      system ENV.cc, "-std=c11", "-D_POSIX_C_SOURCE=200809L", "posix-utils-lite.c", "-o", "posix-utils-lite"
      libexec.install "posix-utils-lite"
    end

    # It runs the utility that it is called as.
    %w[asa cflow compress ctags cxref fuser gencat getconf iconv ldd locale pax uncompress uudecode uuencode
       what].each { |utility| bin.install_symlink libexec/"posix-utils-lite" => utility }
  end

  test do
    assert_equal "65536", shell_output("#{bin}/getconf PAGESIZE").strip
    (testpath/"file.txt").write "Hello, world!\n"
    system "#{bin}/uuencode file.txt copy.txt > file.uu"
    system bin/"uudecode", "file.uu"
    assert_equal "Hello, world!\n", (testpath/"copy.txt").read
  end
end
