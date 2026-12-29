class Procps < Formula
  desc "Utilities for browsing procfs"
  homepage "https://gitlab.com/procps-ng/procps"
  url "https://gitlab.com/procps-ng/procps/-/archive/v4.0.8/procps-v4.0.8.tar.gz"
  sha256 "b6deed79d141033e745409e4dca20bb520952272e0bd758d8315e9245f7443e4"
  license "GPL-2.0-or-later"
  compatibility_version 1
  head "https://gitlab.com/procps-ng/procps.git", branch: "master"

  depends_on "autoconf" => :build
  depends_on "automake" => :build
  depends_on "gettext" => :build
  depends_on "libtool" => :build
  depends_on "pkgconf" => :build
  # Upstream also has `depends_on :linux`. procps needs that system's /proc,
  # which Kandelo has too.
  depends_on "ncurses"

  deny_network_access!

  def install
    # ps puts an unreadable page behind its output buffer to catch its own
    # mistakes, and carries on if it can't. WebAssembly has no such pages, so
    # Kandelo's mprotect() is a library of its own that refuses the request.
    ENV.append "LDFLAGS", "-lkandelo-mprotect"

    system "./autogen.sh"
    system "./configure", "--disable-silent-rules", *std_configure_args
    system "make", "install"

    # kill and uptime are also provided by coreutils
    rm [bin/"kill", bin/"uptime", man1/"kill.1", man1/"uptime.1"]
  end

  test do
    system bin/"ps", "--version"
    assert_match "grep homebrew", shell_output("#{bin}/ps aux | grep homebrew")
  end
end
