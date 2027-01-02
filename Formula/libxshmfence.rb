class Libxshmfence < Formula
  desc "X.Org: Shared memory 'SyncFence' synchronization primitive"
  homepage "https://www.x.org/"
  url "https://xorg.freedesktop.org/archive/individual/lib/libxshmfence-1.3.3.tar.xz"
  sha256 "d4a4df096aba96fea02c029ee3a44e11a47eb7f7213c1a729be83e85ec3fde10"
  license "MIT"
  compatibility_version 1

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "a74cf2b445b833735fb8323bbed0295e456dae10cd6326ee1e81783c926fd753"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo57: "6aa6a7e5fcbcf6dd537730208d919469e12ac393b0ddeafd84ac9873cbe7f42f"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo:   "8a302025887bd51a95e0baaa91ef4d54d7ad3620030851a048f4da1a10324d9e"
  end

  depends_on "pkgconf" => :build
  depends_on "xorgproto" => [:build, :test]

  # Give libxshmfence's configure Kandelo's shared library rules; see the patch.
  patch do
    file "Patches/libtool/configure-kandelo.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    args = %W[
      --sysconfdir=#{etc}
      --localstatedir=#{var}
      --disable-silent-rules
    ]

    system "./configure", *args, *std_configure_args
    system "make"
    system "make", "install"
  end

  test do
    (testpath/"test.c").write <<~C
      #include "X11/xshmfence.h"

      int main(int argc, char* argv[]) {
        struct xshmfence *fence;
        return 0;
      }
    C
    system ENV.cc, "test.c"
  end
end
