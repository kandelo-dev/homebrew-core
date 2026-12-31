# Nethack the way God intended it to be played: from a terminal.

class Nethack < Formula
  desc "Single-player roguelike video game"
  homepage "https://www.nethack.org/"
  url "https://nethack.org/download/5.0.1/nethack-501-src.tgz"
  version "5.0.1"
  sha256 "4cf201bd1871ae3124d15ebe7d4189af03a0909a13a524f42e383e6fb610745e"
  license "NGPL"
  compatibility_version 1
  head "https://github.com/NetHack/NetHack.git", branch: "NetHack-5.0"

  # The /download/ page loads the following page in an iframe and this contains
  # links to version directories which contain the archive files.
  livecheck do
    url "https://www.nethack.org/common/dnldindex.html"
    regex(%r{href=.*?/v?(\d+(?:\.\d+)+)/?["' >]}i)
  end

  no_autobump! because: :incompatible_version_format

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "b76910fd969a3ec1d99eb74ee59c5eab46dfd4c7d97867f9b23ec9985536b295"
    sha256 wasm32_kandelo: "23e83e70eb1cc44c30e00fb43ee7f36c14c266838e4c893e4a7377bff819c2b9"
  end

  depends_on "groff" => :build
  depends_on "ncurses"

  deny_network_access!

  def install
    cd "sys/unix" do
      os = OS.mac? ? "macOS" : "linux"
      hintfile = if build.head?
        Dir["hints/#{os}.*"].first
      else
        "hints/#{os}.#{version.major.to_i}#{version.minor.to_i}#{version.patch.to_i}"
      end

      # Enable wizard mode for all users
      inreplace "sysconf", /^WIZARDS=.*/, "WIZARDS=*"

      # Enable curses interface
      # Setting VAR_PLAYGROUND preserves saves across upgrades
      inreplace "hints/include/dirs-perms#{File.extname(hintfile)}" do |s|
        s.change_make_var! "HACKDIR", libexec
        s.change_make_var! "CHOWN", "true"
        s.change_make_var! "CHGRP", "true"
      end
      inreplace hintfile do |s|
        s.gsub! "#-POST", "CFLAGS+=-DVAR_PLAYGROUND='\"#{HOMEBREW_PREFIX}/share/nethack\"'\n#-POST"
      end

      system "sh", "setup.sh", hintfile
    end

    # Build everything in-order; no multi builds.
    ENV.deparallelize
    # Fixes https://github.com/NetHack/NetHack/issues/274
    # see https://github.com/Homebrew/brew/issues/14763.
    ENV.O0

    system "make", "install", "WANT_WIN_CURSES=1", "WANT_WIN_TTY=1"
    bin.install_symlink libexec/"nethack"
    man6.install "doc/nethack.6"
  end

  post_install_steps do
    mkdir_p "{{HOMEBREW_PREFIX}}/share/nethack/save"
    touch "{{HOMEBREW_PREFIX}}/share/nethack/xlogfile"
    touch "{{HOMEBREW_PREFIX}}/share/nethack/logfile"
    touch "{{HOMEBREW_PREFIX}}/share/nethack/perm"
    touch "{{HOMEBREW_PREFIX}}/share/nethack/record"
    touch "{{HOMEBREW_PREFIX}}/share/nethack/save/.keepme"
    set_permissions ["{{HOMEBREW_PREFIX}}/share/nethack", "{{HOMEBREW_PREFIX}}/share/nethack/save"], "g+w",
                    recursive: false
  end

  test do
    system bin/"nethack", "-s"
    assert_match (HOMEBREW_PREFIX/"share/nethack").to_s,
                 shell_output("#{bin}/nethack --showpaths")
  end
end
