class Sdl2Demo < Formula
  desc "Editor for GLSL picture and sound shaders that runs them live"
  homepage "https://github.com/Automattic/kandelo/tree/v0.1.0/programs/sdl2"
  url "https://github.com/Automattic/kandelo/archive/refs/tags/v0.1.0.tar.gz"
  sha256 "a37dd0780a3f895aad6bdb1d1b94142d272b385507c757303616358f511ab354"
  # The program includes stb_truetype and the Inconsolata font.
  license all_of: ["GPL-2.0-or-later", "OFL-1.1", { any_of: ["MIT", "Unlicense"] }]

  depends_on "help2man" => :build
  depends_on "pkgconf" => :build
  depends_on "kandelo-gl"
  depends_on "sdl2-compat"

  deny_network_access!

  def install
    (buildpath/"third_party/inconsolata_ttf.h").write <<~C
      static const unsigned char inconsolata_ttf[] = {
      #embed "Inconsolata-Regular.ttf"
      };
    C

    cd "programs/sdl2" do
      inreplace "main.c", "/usr/share/shaders", opt_pkgshare/"shaders"

      flags = Utils.safe_popen_read("pkgconf", "--cflags", "--libs", "sdl2", "egl", "glesv2").split
      system ENV.cc, "-std=c11", "-D_DEFAULT_SOURCE", "-I#{buildpath}", "-I#{buildpath}/third_party",
                     "main.c", "audio.c", "editor.c", "renderer.c", "sound_shader.c",
                     "-o", "sdl2", *flags, "-lm"
      system "help2man", "--no-info", "--name=edit and run GLSL shaders", "--output=sdl2.1", "./sdl2"

      bin.install "sdl2"
      man1.install "sdl2.1"
      (pkgshare/"shaders").install Dir["presets/*"]
    end
  end

  test do
    # The program itself needs a display.
    assert_match "Kandelo sdl2-demo", shell_output("#{bin}/sdl2 --version")

    presets = shell_output("#{bin}/sdl2 --help").scan(%r{#{Regexp.escape(opt_pkgshare)}/\S+\.frag})
    refute_empty presets
    presets.each { |preset| assert_path_exists Pathname(preset) }
  end
end
