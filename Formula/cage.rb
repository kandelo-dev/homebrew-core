class Cage < Formula
  desc "Wayland kiosk that runs a single maximised application"
  homepage "https://www.hjdskes.nl/projects/cage/"
  url "https://github.com/cage-kiosk/cage/releases/download/v0.3.1/cage-0.3.1.tar.gz"
  sha256 "edafc173b6f56a3e1564933e272a54aaa9fe158d330e6a415d57b44ab880fe2b"
  license "MIT"

  depends_on "meson" => :build
  depends_on "ninja" => :build
  depends_on "pkgconf" => :build
  depends_on "scdoc" => :build

  # wlroots is a static library, so cage links wlroots' libraries itself.
  depends_on "kandelo-gl"
  depends_on "libdisplay-info"
  depends_on "libinput"
  depends_on "libudev-zero"
  depends_on "libxkbcommon"
  depends_on "pixman"
  depends_on "seatd"
  depends_on "wayland"
  depends_on "wlroots"

  deny_network_access!

  def install
    # Releases make every compiler warning an error.
    system "meson", "setup", "build", "-Dwerror=false", "-Dman-pages=enabled", *std_meson_args
    system "meson", "compile", "-C", "build", "--verbose"
    system "meson", "install", "-C", "build"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/cage -v")
    # A test has no display, so draw to memory.
    ENV["WLR_BACKENDS"] = "headless"
    ENV["WLR_RENDERER"] = "pixman"
    ENV["XDG_RUNTIME_DIR"] = testpath
    system bin/"cage", "--", "sh", "-c", "echo $WAYLAND_DISPLAY > display"
    assert_match "wayland-", (testpath/"display").read
  end
end
