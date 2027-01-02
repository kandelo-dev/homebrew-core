class Swaybg < Formula
  desc "Wallpaper tool for Wayland compositors"
  homepage "https://github.com/swaywm/swaybg"
  url "https://github.com/swaywm/swaybg/releases/download/v1.2.2/swaybg-1.2.2.tar.gz"
  sha256 "a6652a0060a0bea3c3318d9d03b6dddac34f6aeca01b883eef9e58281f5202a1"
  license "MIT"

  depends_on "meson" => :build
  depends_on "ninja" => :build
  depends_on "pkgconf" => :build
  depends_on "scdoc" => :build
  depends_on "wayland-protocols" => :build

  depends_on "cairo"
  depends_on "gdk-pixbuf"
  depends_on "glib"
  depends_on "wayland"

  deny_network_access!

  def install
    # Releases make every compiler warning an error.
    args = %w[
      -Dwerror=false
      -Dgdk-pixbuf=enabled
      -Dman-pages=enabled
    ]
    system "meson", "setup", "build", *args, *std_meson_args
    system "meson", "compile", "-C", "build", "--verbose"
    system "meson", "install", "-C", "build"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/swaybg --version")
    # A test has no compositor.
    ENV["XDG_RUNTIME_DIR"] = testpath
    assert_match "Unable to connect to the compositor", shell_output("#{bin}/swaybg -c '#285577' 2>&1", 1)
  end
end
