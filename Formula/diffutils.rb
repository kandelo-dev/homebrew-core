class Diffutils < Formula
  desc "File comparison utilities"
  homepage "https://www.gnu.org/software/diffutils/"
  url "https://ftpmirror.gnu.org/diffutils/diffutils-3.12.tar.xz"
  mirror "https://ftp.gnu.org/gnu/diffutils/diffutils-3.12.tar.xz"
  sha256 "7c8b7f9fc8609141fdea9cece85249d308624391ff61dedaf528fcb337727dfd"
  license "GPL-3.0-or-later"
  compatibility_version 1

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "d42c207572bb3954726cd16134a8aab2ac92257c65be5f31556920be17b56115"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo57: "02d614e0226a982d67b002b292bd72ae2ac7d3da6bf43b8a537265e56a323198"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo:   "3caa014c95b699ff4a42398accf2cab32d503d5549044a0a23cdfc94f15ae4a8"
  end

  deny_network_access!

  def install
    system "./configure", "--disable-dependency-tracking", "--prefix=#{prefix}"
    system "make", "install"
  end

  test do
    (testpath/"a").write "foo"
    (testpath/"b").write "foo"
    system bin/"diff", "a", "b"
  end
end
