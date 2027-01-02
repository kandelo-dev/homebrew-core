class Libxdmcp < Formula
  desc "X.Org: X Display Manager Control Protocol library"
  homepage "https://www.x.org/"
  url "https://xorg.freedesktop.org/archive/individual/lib/libXdmcp-1.1.5.tar.xz"
  sha256 "d8a5222828c3adab70adf69a5583f1d32eb5ece04304f7f8392b6a353aa2228c"
  license "MIT"
  compatibility_version 1

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "4e2c23430e41c575f452efe401176596ed79efc2a67f3b752bb8c41288567e05"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo57: "451eb1c3c33a72ebea66c0b5f8d0870156debdcc9d9d7bc813f3df498b1dfa12"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo:   "c0c4146c893ae91d3b64de3aab7037374df204e5f04e7950fefd4560d9babbd8"
  end

  depends_on "pkgconf" => :build
  depends_on "xorgproto"

  # Give libXdmcp's configure Kandelo's shared library rules; see the patch.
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
      --enable-docs=no
    ]

    system "./configure", *args, *std_configure_args
    system "make"
    system "make", "install"
  end

  test do
    (testpath/"test.c").write <<~C
      #include "X11/Xdmcp.h"

      int main(int argc, char* argv[]) {
        xdmOpCode code;
        return 0;
      }
    C
    system ENV.cc, "test.c"
    assert_equal 0, $CHILD_STATUS.exitstatus
  end
end
