class Sfwbar < Formula
  desc "Taskbar for Wayland compositors"
  homepage "https://github.com/LBCrion/sfwbar"
  url "https://github.com/LBCrion/sfwbar/archive/refs/tags/v1.0_beta17.tar.gz"
  sha256 "a4915bc7dd0873c45d0d6b01b070e39a91fd16cfadf730d6a9e48db68a8cd09e"
  license all_of: ["GPL-3.0-only", "MIT", "GPL-2.0-or-later"]

  depends_on "gettext" => :build
  depends_on "help2man" => :build
  depends_on "meson" => :build
  depends_on "ninja" => :build
  depends_on "pkgconf" => :build
  depends_on "wayland-protocols" => :build

  depends_on "cairo"
  depends_on "desktop-data"
  depends_on "foot"
  depends_on "gdk-pixbuf"
  depends_on "glib"
  depends_on "gtk+3"
  depends_on "gtk-layer-shell"
  depends_on "json-c"
  depends_on "libxkbcommon"
  depends_on "pango"
  depends_on "wayland"

  # Kandelo's panel settings, and the commands that use them.
  resource "kandelo" do
    url "https://github.com/Automattic/kandelo/archive/refs/tags/v0.1.0.tar.gz"
    sha256 "a37dd0780a3f895aad6bdb1d1b94142d272b385507c757303616358f511ab354"
  end

  # Give callbacks the types Wayland and GTK call; see the patch.
  patch do
    file "Patches/sfwbar/callback-types.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    # sfwbar casts callbacks to types with more parameters and calls them through
    # those. Kandelo's compiler makes such calls pass what the callback takes.
    ENV.append_to_cflags "-fkandelo-drop-extra-arguments" unless OS.mac?
    # The program finds its own library here.
    ENV.append "LDFLAGS", "-Wl,-rpath,#{lib}/sfwbar"

    # Kandelo has no Bluetooth or Wi-Fi services, netlink, or sound servers.
    args = %w[
      -Dalsa=disabled
      -Dbluez=disabled
      -Diwd=disabled
      -Dnm=disabled
      -Dnetwork=disabled
      -Dpulse=disabled
      -Dpipewire=disabled
      -Dxkb=enabled
      -Dbuild-docs=disabled
    ]
    system "meson", "setup", "build", *args, *std_meson_args
    system "meson", "compile", "-C", "build", "--verbose"
    system "meson", "install", "-C", "build"

    settings = share/"kandelo/sfwbar"
    data = formula_opt_prefix("desktop-data")/"share/kandelo"
    resource("kandelo").stage do
      cd "packages/registry/sfwbar/config" do
        inreplace "sfwbar.config", "/etc/xdg/sfwbar", opt_pkgshare
        inreplace "sway.config" do |s|
          s.gsub! "/usr/share/kandelo", data
          s.gsub! "/usr/bin", opt_bin
        end
        inreplace "kandelo-sfwbar" do |s|
          s.gsub! "/etc/xdg/sfwbar", opt_share/"kandelo/sfwbar"
          s.gsub! "/usr/bin", opt_bin
        end
        inreplace "kandelo-terminal" do |s|
          s.gsub! "/usr/share/kandelo", data
          s.gsub! "/etc/xdg/labwc", data/"foot"
          s.gsub! "/usr/bin", formula_opt_bin("foot")
        end
        inreplace "kandelo-terminal.desktop", "/usr/bin", opt_bin

        settings.install "sfwbar.config", "sway.config"
        chmod 0755, ["kandelo-sfwbar", "kandelo-terminal"]
        bin.install "kandelo-sfwbar", "kandelo-terminal"
        (share/"applications").install "kandelo-terminal.desktop"
      end
    end

    {
      "kandelo-sfwbar"   => "run the panel of Kandelo's desktop",
      "kandelo-terminal" => "open a terminal in Kandelo's desktop",
    }.each do |command, summary|
      system "help2man", "--no-info", "--name=#{summary}", "--output=#{command}.1", bin/command
      man1.install "#{command}.1"
    end
  end

  def caveats
    <<~EOS
      To run sway with this panel:
        sway --config #{opt_share}/kandelo/sfwbar/sway.config
    EOS
  end

  test do
    assert_match "Floating Window Bar", shell_output("#{bin}/sfwbar --help")
    assert_match "sfwbar", shell_output("#{bin}/kandelo-sfwbar --version")
    # A test has no display.
    assert_match "cannot open display", shell_output("#{bin}/sfwbar 2>&1", 1)
  end
end
