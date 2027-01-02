class Mg < Formula
  desc "Small Emacs-like editor"
  homepage "https://github.com/ibara/mg"
  url "https://github.com/ibara/mg/releases/download/mg-7.3/mg-7.3.tar.gz"
  sha256 "1fd52feed9a96b93ef16c28ec4ff6cb25af85542ec949867bffaddee203d1e95"
  license all_of: [:public_domain, "ISC", "BSD-2-Clause", "BSD-3-Clause", "BSD-4-Clause"]

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    rebuild 1
    manifest_sha256 "7665d1404fa0a306ec115c1e17a1e0b922c483ed2d7c26ed39e23694d3649c91"
    sha256 wasm32_kandelo57: "342748a61c50a5cfaada7e93b38ac0b077f4d34a3052c6af9e3b2664f080d1b4"
  end

  uses_from_macos "ncurses"

  # Choose Kandelo's headers; see the patch.
  patch do
    file "Patches/mg/kandelo.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    system "./configure", "--prefix=#{prefix}",
                          "--mandir=#{man}"
    system "make"
    system "make", "install"
  end

  test do
    require "pty"
    PTY.spawn({ "TERM" => "xterm" }, bin/"mg", "test") do |r, w, pid|
      sleep 1
      w.write "brew\n\u0018\u0003y"
      r.read
    rescue Errno::EIO
      # GNU/Linux raises EIO when read is done on closed pty
    ensure
      r.close
      w.close
      Process.wait(pid)
    end
    assert_equal "brew\n", (testpath/"test").read
  end
end
