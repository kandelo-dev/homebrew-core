class Gperf < Formula
  desc "Perfect hash function generator"
  homepage "https://www.gnu.org/software/gperf/"
  url "https://ftpmirror.gnu.org/gperf/gperf-3.3.tar.gz"
  mirror "https://ftp.gnu.org/gnu/gperf/gperf-3.3.tar.gz"
  sha256 "fd87e0aba7e43ae054837afd6cd4db03a3f2693deb3619085e6ed9d8d9604ad8"
  license "GPL-3.0-or-later"
  compatibility_version 1

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "5460a6e209c71c9ca42bc96040f9aecb4e38e02003c9ab6fa6f5b5e90d05a8c2"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo57: "625ae8e362b328dd75ea2027328383001302adcd34b9b5af79c7a95831a299d7"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo:   "34c0b7dcbe1cc5db6ba90a2c2946db9f1fc657f9eb86f41cfc2477cf4c3d680d"
  end

  deny_network_access!

  def install
    system "./configure", "--prefix=#{prefix}"
    system "make", "install"
  end

  test do
    assert_match "TOTAL_KEYWORDS 3",
      pipe_output(bin/"gperf", "homebrew\nfoobar\ntest\n")
  end
end
