class DesktopData < Formula
  desc "Fonts and settings of Kandelo's desktops"
  homepage "https://github.com/Automattic/kandelo"
  url "https://github.com/Automattic/kandelo/archive/refs/tags/v0.1.0.tar.gz"
  sha256 "a37dd0780a3f895aad6bdb1d1b94142d272b385507c757303616358f511ab354"
  license all_of: ["GPL-2.0-or-later", "OFL-1.1"]

  depends_on "fontconfig" => :test
  depends_on "foot"
  depends_on "sway"

  deny_network_access!

  def install
    data = share/"kandelo"
    data.install Dir["packages/registry/wayland-demo/desktops/data/{fonts,foot,sway}"]
    (data/"fonts").install "third_party/Inconsolata-Regular.ttf"

    inreplace data/"fonts/fonts.conf", "/usr/share/kandelo", opt_share/"kandelo"
    inreplace data/"sway/config" do |s|
      s.gsub! "foot --config=/usr/share/kandelo", "#{formula_opt_bin("foot")}/foot --config=#{opt_share}/kandelo"
      s.gsub! "/usr/share/backgrounds", formula_opt_prefix("sway")/"share/backgrounds"
    end
  end

  test do
    data = share/"kandelo"
    ENV["FONTCONFIG_FILE"] = data/"fonts/fonts.conf"
    assert_match "Inconsolata", shell_output("#{formula_opt_bin("fontconfig")}/fc-match monospace")
    system formula_opt_bin("foot")/"foot", "--check-config", "--config=#{data}/foot/foot.ini"
    system formula_opt_bin("foot")/"foot", "--check-config", "--config=#{data}/sway/foot.ini"

    # A test has no display, so sway draws to memory.
    ENV["WLR_BACKENDS"] = "headless"
    ENV["WLR_RENDERER"] = "pixman"
    ENV["XDG_RUNTIME_DIR"] = testpath
    system formula_opt_bin("sway")/"sway", "--validate", "--config", data/"sway/config"
  end
end
