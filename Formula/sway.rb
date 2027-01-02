class Sway < Formula
  desc "Tiling Wayland compositor compatible with i3"
  homepage "https://swaywm.org/"
  url "https://github.com/swaywm/sway/releases/download/1.12/sway-1.12.tar.gz"
  sha256 "a7b1becc217433c11c6284d36bcea0687b87b77b0ed26a384565292ec321f2b1"
  license "MIT"

  depends_on "meson" => :build
  depends_on "ninja" => :build
  depends_on "pkgconf" => :build
  depends_on "scdoc" => :build
  depends_on "wayland-protocols" => :build

  depends_on "cairo"
  depends_on "glib"
  depends_on "json-c"
  # wlroots is a static library, so sway links wlroots' libraries itself.
  depends_on "kandelo-gl"
  depends_on "libdisplay-info"
  depends_on "libevdev"
  depends_on "libinput"
  depends_on "libudev-zero"
  depends_on "libxkbcommon"
  depends_on "pango"
  depends_on "pcre2"
  depends_on "pixman"
  depends_on "seatd"
  # Sway runs swaybg to draw the wallpaper its configuration names.
  depends_on "swaybg"
  depends_on "wayland"
  depends_on "wlroots"

  # Give swaynag's empty event handlers the types Wayland calls; see the patch.
  patch do
    file "Patches/sway/swaynag-listener-types.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    # Keep the configuration's wallpaper path valid after an upgrade.
    inreplace "config.in", "@datadir@", opt_share

    # Releases make every compiler warning an error. The bar's tray needs
    # systemd's D-Bus library, and gdk-pixbuf is only for the tray's icons.
    args = %W[
      --sysconfdir=#{etc}
      -Dwerror=false
      -Dtray=disabled
      -Dgdk-pixbuf=disabled
      -Dman-pages=enabled
    ]
    system "meson", "setup", "build", *args, *std_meson_args
    system "meson", "compile", "-C", "build", "--verbose"
    system "meson", "install", "-C", "build"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/sway --version")
    # A test has no display, so draw to memory.
    ENV["WLR_BACKENDS"] = "headless"
    ENV["WLR_RENDERER"] = "pixman"
    ENV["XDG_RUNTIME_DIR"] = testpath
    (testpath/"config").write "exec swaymsg -t get_version > version.json && swaymsg exit\n"
    system bin/"sway", "--config", testpath/"config"
    assert_match version.to_s, (testpath/"version.json").read
  end
end
