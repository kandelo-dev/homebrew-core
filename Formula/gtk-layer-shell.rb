class GtkLayerShell < Formula
  desc "GTK 3 library to create desktop components using the Layer Shell protocol"
  homepage "https://github.com/wmww/gtk-layer-shell"
  url "https://github.com/wmww/gtk-layer-shell/archive/refs/tags/v0.10.1.tar.gz"
  sha256 "88c3a3e0a5300532f3d368d5df64838a87f1fb85273f22d41df0a6b8d0ec59c6"
  license all_of: ["LGPL-3.0-or-later", "MIT"]

  depends_on "gobject-introspection" => :build
  depends_on "meson" => :build
  depends_on "ninja" => :build
  depends_on "pkgconf" => [:build, :test]
  depends_on "wayland-protocols" => :build

  depends_on "glib"
  depends_on "gtk+3"
  depends_on "wayland"

  deny_network_access!

  def install
    # The Vala bindings need vala, which has no formula here.
    system "meson", "setup", "build", "-Dvapi=false", *std_meson_args
    system "meson", "compile", "-C", "build", "--verbose"
    system "meson", "install", "-C", "build"
  end

  test do
    (testpath/"test.c").write <<~C
      #include <gtk-layer-shell.h>
      #include <stdio.h>

      int main(void) {
        printf("%u.%u.%u", gtk_layer_get_major_version(),
                           gtk_layer_get_minor_version(),
                           gtk_layer_get_micro_version());
        return 0;
      }
    C
    flags = shell_output("pkgconf --cflags --libs gtk-layer-shell-0").chomp.split
    system ENV.cc, "test.c", "-o", "test", *flags
    assert_equal version.to_s, shell_output("./test")
  end
end
