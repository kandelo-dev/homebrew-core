class Onigmo < Formula
  desc "Regular expressions library forked from Oniguruma"
  homepage "https://github.com/k-takata/Onigmo"
  url "https://github.com/k-takata/Onigmo/releases/download/Onigmo-6.2.0/onigmo-6.2.0.tar.gz"
  sha256 "c648496b5339953b925ebf44b8de356feda8d3428fa07dc1db95bfe2570feb76"
  license "BSD-2-Clause"
  compatibility_version 1
  head "https://github.com/k-takata/Onigmo.git", branch: "master"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "1ad55e844d4c15e7ad40427680ea029c285c74e97964eda6583d017264996209"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo57: "4c6b154dcfe28a609c0722b752469d865a26a0fc6e8ae8b8302b1c4343bfa4c8"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo:   "a7cb72f32fc77b50b1381ad254173d9267460e4684f27359a76f52b91d1fbe76"
  end

  # Give Onigmo's configure Kandelo's shared library rules; see the patch.
  patch do
    file "Patches/libtool/configure-kandelo.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    system "./configure", *std_configure_args
    system "make", "install"
  end

  test do
    assert_match(/#{prefix}/, shell_output("#{bin}/onigmo-config --prefix"))
  end
end
