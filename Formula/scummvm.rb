class Scummvm < Formula
  desc "Graphic adventure game interpreter"
  homepage "https://www.scummvm.org/"
  url "https://downloads.scummvm.org/frs/scummvm/2026.4.0/scummvm-2026.4.0.tar.xz"
  sha256 "cd660b34104da7f85ed0a11b7c6c2320c629bb87ee297935711ebc1e09731f12"
  license "GPL-3.0-or-later"
  head "https://github.com/scummvm/scummvm.git", branch: "master"

  livecheck do
    url "https://www.scummvm.org/downloads/"
    regex(/href=.*?scummvm[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  depends_on "pkgconf" => :build
  depends_on "a52dec"
  # scummvm-play checks its downloads with sha256sum.
  depends_on "coreutils"
  depends_on "faad2"
  depends_on "flac"
  depends_on "fluid-synth"
  depends_on "freetype"
  depends_on "fribidi"
  depends_on "giflib"
  depends_on "jpeg-turbo"
  depends_on "libmpeg2"
  depends_on "libogg"
  depends_on "libopenmpt"
  depends_on "libpng"
  depends_on "libvorbis"
  depends_on "libvpx"
  depends_on "mad"
  depends_on "sdl3"
  depends_on "theora"

  uses_from_macos "curl"
  uses_from_macos "unzip"

  on_macos do
    depends_on "musepack"
  end

  on_linux do
    # ScummVM uses alsa-lib to send MIDI to the Linux kernel's sequencer, which
    # Kandelo doesn't have.
    depends_on "zlib-ng-compat"
  end

  # Kandelo's launchers, and the list of freeware games they can fetch.
  resource "kandelo" do
    url "https://github.com/Automattic/kandelo/archive/refs/tags/v0.1.0.tar.gz"
    sha256 "a37dd0780a3f895aad6bdb1d1b94142d272b385507c757303616358f511ab354"
  end

  # Let configure recognise Kandelo; see the patch.
  patch do
    file "Patches/scummvm/configure-host.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    args = %W[
      --enable-release
      --with-sdl-prefix=#{formula_opt_prefix("sdl3")}
    ]
    # Kandelo has OpenGL ES, but not OpenGL, and no MIDI devices.
    args += %w[--host=wasm32-unknown-kandelo --opengl-mode=gles2 --disable-seq-midi] unless OS.mac?

    system "./configure", *args, *std_configure_args
    system "make", "install"

    rm_r(share/"pixmaps")
    rm_r(share/"icons")

    games = var/"games/scummvm"
    resource("kandelo").stage do
      # Kandelo's desktop starts ScummVM with a wrapper that restarts it when
      # its settings change, and scummvm-play fetches a freeware game first.
      cd "images/vfs/manifests/shell/files/usr/bin" do
        inreplace "scummvm" do |s|
          s.gsub! "/usr/libexec/scummvm", opt_bin/"scummvm"
          s.gsub! "/var/games/scummvm", games
          s.gsub! "SDL_VIDEODRIVER=kmsdrm", 'SDL_VIDEODRIVER="${SDL_VIDEODRIVER:-kmsdrm}"'
        end
        inreplace "scummvm-play" do |s|
          # Adding a game draws nothing, and another program may have the display.
          s.gsub! "/usr/bin/scummvm --add", "SDL_VIDEODRIVER=dummy #{opt_bin}/scummvm-launch --add"
          s.gsub! "/usr/bin/scummvm", opt_bin/"scummvm-launch"
          s.gsub! "sha256sum", formula_opt_libexec("coreutils")/"gnubin/sha256sum"
          s.gsub! "/usr/share/scummvm-play", opt_share/"scummvm-play"
          s.gsub! "/var/games/scummvm", games
        end
        bin.install "scummvm" => "scummvm-launch"
        bin.install "scummvm-play"
      end

      catalog = JSON.parse(File.read("packages/registry/shell/scummvm-freeware-games.json"))
      rows = catalog.fetch("games").map do |game|
        id, bytes, sha256, url, title = game.fetch_values("id", "bytes", "sha256", "url", "title")
        size = (bytes >= 1_000_000) ? "#{(bytes + 500_000) / 1_000_000} MB" : "#{(bytes + 500) / 1000} KB"
        "#{[id, bytes, size, sha256, url, title].join("\t")}\n"
      end
      (share/"scummvm-play/games.tsv").write rows.join
    end
    games.mkpath
  end

  test do
    # Use dummy driver to avoid issues with headless CI
    ENV["SDL_VIDEODRIVER"] = "dummy"
    ENV["SDL_AUDIODRIVER"] = "dummy"
    system bin/"scummvm", "-v"

    assert_match "Beneath a Steel Sky", shell_output("#{bin}/scummvm-play --list")
  end
end
