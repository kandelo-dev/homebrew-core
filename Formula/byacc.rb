class Byacc < Formula
  desc "(Arguably) the best yacc variant"
  homepage "https://invisible-island.net/byacc/"
  url "https://invisible-mirror.net/archives/byacc/byacc-20260126.tgz"
  sha256 "b618c5fb44c2f5f048843db90f7d1b24f78f47b07913c8c7ba8c942d3eb24b00"
  license :public_domain
  compatibility_version 1

  livecheck do
    url "https://invisible-mirror.net/archives/byacc/"
    regex(/href=.*?byacc[._-]v?(\d{6,8})\.t/i)
  end

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "f06d0f2a96b9e20d1a5b82a72ee7dfc1e16001281ee8f646443696f8cdd2bb7f"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo: "bcc7f923f35952fae4c2ebd06085381a0243dd3ef4df8250aa3829d4d9f42ca8"
  end

  deny_network_access!

  def install
    # KANDELO-REVISIT: byacc's configure looks up the host and target types
    # separately from the build type Homebrew gives it on Kandelo, and its
    # config.sub doesn't know Kandelo. Drop this once GNU config recognises
    # Kandelo and byacc ships that copy.
    ENV["ac_cv_host"] = ENV["ac_cv_target"] = ENV["ac_cv_build"]

    system "./configure", "--disable-debug", "--disable-dependency-tracking",
                          "--program-prefix=b", "--prefix=#{prefix}", "--man=#{man}"
    system "make", "install"
  end

  test do
    system bin/"byacc", "-V"
  end
end
