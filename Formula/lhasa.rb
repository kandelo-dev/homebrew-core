class Lhasa < Formula
  desc "LHA implementation to decompress .lzh and .lzs archives"
  homepage "https://fragglet.github.io/lhasa/"
  url "https://github.com/fragglet/lhasa/releases/download/v0.6.0/lhasa-0.6.0.tar.gz"
  sha256 "9840154367f73e9d9c3196f944a121ab4d398d84e921c8fe8fca8a931274aed7"
  license "ISC"
  compatibility_version 1

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "d0d72b6093f3c546b892282de1e89bf8874905e107d2ea8577903c87895c8731"
    sha256 wasm32_kandelo57: "3197fc36be4829a4d96ff68b5705cd1ea23f92c102e0dd61ec86c398d85c3a7b"
    sha256 wasm32_kandelo:   "a47a80a68740769c0283e53325e76161365d308da25337ba9a73d079e4ce624b"
  end

  head do
    url "https://github.com/fragglet/lhasa.git", branch: "master"

    depends_on "autoconf" => :build
    depends_on "automake" => :build
    depends_on "libtool" => :build
  end

  depends_on "pkgconf" => :build

  # Give Lhasa's configure Kandelo's shared library rules. It checks the
  # system again for C++, so it needs both; see the patches.
  patch do
    file "Patches/libtool/configure-kandelo.patch"
    type :unofficial
  end
  patch do
    file "Patches/libtool/configure-kandelo-cxx.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    configure = build.head? ? "./autogen.sh" : "./configure"

    system configure, "--prefix=#{prefix}"
    system "make", "install"
  end

  test do
    data = [
      %w[
        31002d6c68302d0400000004000000f59413532002836255050000865a060001666f6f0
        50050a4810700511400f5010000666f6f0a00
      ].join,
    ].pack("H*")

    pipe_output("#{bin}/lha x -", data)
    assert_equal "foo\n", (testpath/"foo").read
  end
end
