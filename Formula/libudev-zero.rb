class LibudevZero < Formula
  desc "Library compatible with libudev that needs no udev daemon"
  homepage "https://github.com/illiliti/libudev-zero"
  url "https://github.com/illiliti/libudev-zero/archive/refs/tags/1.0.5.tar.gz"
  sha256 "bf4372f79ddbe6b0e266a3d2994ffac7018a7edf4f87632aecb5176565d96138"
  license "ISC"
  compatibility_version 1

  depends_on "meson" => :build
  depends_on "ninja" => :build
  depends_on "pkgconf" => [:build, :test]

  deny_network_access!

  def install
    # libudev-zero names USB devices from this file if hwdata is installed.
    args = %W[
      -Dusb-ids-path=#{HOMEBREW_PREFIX}/share/hwdata/usb.ids
    ]
    system "meson", "setup", "build", *args, *std_meson_args
    system "meson", "compile", "-C", "build", "--verbose"
    system "meson", "install", "-C", "build"
  end

  test do
    (testpath/"test.c").write <<~C
      #include <libudev.h>
      #include <stdio.h>

      int main(void) {
        struct udev *udev = udev_new();
        struct udev_enumerate *devices = udev_enumerate_new(udev);
        if (!devices || udev_enumerate_add_match_subsystem(devices, "input") < 0)
          return 1;
        int result = udev_enumerate_scan_devices(devices);
        printf("%d\\n", result);
        udev_enumerate_unref(devices);
        udev_unref(udev);
        return 0;
      }
    C
    flags = shell_output("pkgconf --cflags --libs libudev").split
    system ENV.cc, "test.c", "-o", "test", *flags
    assert_equal "0", shell_output("./test").chomp
  end
end
