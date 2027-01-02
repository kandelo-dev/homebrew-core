class Libinput < Formula
  desc "Library that handles input devices for display servers"
  homepage "https://www.freedesktop.org/wiki/Software/libinput/"
  url "https://gitlab.freedesktop.org/libinput/libinput/-/archive/1.33.1/libinput-1.33.1.tar.bz2"
  sha256 "3e76b6840a74ad2392cf03bfa16ca21209ed555e1c50c7bc193821c9c209053b"
  license "MIT"
  compatibility_version 1

  # Versions with a 90+ patch are release candidates.
  livecheck do
    url :stable
    regex(/^v?(\d+\.\d+\.(?:\d|[1-8]\d+))$/i)
  end

  depends_on "meson" => :build
  depends_on "ninja" => :build
  depends_on "pkgconf" => :build

  depends_on "libevdev"
  depends_on "libudev-zero"
  depends_on "mtdev"

  uses_from_macos "python"

  # Use the input header libinput bundles; see the patch.
  patch do
    file "Patches/libinput/linux-input-headers.patch"
    type :unofficial
  end

  # Load the device quirks although Kandelo has no DMI; see the patch.
  patch do
    file "Patches/libinput/quirks-without-dmi.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    # libwacom describes graphics tablets, which Kandelo doesn't have. Lua
    # plugins work around faults of particular devices, and debug-gui would
    # make every compositor depend on GTK.
    args = %W[
      --sysconfdir=#{etc}
      -Ddebug-gui=false
      -Dlibwacom=false
      -Dlua-plugins=disabled
      -Dtests=false
    ]
    system "meson", "setup", "build", *args, *std_meson_args
    system "meson", "compile", "-C", "build", "--verbose"
    system "meson", "install", "-C", "build"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/libinput --version")
    # This reads every quirk, as libinput does when it starts.
    system bin/"libinput", "quirks", "validate"
  end
end
