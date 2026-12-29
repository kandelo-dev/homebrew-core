class DosboxPure < Formula
  desc "DOS emulator that runs games from ZIP files, folders and disk images"
  homepage "https://codeberg.org/schelling/dosbox-pure"
  url "https://codeberg.org/schelling/dosbox-pure/archive/1.0-preview8.tar.gz"
  version "1.0-preview8"
  sha256 "1e1f2b6dcc7a6c591614be5689067f67859ffd5bfa8be48580ab570c7149d9cb"
  license "GPL-2.0-or-later"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+(?:[._-]preview\d+)?)$/i)
  end

  depends_on "help2man" => :build
  # dos-play checks its downloads with sha256sum.
  depends_on "coreutils"

  uses_from_macos "curl"
  uses_from_macos "unzip"

  # DOSBox Pure is a libretro core, which a frontend runs. This has Kandelo's
  # frontend, and dos-play, which fetches freely available games.
  resource "kandelo" do
    url "https://github.com/Automattic/kandelo/archive/refs/tags/v0.1.0.tar.gz"
    sha256 "a37dd0780a3f895aad6bdb1d1b94142d272b385507c757303616358f511ab354"
  end

  # Include the header that declares std::nothrow; see the patch.
  patch do
    file "Patches/dosbox-pure/nothrow-header.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    # Build a static library for the frontend. The recompilers write native
    # machine code, which Wasm can't run, so use the interpreter.
    args = %W[
      CXX=#{ENV.cxx}
      OUTNAME=libdosbox_pure.a
      STATIC_LINKING=1
      COMMONFLAGS=-DDISABLE_DYNAREC=1
    ]
    system "make", *args

    data = opt_share/"dos-play"
    resource("kandelo").stage do
      cd "packages/registry/dosbox-pure" do
        system ENV.cxx, "-std=gnu++17", "-D_DEFAULT_SOURCE", "-I#{buildpath}", "kandelo-libretro.cpp",
                        buildpath/"libdosbox_pure.a", "-pthread", "-o", "dosbox-pure"
        inreplace "dos-play" do |s|
          s.gsub! "/usr/bin/dosbox-pure", opt_bin/"dosbox-pure"
          s.gsub! "/usr/share/dos-play", data
          s.gsub! "sha256sum", formula_opt_libexec("coreutils")/"gnubin/sha256sum"
        end

        bin.install "dosbox-pure", "dos-play"
        (share/"dos-play").install "games.tsv", "DOSDEF-UNLICENSE.txt"
      end
    end

    {
      "dosbox-pure" => "run a DOS game or program",
      "dos-play"    => "download and run a DOS game, or run local DOS content",
    }.each do |command, summary|
      system "help2man", "--no-info", "--name=#{summary}", "--output=#{command}.1", bin/command
      man1.install "#{command}.1"
    end
  end

  test do
    assert_match "x86 interpreter", shell_output("#{bin}/dosbox-pure --info")
    assert_match "vitetris", shell_output("#{bin}/dos-play --list")

    output = shell_output("#{bin}/dosbox-pure #{testpath}/missing.zip 2>&1", 1)
    assert_match "No such file or directory", output
  end
end
