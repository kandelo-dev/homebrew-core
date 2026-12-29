class Tyrquake < Formula
  desc "Quake engine that stays close to the original game"
  homepage "https://disenchant.net/tyrquake/"
  url "https://disenchant.net/files/engine/tyrquake-0.71.tar.gz"
  sha256 "ccdfed38e6258af4778b9f03f6a9e9d323b00548927aba7e7afb0959d8f263d3"
  license "GPL-2.0-or-later"

  livecheck do
    url :homepage
    regex(/href=.*?tyrquake[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  depends_on "help2man" => :build
  # quake-data extracts id's shareware archive with these.
  depends_on "lhasa"

  uses_from_macos "unzip"

  # Kandelo's launchers, and what its desktop needs to offer the game.
  resource "kandelo" do
    url "https://github.com/Automattic/kandelo/archive/refs/tags/v0.1.0.tar.gz"
    sha256 "a37dd0780a3f895aad6bdb1d1b94142d272b385507c757303616358f511ab354"
  end

  # Draw on the framebuffer; see the patch.
  patch do
    file "Patches/tyrquake/fbdev.patch"
    type :unofficial
  end

  # Play sound through OSS devices that can't be mapped; see the patch.
  patch do
    file "Patches/tyrquake/oss-write.patch"
    type :unofficial
  end

  # Choose a heap that fits the process; see the patch.
  patch do
    file "Patches/tyrquake/heap-size.patch"
    type :unofficial
  end

  # Keep network games connected after a lost packet; see the patch.
  patch do
    file "Patches/tyrquake/retransmit-sequence.patch"
    type :unofficial
  end

  # Allow hyphens in host names on the command line; see the patch.
  patch do
    file "Patches/tyrquake/hyphenated-arguments.patch"
    type :unofficial
  end

  # Let the Multiplayer menu start games that others can join; see the patch.
  patch do
    file "Patches/tyrquake/network-commands.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    # The Makefile stops when it doesn't know the system's name.
    args = %W[
      SYSNAME=Linux
      CC=#{ENV.cc}
      LOCALBASE=
      STRIP=
      USE_X86_ASM=N
      VID_TARGET=fbdev
      IN_TARGET=fbdev
      SND_TARGET=oss_write
      CD_TARGET=null
    ]
    system "make", *args, "bin/tyr-quake", "doc/tyrquake.6"
    bin.install "bin/tyr-quake"
    man6.install "doc/tyrquake.6"

    zips = HOMEBREW_PREFIX/"share/quake"
    state = var/"games/quake"
    resource("kandelo").stage do
      cd "packages/registry/tyrquake" do
        inreplace "quake-launch" do |s|
          s.gsub! "/usr/libexec/quake", opt_bin/"tyr-quake"
          s.gsub! "/usr/bin/quake-data", opt_bin/"quake-data"
          s.gsub! "/usr/share/quake", zips
          s.gsub! "/var/games/quake", state
        end
        inreplace "quake-activity" do |s|
          s.gsub! "/usr/libexec/quake", opt_bin/"tyr-quake"
          s.gsub! "/usr/bin/quake-data", opt_bin/"quake-data"
        end
        inreplace "quake-load-pak", "/var/games/quake", state
        inreplace "sessions.json" do |s|
          s.gsub! "/usr/bin/quake-activity", opt_bin/"quake-activity"
          s.gsub! "/usr/share/quake", zips
        end

        chmod 0755, ["quake-activity", "quake-data"]
        bin.install "quake-launch" => "quake"
        bin.install "quake-activity", "quake-data"
        libexec.install "quake-load-pak"
        (share/"kandelo/sessions").install "sessions.json" => "tyrquake.json"
      end

      cd "images/vfs/manifests/shell/files/etc/kandelo/exchange-handlers.d" do
        inreplace "50-quake-pak.handler", "/usr/libexec/kandelo", opt_libexec
        (share/"kandelo/exchange-handlers.d").install "50-quake-pak.handler"
      end
    end
    (state/"id1").mkpath

    {
      "quake"          => "run Quake with the machine's game data, and restart it for new data",
      "quake-activity" => "prepare a networked Quake game's data, and run Quake with it",
      "quake-data"     => "prepare Quake game data from an archive in a Quake base directory",
    }.each do |command, summary|
      system "help2man", "--no-info", "--name=#{summary}", "--output=#{command}.1", bin/command
      man1.install "#{command}.1"
    end
  end

  def caveats
    <<~EOS
      The game's data is not included. To play the shareware episode, put id's
      quake106.zip in:
        #{HOMEBREW_PREFIX}/share/quake
      or put any pak0.pak in:
        #{var}/games/quake/id1
      and run `quake`.
    EOS
  end

  test do
    (testpath/"game.pak").write "a pak file"
    system bin/"quake-data", "file", "game.pak", "data"
    assert_equal "a pak file", (testpath/"data/id1/pak0.pak").read

    # A dedicated server starts without the game's data.
    (testpath/"id1/quake.rc").write <<~EOS
      echo hello from quake.rc
      quit
    EOS
    output = shell_output("#{bin}/tyr-quake -dedicated -basedir #{testpath}")
    assert_match "TyrQuake Version #{version}", output
    assert_match "hello from quake.rc", output
  end
end
