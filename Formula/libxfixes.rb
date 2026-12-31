class Libxfixes < Formula
  desc "X.Org: Header files for the XFIXES extension"
  homepage "https://www.x.org/"
  url "https://xorg.freedesktop.org/archive/individual/lib/libXfixes-6.0.2.tar.xz"
  sha256 "39f115d72d9c5f8111e4684164d3d68cc1fd21f9b27ff2401b08fddfc0f409ba"
  license "MIT"
  compatibility_version 1

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "426b51e0f9533735fe05f4a6e4ccd1c79bd90af7e74a1b758406cbbe67d8bc34"
    sha256 wasm32_kandelo: "4563d5b509e63d83d5501f7cd2899e58a4cb0e3aba125142d622b48183a2ab4e"
  end

  depends_on "pkgconf" => :build
  depends_on "libx11"
  depends_on "xorgproto"

  # Give libXfixes's configure Kandelo's shared library rules; see the patch.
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
      #include "X11/extensions/Xfixes.h"

      int main(int argc, char* argv[]) {
        XFixesSelectionNotifyEvent event;
        return 0;
      }
    C
    system ENV.cc, "test.c"
    assert_equal 0, $CHILD_STATUS.exitstatus
  end
end
