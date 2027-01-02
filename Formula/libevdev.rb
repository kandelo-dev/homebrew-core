class Libevdev < Formula
  desc "Wrapper library for evdev devices"
  homepage "https://www.freedesktop.org/wiki/Software/libevdev/"
  url "https://www.freedesktop.org/software/libevdev/libevdev-1.14.0.tar.xz"
  sha256 "5a0966c7110648665983848bad696c7acba614a2160d2865d535397101007332"
  license "MIT"
  compatibility_version 1

  # homebrew-core limits this to Linux, whose evdev interface it wraps. Kandelo
  # has the same interface.
  depends_on "pkgconf" => :build
  depends_on "python@3.15" => :build

  # Give libevdev's configure Kandelo's shared library rules; see the patch.
  patch do
    file "Patches/libtool/configure-kandelo.patch"
    type :unofficial
  end

  # Use the input headers libevdev bundles; see the patch.
  patch do
    file "Patches/libevdev/linux-input-headers.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    system "./configure", "--disable-silent-rules", *std_configure_args
    system "make", "install"
  end

  test do
    # homebrew-core's test expects the error Linux gives for a file that isn't
    # an input device. Kandelo's is another, so this describes a device itself.
    (testpath/"test.c").write <<~C
      #include <stdio.h>
      #include <libevdev/libevdev.h>

      int main(void) {
        struct libevdev *dev = libevdev_new();
        libevdev_enable_event_type(dev, EV_KEY);
        libevdev_enable_event_code(dev, EV_KEY, KEY_A, NULL);
        printf("%s %d %d\\n", libevdev_event_code_get_name(EV_KEY, KEY_A),
               libevdev_has_event_code(dev, EV_KEY, KEY_A),
               libevdev_has_event_code(dev, EV_KEY, KEY_B));
        libevdev_free(dev);
        return 0;
      }
    C
    system ENV.cc, testpath/"test.c", "-I#{include}/libevdev-1.0", "-L#{lib}", "-levdev", "-o", "test"
    assert_equal "KEY_A 1 0", shell_output(testpath/"test").chomp
  end
end
