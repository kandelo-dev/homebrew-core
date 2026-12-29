class Mtdev < Formula
  desc "Library that converts multitouch events to one protocol"
  homepage "https://bitmath.org/code/mtdev/"
  url "https://bitmath.org/code/mtdev/mtdev-1.1.7.tar.bz2"
  sha256 "a107adad2101fecac54ac7f9f0e0a0dd155d954193da55c2340c97f2ff1d814e"
  license "MIT"
  compatibility_version 1

  livecheck do
    url :homepage
    regex(/href=.*?mtdev[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  # Give mtdev's configure Kandelo's shared library rules; see the patch.
  patch do
    file "Patches/libtool/configure-kandelo.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    system "./configure", "--disable-silent-rules", *std_configure_args
    system "make", "install"
  end

  test do
    (testpath/"test.c").write <<~C
      #include <mtdev.h>
      #include <mtdev-plumbing.h>
      #include <stdio.h>

      int main(void) {
        struct mtdev *dev = mtdev_new();
        struct input_event in = { .type = EV_SYN, .code = SYN_REPORT }, out;
        if (!dev || mtdev_init(dev) < 0)
          return 1;
        mtdev_set_mt_event(dev, ABS_MT_POSITION_X, 1);
        printf("%d %d\\n", mtdev_has_mt_event(dev, ABS_MT_POSITION_X),
               mtdev_has_mt_event(dev, ABS_MT_PRESSURE));
        mtdev_close_delete(dev);
        return 0;
      }
    C
    system ENV.cc, "test.c", "-o", "test", "-I#{include}", "-L#{lib}", "-lmtdev"
    assert_equal "1 0", shell_output("./test").chomp
  end
end
