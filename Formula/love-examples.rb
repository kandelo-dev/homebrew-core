class LoveExamples < Formula
  desc "Pong, Snake, Breakout and Asteroids for LÖVE"
  homepage "https://github.com/Automattic/kandelo/tree/v0.1.0/packages/registry/love/game-demos"
  url "https://github.com/Automattic/kandelo/archive/refs/tags/v0.1.0.tar.gz"
  sha256 "a37dd0780a3f895aad6bdb1d1b94142d272b385507c757303616358f511ab354"
  license "GPL-2.0-or-later"

  depends_on "python@3.15" => :build
  depends_on "love"

  deny_network_access!

  def install
    cd "packages/registry/love" do
      examples = share/"love/examples"
      system "python3.15", "generate-demo-audio.py", examples/"sounds"

      # LÖVE reads only the files in a game's own folder. Each game is the
      # gallery started at that game, so give its folder links to the
      # gallery's files.
      inreplace "game-demos/main.lua",
                'love.filesystem.getSource() .. (KANDELO_EXAMPLE and "/../sounds/" or "/sounds/")',
                '"sounds/"'
      examples.install "game-demos/main.lua"
      %w[pong snake breakout asteroids].each do |game|
        (examples/game/"main.lua").write <<~LUA
          KANDELO_EXAMPLE = "#{game}"
          require "gallery"
        LUA
        (examples/game).install_symlink examples/"main.lua" => "gallery.lua"
        (examples/game).install_symlink examples/"sounds"
      end
    end
  end

  def caveats
    <<~EOS
      Play a game with, for example:
        love #{HOMEBREW_PREFIX}/share/love/examples/pong

      Kandelo's shell image also has the games BYTEPATH and SNKRX. They aren't
      here, because the license of their music, sounds and fonts isn't known.
    EOS
  end

  test do
    # The games need a display. Without one, check that LÖVE can load each
    # game's code and sounds.
    (testpath/"conf.lua").write <<~LUA
      function love.conf(t)
        t.window = false
        t.modules.audio = false
        t.modules.graphics = false
        t.modules.window = false
      end
    LUA
    (testpath/"main.lua").write <<~LUA
      function love.load()
        for _, game in ipairs({"pong", "snake", "breakout", "asteroids"}) do
          assert(love.filesystem.load(game .. "/main.lua"))
          assert(love.filesystem.load(game .. "/gallery.lua"))
          local score = love.sound.newSoundData(game .. "/sounds/score.wav")
          print(string.format("%s %.1f", game, score:getDuration()))
        end
        love.event.quit()
      end
    LUA
    testpath.install_symlink Dir[share/"love/examples/*/"]
    assert_equal <<~EOS, shell_output("#{Formula["love"].bin}/love #{testpath}")
      pong 0.2
      snake 0.2
      breakout 0.2
      asteroids 0.2
    EOS
  end
end
