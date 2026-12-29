class RetroEmulators < Formula
  desc "Play game console ROMs on the framebuffer"
  homepage "https://github.com/Automattic/kandelo"
  url "https://github.com/Automattic/kandelo/archive/refs/tags/v0.1.0.tar.gz"
  sha256 "a37dd0780a3f895aad6bdb1d1b94142d272b385507c757303616358f511ab354"
  license "GPL-2.0-or-later"

  depends_on "help2man" => :build
  depends_on "bash"

  # Kandelo's frontend also runs Genesis Plus GX and Snes9x. Their licenses
  # forbid commercial use, so they can't be part of this tap.
  resource "fceumm" do
    url "https://github.com/libretro/libretro-fceumm/archive/0d610d9a6401697157f693a5407adf450a0e52fb.tar.gz"
    sha256 "fa4bd76278221ea5416da3085559ea4473c37f305bc96f804c79a3937207f0a1"
  end

  # A test suite for the NES, which retro-run shows when it isn't given a ROM.
  resource "240p-test-mini" do
    url "https://github.com/pinobatch/240p-test-mini/releases/download/v0.23/240pee.nes"
    sha256 "04f01d7372f66ea2befe325b9bd655a9fcc395a31fa46d9466286bb8f9d2e62e"
  end

  deny_network_access!

  def install
    roms = share/"retro-emulators/roms"
    roms.install resource("240p-test-mini")

    cd "packages/registry/retro-emulators" do
      frontend = Pathname.pwd/"frontend/main.c"
      resource("fceumm").stage do
        # The makefile's unix platform builds a shared library for RetroArch.
        # Build a static one, and add the parts it leaves to the frontend.
        args = %W[
          platform=unix
          STATIC_LINKING=1
          TARGET=libfceumm.a
          fpic=
          SHARED=
          EXTERNAL_ZLIB=1
          WANT_32BPP=1
          CC=#{ENV.cc}
          CXX=#{ENV.cxx}
        ]
        system "make", *args

        common = Pathname("src/drivers/libretro/libretro-common")
        sources = %w[compat encodings file streams string time].flat_map { |dir| common.glob("#{dir}/*.c") }
        sources << (common/"vfs/vfs_implementation.c")
        system ENV.cc, "-I#{common}/include", frontend, *sources, "libfceumm.a", "-lm", "-o", "fceumm"
        bin.install "fceumm"
      end

      inreplace "retro-run" do |s|
        s.gsub! "#!/bin/bash", "#!#{formula_opt_bin("bash")}/bash"
        s.gsub! "/usr/bin/fceumm", opt_bin/"fceumm"
        s.gsub! "/usr/bin/genesis-plus-gx", HOMEBREW_PREFIX/"bin/genesis-plus-gx"
        s.gsub! "/usr/bin/snes9x", HOMEBREW_PREFIX/"bin/snes9x"
        s.gsub! "/usr/share/retro-emulators", opt_share/"retro-emulators"
      end
      inreplace "retro-load-rom" do |s|
        s.gsub! "/usr/bin/retro-run", opt_bin/"retro-run"
      end
      bin.install "retro-run"
      libexec.install "retro-load-rom"
    end

    cd "images/vfs/manifests/shell/files/etc/kandelo/exchange-handlers.d" do
      inreplace "90-retro-rom.handler", "/usr/libexec/kandelo", opt_libexec
      (share/"kandelo/exchange-handlers.d").install "90-retro-rom.handler"
    end

    {
      "fceumm"    => "play NES games on the framebuffer",
      "retro-run" => "run a game console ROM in the emulator for its system",
    }.each do |command, summary|
      system "help2man", "--no-info", "--name=#{summary}", "--output=#{command}.1", bin/command
      man1.install "#{command}.1"
    end
  end

  def caveats
    <<~EOS
      This has an emulator for NES games. For games of other consoles, retro-run
      looks for these, whose licenses don't allow Homebrew to include them:
        #{HOMEBREW_PREFIX}/bin/genesis-plus-gx  Mega Drive, Master System, Game Gear
        #{HOMEBREW_PREFIX}/bin/snes9x           SNES
    EOS
  end

  test do
    rom = share/"retro-emulators/roms/240pee.nes"
    assert_equal "nes\n", shell_output("#{bin}/retro-run --identify #{rom}")
    assert_match "[retro] av:", shell_output("#{bin}/fceumm #{rom} --info 2>&1")

    (testpath/"notes.txt").write "not a game"
    output = shell_output("#{bin}/retro-run notes.txt 2>&1", 1)
    assert_match "not a recognised", output
  end
end
