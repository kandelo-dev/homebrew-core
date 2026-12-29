class Seatd < Formula
  desc "Library for sharing a seat's display and input devices"
  homepage "https://git.sr.ht/~kennylevinsen/seatd"
  url "https://git.sr.ht/~kennylevinsen/seatd/archive/0.9.3.tar.gz"
  sha256 "302564d54d8e28191fadfd734f2675ecb0c9e0615a58011b89ef15dfa4dbaa96"
  license "MIT"
  compatibility_version 1

  livecheck do
    url "https://git.sr.ht/~kennylevinsen/seatd/refs"
    regex(%r{href=.*?/archive/v?(\d+(?:\.\d+)+)\.t}i)
  end

  depends_on "meson" => :build
  depends_on "ninja" => :build
  depends_on "pkgconf" => :build

  deny_network_access!

  def install
    # The seatd server switches virtual terminals and revokes devices, which
    # it can do only on Linux and the BSDs, so this builds its library alone.
    # Kandelo has no logind. The project makes every compiler warning an error.
    args = %w[
      -Dwerror=false
      -Dserver=disabled
      -Dlibseat-logind=disabled
    ]
    system "meson", "setup", "build", *args, *std_meson_args
    system "meson", "compile", "-C", "build", "--verbose"
    system "meson", "install", "-C", "build"
  end

  def caveats
    <<~EOS
      Kandelo has no seat server. Programs open their devices themselves with:
        LIBSEAT_BACKEND=noop
    EOS
  end

  test do
    (testpath/"test.c").write <<~C
      #include <libseat.h>
      #include <stdio.h>

      static void enable(struct libseat *seat, void *data) {
        *(int *)data = 1;
      }

      static void disable(struct libseat *seat, void *data) {
        libseat_disable_seat(seat);
      }

      int main(void) {
        int enabled = 0, fd;
        struct libseat_seat_listener listener = { enable, disable };
        struct libseat *seat = libseat_open_seat(&listener, &enabled);
        if (!seat || libseat_dispatch(seat, 0) < 0)
          return 1;
        int device = libseat_open_device(seat, "/dev/null", &fd);
        printf("%s %d %d\\n", libseat_seat_name(seat), enabled, device >= 0);
        libseat_close_device(seat, device);
        return libseat_close_seat(seat);
      }
    C
    system ENV.cc, "test.c", "-o", "test", "-I#{include}", "-L#{lib}", "-lseat"
    ENV["LIBSEAT_BACKEND"] = "noop"
    assert_equal "seat0 1 1", shell_output("./test").chomp
  end
end
