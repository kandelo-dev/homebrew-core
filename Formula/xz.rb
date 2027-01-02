class Xz < Formula
  desc "General-purpose data compression with high compression ratio"
  homepage "https://tukaani.org/xz/"
  url "https://github.com/tukaani-project/xz/releases/download/v5.8.5/xz-5.8.5.tar.gz"
  mirror "https://downloads.sourceforge.net/project/lzmautils/xz-5.8.5.tar.gz"
  # KANDELO-REVISIT: restore upstream's HTTP mirror,
  # http://downloads.sourceforge.net/project/lzmautils/xz-5.8.5.tar.gz, once
  # curl is a formula here. `brew audit --new` skips the HTTPS check only for
  # curl's dependencies, and this tap has no curl yet.
  sha256 "7393bd41ebac79c9817547f27b599a55db5574978f5902453f5a9e6665fec789"
  license all_of: [
    "0BSD",
    "GPL-2.0-or-later",
  ]
  revision 1
  version_scheme 1
  compatibility_version 1

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "ebc0401edbbbfb41935afbb9b01173b6cfd012c5464fd8a8fbdcad0e825f5c30"
    sha256 wasm32_kandelo57: "ad9979e7398fa6cefe978bbe6955e522d64373214bda895d4b0e2d909c3f06b9"
    sha256 wasm32_kandelo:   "d96c82357fd712f63e9221368cd20fe3e1206203f32c4f01e625796cce9d4bbd"
  end

  # Give xz's configure Kandelo's shared library rules; see the patch.
  patch do
    file "Patches/libtool/configure-kandelo.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    system "./configure", "--disable-silent-rules", "--disable-nls", *std_configure_args
    system "make", "check"
    system "make", "install"
  end

  test do
    path = testpath/"data.txt"
    original_contents = "." * 1000
    path.write original_contents

    # compress: data.txt -> data.txt.xz
    system bin/"xz", path
    refute_path_exists path

    # decompress: data.txt.xz -> data.txt
    system bin/"xz", "-d", "#{path}.xz"
    assert_equal original_contents, path.read
  end
end
