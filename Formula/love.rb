class Love < Formula
  desc "2D game engine for games written in Lua"
  homepage "https://love2d.org/"
  url "https://github.com/love2d/love/releases/download/11.5/love-11.5-linux-src.tar.gz"
  sha256 "066e0843f71aa9fd28b8eaf27d41abb74bfaef7556153ac2e3cf08eafc874c39"
  license "Zlib"

  depends_on "pkgconf" => :build
  depends_on "freetype"
  depends_on "libmodplug"
  depends_on "libogg"
  depends_on "libvorbis"
  depends_on "mpg123"
  depends_on "openal-soft"
  depends_on "sdl2-compat"
  depends_on "theora"

  on_linux do
    depends_on "zlib-ng-compat"
  end

  # LÖVE's games are written for LuaJIT, whose language is Lua 5.1. LuaJIT
  # has no WebAssembly port, so use Lua 5.1 itself. Lua no longer maintains
  # it, so it isn't a formula of its own.
  resource "lua" do
    url "https://www.lua.org/ftp/lua-5.1.5.tar.gz"
    sha256 "2640fc56a795f29d28ef15e13c34a47e223960b0240e8cb0a82d9b0738695333"
  end

  # Include the header that declares std::nothrow; see the patch.
  patch do
    file "Patches/love/nothrow-header.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    lua = buildpath/"lua"
    resource("lua").stage lua
    system "make", "-C", lua/"src", "a", "CC=#{ENV.cc}", "MYCFLAGS=-DLUA_USE_POSIX -DLUA_USE_DLOPEN"

    # LÖVE's clock turns a time's microseconds, 64 bits on Kandelo, into
    # nanoseconds, 32 bits there. They fit, but Clang can't tell.
    ENV.append "CXXFLAGS", "-Wno-c++11-narrowing"
    unless OS.mac?
      # LÖVE also builds its Linux code on the BSDs, but doesn't know Kandelo.
      # Kandelo's OpenGL is OpenGL ES, so ask for that first.
      ENV.append "CPPFLAGS", "-DLOVE_LINUX=1 -DLOVE_GRAPHICS_USE_OPENGLES=1"
    end

    # Both LÖVE's library and its program use Lua. Link the library into the
    # program, so they share one copy of it.
    args = %W[
      --disable-shared
      --enable-static
      OBJCXX=#{ENV.cxx}
      lua_CFLAGS=-I#{lua}/src
      lua_LIBS=-L#{lua}/src\ -llua
    ]
    system "./configure", *args, *std_configure_args
    system "make", "install"
  end

  def caveats
    <<~EOS
      This LÖVE uses Lua 5.1 instead of LuaJIT, so games that need LuaJIT's ffi
      or bit modules don't run.
    EOS
  end

  test do
    assert_match "LOVE #{version}", shell_output("#{bin}/love --version")

    # A game without a window or sound, because the test has no display.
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
        local world = love.physics.newWorld(0, 10)
        local body = love.physics.newBody(world, 0, 0, "dynamic")
        love.physics.newFixture(body, love.physics.newCircleShape(1))
        for _ = 1, 60 do world:update(1 / 60) end
        print(string.format("fell %.1f", body:getY()))

        local data = love.data.compress("string", "zlib", ("love"):rep(100))
        print(#love.data.decompress("string", "zlib", data))
        love.event.quit()
      end
    LUA
    output = shell_output("#{bin}/love #{testpath}")
    assert_match "fell 5.1", output
    assert_match "400", output
  end
end
