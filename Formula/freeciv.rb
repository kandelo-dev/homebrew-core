class Freeciv < Formula
  desc "Free and Open Source empire-building strategy game"
  homepage "https://freeciv.org/"
  license "GPL-2.0-or-later"
  head "https://github.com/freeciv/freeciv.git", branch: "main"

  stable do
    url "https://downloads.sourceforge.net/project/freeciv/Freeciv%203.2/3.2.7/freeciv-3.2.7.tar.xz"
    sha256 "2720076d50f29db42cdc5e510e7c098f7793f7c0ac410fdf390a52bc57507917"

    # Backport support for Lua 5.5
    patch do
      url "https://github.com/freeciv/freeciv/commit/b427d038fab6c96983cef54cf618a4b07bd1a62f.patch?full_index=1"
      sha256 "4a0665180ff33e733809ec1185d484e6cc1dfed38ef7acd88f0f4e8042e5349f"
      type :backport
    end
    patch do
      url "https://github.com/freeciv/freeciv/commit/4718723428fc8009b7d46f9b6133d0fd76f056ab.patch?full_index=1"
      sha256 "5d5cb19715488f34c0bb40b3379609a48454353d0aa1967b9c58ccbbff502faa"
      type :backport
    end
  end

  livecheck do
    url :stable
    regex(%r{url=.*?/freeciv[._-]v?(\d+(?:\.\d+)+)\.(?:t|zip)/}i)
  end

  depends_on "help2man" => :build
  depends_on "meson" => :build
  depends_on "ninja" => :build
  depends_on "pkgconf" => :build
  # homebrew-core builds the GTK 4 client. Kandelo's desktop has the SDL2 one,
  # which also runs without a window system, so gtk4, adwaita-icon-theme, cairo,
  # gdk-pixbuf, glib and pango aren't needed here.
  depends_on "icu4c@79"
  depends_on "lua"
  depends_on "readline"
  depends_on "sdl2-compat"
  depends_on "sdl2_image"
  depends_on "sdl2_mixer"
  depends_on "sdl2_ttf"
  depends_on "xz"
  depends_on "zstd"

  uses_from_macos "bzip2"
  uses_from_macos "curl"
  uses_from_macos "sqlite"

  on_macos do
    depends_on "gettext"
  end

  on_linux do
    depends_on "zlib-ng-compat"
  end

  # Kandelo's launchers, and what its desktop needs to offer the game.
  resource "kandelo" do
    url "https://github.com/Automattic/kandelo/archive/refs/tags/v0.1.0.tar.gz"
    sha256 "a37dd0780a3f895aad6bdb1d1b94142d272b385507c757303616358f511ab354"
  end

  # Find readline where functions and data have different symbols; see the patch.
  patch do
    file "Patches/freeciv/readline-probe.patch"
    type :unofficial
  end

  # Keep what the command line asks for on the first start; see the patch.
  patch do
    file "Patches/freeciv/option-precedence.patch"
    type :unofficial
  end

  # Draw at the window's real size; see the patch.
  patch do
    file "Patches/freeciv/window-size.patch"
    type :unofficial
  end

  # Show pointers without drawing the map again; see the patch.
  patch do
    file "Patches/freeciv/color-cursors.patch"
    type :unofficial
  end

  # Leave a dialog when a click closes it; see the patch.
  patch do
    file "Patches/freeciv/event-loop-exit.patch"
    type :unofficial
  end

  # End a drag when the button is released; see the patch.
  patch do
    file "Patches/freeciv/drags.patch"
    type :unofficial
  end

  # Let Escape cancel map commands; see the patch.
  patch do
    file "Patches/freeciv/map-cancellation.patch"
    type :unofficial
  end

  # Accept clicks on all of a scrollbar's thumb; see the patch.
  patch do
    file "Patches/freeciv/scrollbar.patch"
    type :unofficial
  end

  # Choose the right nation from the list; see the patch.
  patch do
    file "Patches/freeciv/nation-list.patch"
    type :unofficial
  end

  # Read the theme's font once; see the patch.
  patch do
    file "Patches/freeciv/theme-font-cache.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    ENV.append "LDFLAGS", "-Wl,-rpath,#{rpath}" if OS.mac?

    # Remove bundled lua
    lua = Formula["lua"]
    rm_r(Dir["dependencies/lua-*"])
    mkpath "dependencies/lua-#{lua.version.major_minor}/src"
    ENV.append_to_cflags "-I#{lua.opt_include}/lua"

    # ruledit removed from tools as needs Qt
    args = %w[
      -Dclients=sdl2
      -Dfcmp=cli
      -Dreadline=true
      -Dsyslua=true
      -Dtools=manual,ruleup
    ]

    system "meson", "setup", "build", *args, *std_meson_args
    system "meson", "compile", "-C", "build", "--verbose"
    system "meson", "install", "-C", "build"

    data = share/"freeciv-kandelo"
    opt_data = opt_share/"freeciv-kandelo"
    resource("kandelo").stage do
      cd "packages/registry/freeciv-browser-bundle" do
        inreplace "freeciv" do |s|
          # The client knows where its data is.
          s.gsub! "export ICU_DATA=/usr/share/icu\n", ""
          s.gsub! "export FREECIV_DATA_PATH=/usr/share/freeciv\n", ""
          s.gsub! "/usr/libexec/freeciv/client.wasm", opt_bin/"freeciv-sdl2"
          s.gsub! "/usr/share/freeciv-kandelo", opt_data
        end
        inreplace "freeciv-play" do |s|
          s.gsub! "/usr/bin/freeciv-server ", "#{opt_bin}/freeciv-server --Announce none "
          s.gsub! "/usr/bin/freeciv ", "#{opt_bin}/freeciv "
          s.gsub! "/usr/share/freeciv-kandelo", opt_data
          s.gsub! "(Kandelo freeciv-browser-bundle) 3.2.6", version.to_s
        end
        inreplace "sessions.json", "/usr/bin/freeciv-play", opt_bin/"freeciv-play"

        bin.install "freeciv", "freeciv-play"
        data.install "client-defaults", "host.serv"
        (share/"kandelo/sessions").install "sessions.json" => "freeciv.json"
      end
    end

    system "help2man", "--no-info", "--section=6", "--name=play Freeciv, or host or join a network game",
                       "--output=freeciv-play.6", bin/"freeciv-play"
    man6.install "freeciv-play.6"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/freeciv-sdl2 --version 2>&1")
    assert_match version.to_s, shell_output("#{bin}/freeciv-play --version 2>&1")

    system bin/"freeciv-manual"
    %w[
      civ2civ31.html
      civ2civ32.html
      civ2civ33.html
      civ2civ34.html
      civ2civ35.html
      civ2civ36.html
      civ2civ37.html
      civ2civ38.html
    ].each do |file|
      assert_path_exists testpath/file
    end

    with_test_process(bin/"freeciv-server", "-l", testpath/"test.log") do
      sleep 5
      assert_path_exists testpath/"test.log"
    end
  end
end
