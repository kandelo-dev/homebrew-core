class Lua < Formula
  desc "Powerful, lightweight programming language"
  homepage "https://www.lua.org/"
  url "https://www.lua.org/ftp/lua-5.5.1.tar.gz"
  sha256 "1c4b4068d67061f2a2231ad2b5422e77acea1487ea9890f6320af614f4373dce"
  license "MIT"
  compatibility_version 1

  livecheck do
    url "https://www.lua.org/ftp/"
    regex(/href=.*?lua[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "5464830c4f8aaf70b603fbe78cf22565deb306f5c4afd48061b659060311afaf"
    sha256 wasm32_kandelo57: "55ab2d9759826de4c0faedc43187b8cc80ac05f846cf6f8d9547bba1a28701fe"
    sha256 wasm32_kandelo:   "06b560a93cb7889dc9302e71220863090c281c6f8ce8f1f6dd535ab827b3f7b1"
  end

  # Be sure to build a dylib, or else runtime modules will pull in another static copy of liblua = crashy
  # See: https://github.com/Homebrew/legacy-homebrew/pull/5043
  patch do
    file "Patches/lua/lua-shared.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    # Fix: /usr/bin/ld: lapi.o: relocation R_X86_64_32 against `luaO_nilobject_' can not be used
    # when making a shared object; recompile with -fPIC
    # See https://www.linuxfromscratch.org/blfs/view/cvs/general/lua.html
    ENV.append_to_cflags "-fPIC" unless OS.mac?

    # Substitute formula prefix in `src/Makefile` for install name (dylib ID) from our patch
    inreplace "src/Makefile", "@OPT_LIB@", opt_lib if OS.mac?

    # Fix path in the config header
    inreplace "src/luaconf.h", "/usr/local", HOMEBREW_PREFIX

    platform = OS.mac? ? "macosx" : "linux"
    args = %W[
      CC=#{ENV.cc}
      INSTALL_INC=#{include}/lua
      INSTALL_MAN=#{man1}
      INSTALL_TOP=#{prefix}
      MYCFLAGS=#{ENV.cflags}
      MYLDFLAGS=#{ENV.ldflags}
      PLAT=#{platform}
    ]

    system "make", *args
    system "make", "install", *args
    lib.install Dir[shared_library("src/liblua", "*")]

    # We ship our own pkg-config file as Lua no longer provide them upstream.
    libs = %w[-llua -lm]
    libs << "-ldl" unless OS.mac?
    install_prefix = versioned_formula? ? opt_prefix : HOMEBREW_PREFIX
    (lib/"pkgconfig/lua.pc").write <<~PC
      V=#{version.major_minor}
      R=#{version}

      prefix=#{install_prefix}
      INSTALL_BIN=${prefix}/bin
      INSTALL_INC=${prefix}/include/lua
      INSTALL_LIB=${prefix}/lib
      INSTALL_MAN=${prefix}/share/man/man1
      INSTALL_LMOD=${prefix}/share/lua/${V}
      INSTALL_CMOD=${prefix}/lib/lua/${V}
      exec_prefix=${prefix}
      libdir=${exec_prefix}/lib
      includedir=${prefix}/include/lua

      Name: Lua
      Description: An Extensible Extension Language
      Version: #{version}
      Requires:
      Libs: -L${libdir} #{libs.join(" ")}
      Cflags: -I${includedir}
    PC

    # Fix some software potentially hunting for different pc names.
    bin.install_symlink "lua" => "lua#{version.major_minor}"
    bin.install_symlink "lua" => "lua-#{version.major_minor}"
    bin.install_symlink "luac" => "luac#{version.major_minor}"
    bin.install_symlink "luac" => "luac-#{version.major_minor}"
    (include/"lua#{version.major_minor}").install_symlink Dir[include/"lua/*"]
    lib.install_symlink shared_library("liblua", version.major_minor.to_s) => shared_library("liblua#{version.major_minor}")
    (lib/"pkgconfig").install_symlink "lua.pc" => "lua#{version.major_minor}.pc"
    (lib/"pkgconfig").install_symlink "lua.pc" => "lua-#{version.major_minor}.pc"
  end

  def caveats
    <<~EOS
      You may also want luarocks:
        brew install luarocks
    EOS
  end

  test do
    assert_match "Homebrew is awesome!", shell_output("#{bin}/lua -e \"print ('Homebrew is awesome!')\"")
  end
end
