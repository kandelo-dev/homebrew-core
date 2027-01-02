class Lzip < Formula
  desc "LZMA-based compression program similar to gzip or bzip2"
  homepage "https://www.nongnu.org/lzip/"
  url "https://download.savannah.nongnu.org/releases/lzip/lzip-1.26.tar.gz"
  mirror "https://download-mirror.savannah.gnu.org/releases/lzip/lzip-1.26.tar.gz"
  sha256 "641cf30961525cbe3b340cc883436c8854e9f5032f459f444de4782b621e6572"
  license "GPL-2.0-or-later"
  compatibility_version 1

  livecheck do
    url "https://download.savannah.gnu.org/releases/lzip/"
    regex(/href=.*?lzip[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "3855a085a998df0697c95de79f5308dce4be7bc06ab11277d2cc1cfd930baaf8"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo57: "8504b1cae03810cb20e9d53b9d0709840766f8d33b699b15c235cf8accdd743e"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo:   "10a887091fce2e82457e796d4169fc8ed26174a34d63f5e5f7a0891ff92a2449"
  end

  deny_network_access!

  def install
    system "./configure", "--prefix=#{prefix}",
                          "CXX=#{ENV.cxx}",
                          "CXXFLAGS=#{ENV.cflags}"
    system "make", "check"
    ENV.deparallelize
    system "make", "install"
  end

  test do
    path = testpath/"data.txt"
    original_contents = "." * 1000
    path.write original_contents

    # compress: data.txt -> data.txt.lz
    system bin/"lzip", path
    refute_path_exists path

    # decompress: data.txt.lz -> data.txt
    system bin/"lzip", "-d", "#{path}.lz"
    assert_equal original_contents, path.read
  end
end
