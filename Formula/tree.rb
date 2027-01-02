class Tree < Formula
  desc "Display directories as trees (with optional color/HTML output)"
  homepage "https://oldmanprogrammer.net/source.php?dir=projects/tree"
  url "https://github.com/Old-Man-Programmer/tree/archive/refs/tags/2.3.2.tar.gz"
  sha256 "22cf32e84e3eb508d97a9e991c2c3cc006b9dcf4afed201d96311c5c57d08fcf"
  license "GPL-2.0-or-later"
  compatibility_version 1

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "adb16671149dd31ef6785e5e245408582ceb07a3c98e8506c0f93b23828f7fcf"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo57: "99713afdf92f346755c907deec2e84b75e8ed697dbf86bdb57a4b4fabce3ee6d"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo:   "2ac30efacfb838b5acb7d35f54de0b7991d28d76407805f3b4530eeb79466445"
  end

  deny_network_access!

  def install
    system "make", "install", "PREFIX=#{prefix}", "MANDIR=#{man}"
  end

  test do
    system bin/"tree", prefix
  end
end
