class GameImport < Formula
  desc "Find the games in a folder or ZIP file and start the right player"
  homepage "https://github.com/Automattic/kandelo"
  url "https://github.com/Automattic/kandelo/archive/refs/tags/v0.1.0.tar.gz"
  sha256 "a37dd0780a3f895aad6bdb1d1b94142d272b385507c757303616358f511ab354"
  license "GPL-2.0-or-later"

  depends_on "help2man" => :build
  depends_on "python@3.15"

  deny_network_access!

  def install
    cd "packages/registry/game-import" do
      # The players are formulae of their own; game-import looks for the ones
      # that are installed.
      inreplace "game-import.py" do |s|
        s.gsub! "/usr/bin/dos-play", HOMEBREW_PREFIX/"bin/dos-play"
        s.gsub! "/usr/bin/retro-run", HOMEBREW_PREFIX/"bin/retro-run"
        s.gsub! "/usr/libexec/kandelo/retro-load-rom", HOMEBREW_PREFIX/"opt/retro-emulators/libexec/retro-load-rom"
        s.gsub! "'/usr/libexec/' + SCUMMVM", "'#{HOMEBREW_PREFIX}/bin/scummvm'"
        s.gsub! "'/usr/bin/' + SCUMMVM", "'#{HOMEBREW_PREFIX}/bin/scummvm-launch'"
        # Looking for games draws nothing, and another program may have the display.
        s.gsub! "result = run(['#{HOMEBREW_PREFIX}/bin/scummvm',",
                "result = run(['/usr/bin/env', 'SDL_VIDEODRIVER=dummy', '#{HOMEBREW_PREFIX}/bin/scummvm',"
      end
      inreplace %w[game-play game-import] do |s|
        s.gsub! "export PYTHONHOME=/usr\n", ""
        s.gsub! "/usr/bin/python3", formula_opt_bin("python@3.15")/"python3.15"
        s.gsub! "/usr/libexec/kandelo", opt_libexec
      end

      bin.install "game-play"
      libexec.install "game-import", "game-import.py"
    end

    cd "images/vfs/manifests/shell/files/etc/kandelo/exchange-handlers.d" do
      inreplace "60-game-content.handler", "/usr/libexec/kandelo", opt_libexec
      (share/"kandelo/exchange-handlers.d").install "60-game-content.handler"
    end

    system "help2man", "--no-info", "--name=find the games in a directory or ZIP, and start one with its player",
                       "--output=game-play.1", bin/"game-play"
    man1.install "game-play.1"
  end

  def caveats
    <<~EOS
      game-play starts games with these players, when they are installed:
        dosbox-pure      DOS programs
        retro-emulators  NES, SNES, Mega Drive, Master System and Game Gear games
        scummvm          adventure games that ScummVM knows
    EOS
  end

  test do
    (testpath/"notes/readme.txt").write "not a game"
    output = shell_output("#{bin}/game-play notes 2>&1", 1)
    assert_match "no supported DOS, ScummVM or console game found", output

    # An archive must not write outside the import's own directory.
    system formula_opt_bin("python@3.15")/"python3.15", "-c", <<~PYTHON
      import zipfile
      with zipfile.ZipFile("games.zip", "w") as archive:
          archive.writestr("../escaped.exe", "MZ")
    PYTHON
    output = shell_output("#{bin}/game-play games.zip 2>&1", 1)
    assert_match "unsafe archive or file path", output
  end
end
