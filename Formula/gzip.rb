class Gzip < Formula
  desc "Popular GNU data compression program"
  homepage "https://www.gnu.org/software/gzip/"
  url "https://ftpmirror.gnu.org/gzip/gzip-1.15.tar.gz"
  mirror "https://ftp.gnu.org/gnu/gzip/gzip-1.15.tar.gz"
  sha256 "545886cf57fa88a65e967fbf705903d7fcb2567c82c7342493e82e8d7b1a210b"
  license "GPL-3.0-or-later"
  compatibility_version 1

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "93363ef9d27dfba9c2b2964f6098c780c8c24a71f978045fbc509595a2ba769f"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo57: "c6048146caea6cc3891a203d0780cc93286a69467afcd8336c9de504ce92e486"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo:   "1bba83d93e40a8f7397e0a9c648b2d7e0483c525158fa09290c4b36f75ae0d21"
  end

  # Fix compile error on aarch64 Linux
  # gzip.h:120:21: error: expected ')' before '+' token
  patch do
    url "https://raw.githubusercontent.com/OpenMandrivaAssociation/gzip/5a3c8e5316bac3ac837f7aa8dc7e3a4b0ba74321/gzip-1.15-aarch64-head-macro.patch"
    sha256 "82ef5b24041eeb86511ce67cb4e60edf8fbfcce01f7a1ab28fd1e024a3050df0"
    type :unofficial
    resolves "https://lists.gnu.org/archive/html/bug-gzip/2026-09/msg00031.html"
  end

  deny_network_access!

  def install
    system "./configure", "--disable-dependency-tracking", "--prefix=#{prefix}"
    system "make", "install"
  end

  test do
    (testpath/"foo").write "test"
    system bin/"gzip", "foo"
    system bin/"gzip", "-t", "foo.gz"
    assert_equal "test", shell_output("#{bin}/gunzip -c foo")
  end
end
