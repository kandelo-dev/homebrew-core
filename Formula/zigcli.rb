class Zigcli < Formula
  desc "Command-line tools written in Zig: tree and loc"
  homepage "https://github.com/jiacai2050/zigcli"
  # KANDELO-REVISIT: use the 0.7.0 release once it is out. The last release,
  # 0.6.3, is for Zig 0.16, and the zig formula here is 0.17.
  url "https://github.com/jiacai2050/zigcli/archive/ae972e756c378310b1e737621998d0e7041b7e6e.tar.gz"
  version "0.7.0-dev.20261009"
  sha256 "fe1ffbb5900c6d17d6ac94e49d2030e6f8212939f32f2de410d32d93c38c95ba"
  license "MIT"
  compatibility_version 1

  livecheck do
    url "https://github.com/jiacai2050/zigcli.git"
  end

  depends_on "zig" => :build

  deny_network_access!

  def install
    # Install only these: util-linux has hexdump, coreutils has timeout, and
    # most of the others are for macOS and Linux.
    args = %W[
      -Dversion=#{version}
      -Dgit_commit=ae972e756c378310b1e737621998d0e7041b7e6e
      -Dbuild_date=2026-10-09
    ]
    system "zig", "build", "install-tree", "install-loc", *args, *std_zig_args(release_mode: :safe)
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/tree --version")

    (testpath/"source/lib").mkpath
    (testpath/"source/main.c").write <<~C
      /* Prints nothing. */
      int main(void) { return 0; }
    C
    (testpath/"source/lib/util.c").write "int one = 1;\n"
    assert_match "1 directories, 2 files", shell_output("#{bin}/tree source")
    assert_match(/\bC\b.*\b2\b/, shell_output("#{bin}/loc source"))
  end
end
