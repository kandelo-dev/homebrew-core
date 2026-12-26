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
    manifest_sha256 "495485ae903db72bfda33c058231ff94020cd652506609c58ebf06a1618dd2e3"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo: "b8c975ca5c3e618409459f4bf918787cba41e6963aae03818afbe217b1cc1b62"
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
