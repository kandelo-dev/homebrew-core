class Modeset < Formula
  desc "Fluid simulation drawn with Kandelo's display and GL drivers"
  homepage "https://github.com/Automattic/kandelo"
  url "https://github.com/Automattic/kandelo/archive/refs/tags/v0.1.0.tar.gz"
  sha256 "a37dd0780a3f895aad6bdb1d1b94142d272b385507c757303616358f511ab354"
  license "GPL-2.0-or-later"
  compatibility_version 1

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "e5ab69e42997d76f07abe14c8cbe9c2bffb84bf943e3c5d9506df05fa3fafdea"
    sha256 wasm32_kandelo: "12e6815de4579b9f5d70929a94385e892a4cb41f7f414c548bcae15c9395c7f2"
  end

  depends_on "pkgconf" => :build
  depends_on "kandelo-gl"

  deny_network_access!

  def install
    # libdrm and gbm belong to Kandelo's C library.
    flags = Utils.safe_popen_read("pkgconf", "--cflags", "--libs", "libdrm", "gbm", "egl", "glesv2").split
    system ENV.cc, "-std=c11", "-D_DEFAULT_SOURCE", "programs/modeset.c", *flags, "-lm", "-o", "modeset"
    bin.install "modeset"
  end

  test do
    # Drawing needs a display that shows it, which a test does not have.
    assert_match version.major_minor.to_s, shell_output("#{bin}/modeset --version")
  end
end
