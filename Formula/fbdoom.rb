class Fbdoom < Formula
  desc "Port of DOOM that draws on the framebuffer"
  homepage "https://github.com/maximevince/fbDOOM"
  # fbDOOM has no releases; its source calls itself version 0.1.
  url "https://github.com/maximevince/fbDOOM/archive/17280163bc95e5d954d2efaa0633489b763b4cd1.tar.gz"
  version "0.1.0"
  sha256 "77f57cee68fed438dffdba96f6070b8975c16652a63ddf4fb967994e5585a38a"
  license "GPL-2.0-or-later"

  livecheck do
    skip "No version information available"
  end

  depends_on "help2man" => :build

  uses_from_macos "unzip"

  # fbDOOM removed Chocolate Doom's music synthesizer and network game sources.
  resource "chocolate-doom" do
    url "https://github.com/chocolate-doom/chocolate-doom/archive/35fb1372d10756ca27eca05665bd8a7cebc71c05.tar.gz"
    sha256 "dc62c13cab469e19e0ad295b2dd7e460263c637a39c51d3771e96dabb08ecab2"

    # Build the music sources without SDL; see the patch.
    patch do
      file "Patches/fbdoom/chocolate-doom-music.patch"
      type :unofficial
    end

    # Build the network sources without SDL_net; see the patch.
    patch do
      file "Patches/fbdoom/chocolate-doom-net.patch"
      type :unofficial
    end
  end

  # Kandelo's launchers, and what its desktop needs to offer the game.
  resource "kandelo" do
    url "https://github.com/Automattic/kandelo/archive/refs/tags/v0.1.0.tar.gz"
    sha256 "a37dd0780a3f895aad6bdb1d1b94142d272b385507c757303616358f511ab354"
  end

  # Call functions with their own types; see the patch.
  patch do
    file "Patches/fbdoom/function-types.patch"
    type :unofficial
  end

  # Read the mouse; see the patch.
  patch do
    file "Patches/fbdoom/mouse-input.patch"
    type :unofficial
  end

  # Play sound without SDL; see the patch.
  patch do
    file "Patches/fbdoom/oss-sound.patch"
    type :unofficial
  end

  # Play music without SDL; see the patch.
  patch do
    file "Patches/fbdoom/music.patch"
    type :unofficial
  end

  # Play network games without SDL_net; see the patch.
  patch do
    file "Patches/fbdoom/multiplayer.patch"
    type :unofficial
  end

  # Keep the player's settings; see the patch.
  patch do
    file "Patches/fbdoom/config-file.patch"
    type :unofficial
  end

  # Show who has joined a network game; see the patch.
  patch do
    file "Patches/fbdoom/waiting-room.patch"
    type :unofficial
  end

  # End after a fatal error; see the patch.
  patch do
    file "Patches/fbdoom/exit-on-error.patch"
    type :unofficial
  end

  # Quit cleanly when a launcher stops the game; see the patch.
  patch do
    file "Patches/fbdoom/quit-on-sigterm.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    resource("chocolate-doom").stage do
      (buildpath/"fbdoom/opl").install Dir["opl/opl{,3,_queue}.{c,h}"], "opl/opl_internal.h"
      net = "net_{client,common,dedicated,io,loop,packet,petname,query,server,structrw}"
      (buildpath/"fbdoom").install Dir["src/{aes_prng,midifile,mus2mid,#{net}}.{c,h}"],
                                   "src/d_loop.h", "src/net_defs.h", "src/net_sdl.h"
    end

    cflags = "#{ENV.cflags} -DNORMALUNIX -DLINUX -D_DEFAULT_SOURCE -Iopl"
    system "make", "-C", "fbdoom", "CC=#{ENV.cc}", "CFLAGS=#{cflags}", "LIBS=-lm", "NOSDL=1"
    libexec.install "fbdoom/fbdoom"

    wads = HOMEBREW_PREFIX/"share/doom"
    state = var/"games/doom"
    resource("kandelo").stage do
      cd "packages/registry/fbdoom" do
        inreplace "fbdoom-wrapper", "/usr/libexec/fbdoom", opt_libexec/"fbdoom"
        inreplace "doom-activity", "/usr/bin/fbdoom", opt_bin/"fbdoom"
        inreplace "doom-launch" do |s|
          s.gsub! "/usr/bin/fbdoom", opt_bin/"fbdoom"
          s.gsub! "/usr/share/doom", wads
          s.gsub! "/var/games/doom", state
        end
        inreplace "doom-load-wad", "/var/games/doom", state
        inreplace "sessions.json" do |s|
          s.gsub! "/usr/bin/doom-activity", opt_bin/"doom-activity"
          s.gsub! "/usr/share/doom", wads
        end

        bin.install "fbdoom-wrapper" => "fbdoom"
        bin.install "doom-activity", "doom-launch"
        chmod 0755, bin/"doom-activity"
        libexec.install "doom-load-wad"
        (share/"kandelo/sessions").install "sessions.json" => "fbdoom.json"
      end

      cd "images/vfs/manifests/shell/files/etc/kandelo/exchange-handlers.d" do
        inreplace "50-doom-wad.handler", "/usr/libexec/kandelo", opt_libexec
        (share/"kandelo/exchange-handlers.d").install "50-doom-wad.handler"
      end
    end
    state.mkpath

    {
      "fbdoom"        => "run fbDOOM, the DOOM engine, on the machine's display",
      "doom-activity" => "prepare the game data of a networked DOOM game, and run DOOM with it",
      "doom-launch"   => "run DOOM with the WAD sent to the machine, and restart it for a new one",
    }.each do |command, summary|
      system "help2man", "--no-info", "--name=#{summary}", "--output=#{command}.1", bin/command
      man1.install "#{command}.1"
    end
  end

  def caveats
    <<~EOS
      The game's data is not included. To play the shareware episode, put its
      doom1.wad in:
        #{HOMEBREW_PREFIX}/share/doom
      and run `doom-launch`. For any other WAD, run `fbdoom -iwad FILE`.
    EOS
  end

  test do
    output = shell_output("#{bin}/fbdoom -nogui -iwad missing.wad 2>&1", 255)
    assert_match "IWAD file 'missing.wad' not found!", output

    # The launcher writes the first settings, and the engine looks there.
    assert_match "Using #{testpath}/.fdoom.tar/", output
    assert_equal "screenblocks 10\n", (testpath/".fdoom.tar/default.cfg").read
  end
end
