class LibdisplayInfo < Formula
  desc "EDID and DisplayID library"
  homepage "https://gitlab.freedesktop.org/emersion/libdisplay-info"
  url "https://gitlab.freedesktop.org/emersion/libdisplay-info/-/releases/0.4.0/downloads/libdisplay-info-0.4.0.tar.xz"
  sha256 "43b180baa143e2035654759d84e2b2f5ee77d5fe817c423838c7fe59c0d68459"
  license "MIT"
  compatibility_version 1

  livecheck do
    url "https://gitlab.freedesktop.org/emersion/libdisplay-info.git"
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  depends_on "hwdata" => :build
  depends_on "meson" => :build
  depends_on "ninja" => :build
  depends_on "pkgconf" => :build

  uses_from_macos "python" => :build

  deny_network_access!

  def install
    system "meson", "setup", "build", *std_meson_args
    system "meson", "compile", "-C", "build", "--verbose"
    system "meson", "install", "-C", "build"
  end

  test do
    # A display's 128-byte description: a fixed header, the maker DEL, product
    # 0x1234, EDID 1.4, a digital input, no timings, and a checksum.
    edid = [0x00, *[0xff] * 6, 0x00, 0x10, 0xac, 0x34, 0x12, *[0] * 4, 1, 30, 1, 4, 0xa5]
    edid += [0] * (38 - edid.length)
    edid += [0x01] * 16
    edid += [0, 0, 0, 0x10] + ([0] * 14) while edid.length < 126
    edid << 0
    edid << (-edid.sum & 0xff)
    (testpath/"edid").binwrite edid.pack("C*")

    (testpath/"test.c").write <<~C
      #include <libdisplay-info/info.h>
      #include <stdio.h>
      #include <stdlib.h>

      int main(void) {
        unsigned char data[128];
        FILE *file = fopen("edid", "rb");
        size_t size = fread(data, 1, sizeof(data), file);
        struct di_info *info = di_info_parse_edid(data, size);
        if (!info)
          return 1;
        char *make = di_info_get_make(info);
        puts(make ? make : "unknown");
        free(make);
        di_info_destroy(info);
        return 0;
      }
    C
    system ENV.cc, "test.c", "-o", "test", "-I#{include}", "-L#{lib}", "-ldisplay-info"
    assert_equal "Dell Inc.", shell_output("./test").chomp
  end
end
