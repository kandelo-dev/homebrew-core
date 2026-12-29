class Wlroots < Formula
  desc "Modular Wayland compositor library"
  homepage "https://gitlab.freedesktop.org/wlroots/wlroots"
  url "https://gitlab.freedesktop.org/wlroots/wlroots/-/releases/0.20.3/downloads/wlroots-0.20.3.tar.gz"
  sha256 "461111b1642392c274d09b661147ed53e71e557c096ff63c9ff1ee1831b9fb62"
  license "MIT"

  livecheck do
    url "https://gitlab.freedesktop.org/wlroots/wlroots.git"
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  depends_on "hwdata" => :build
  depends_on "meson" => :build
  depends_on "ninja" => :build
  depends_on "pkgconf" => [:build, :test]

  depends_on "kandelo-gl"
  depends_on "libdisplay-info"
  depends_on "libinput"
  depends_on "libudev-zero"
  depends_on "libxkbcommon"
  depends_on "pixman"
  depends_on "seatd"
  depends_on "wayland"
  # wlroots' headers include headers of wayland-protocols.
  depends_on "wayland-protocols"

  deny_network_access!

  def install
    # Kandelo's C library has libdrm and gbm as static libraries only, and
    # kandelo-gl finds gbm's hooks in the program, so wlroots is static too.
    args = %W[
      --default-library=static
      -Dwerror=false
      -Dbackends=drm,libinput
      -Drenderers=gles2
      -Dallocators=gbm
      -Dsession=enabled
      -Dxwayland=disabled
      -Dxcb-errors=disabled
      -Dcolor-management=disabled
      -Dlibliftoff=disabled
      -Dexamples=false
      -Dicon_directory=#{HOMEBREW_PREFIX}/share/icons
    ]
    system "meson", "setup", "build", *args, *std_meson_args
    system "meson", "compile", "-C", "build", "--verbose"
    system "meson", "install", "-C", "build"
  end

  test do
    (testpath/"test.c").write <<~C
      #include <stdio.h>
      #include <wayland-server-core.h>
      #include <wlr/backend/headless.h>
      #include <wlr/render/pixman.h>
      #include <wlr/types/wlr_output.h>

      int main(void) {
        struct wl_display *display = wl_display_create();
        struct wlr_backend *backend = wlr_headless_backend_create(wl_display_get_event_loop(display));
        struct wlr_output *output = wlr_headless_add_output(backend, 640, 480);
        struct wlr_renderer *renderer = wlr_pixman_renderer_create();
        printf("%s %dx%d %d", output->name, output->width, output->height, renderer != NULL);
        wlr_renderer_destroy(renderer);
        wlr_backend_destroy(backend);
        wl_display_destroy(display);
        return 0;
      }
    C
    flags = shell_output("pkgconf --cflags --libs wlroots-#{version.major_minor} wayland-server").chomp.split
    system ENV.cc, "-DWLR_USE_UNSTABLE", "test.c", "-o", "test", *flags
    assert_equal "HEADLESS-1 640x480 1", shell_output("./test")
  end
end
