class Argon2 < Formula
  desc "Password hashing library and CLI utility"
  homepage "https://github.com/P-H-C/phc-winner-argon2"
  url "https://github.com/P-H-C/phc-winner-argon2/archive/refs/tags/20190702.tar.gz"
  sha256 "daf972a89577f8772602bf2eb38b6a3dd3d922bf5724d45e7f9589b5e830442c"
  license any_of: ["CC0-1.0", "Apache-2.0"]
  compatibility_version 1
  head "https://github.com/P-H-C/phc-winner-argon2.git", branch: "master"

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "08642f0809f1847d116680ccf0d551adae4536c9db87446e64711dbcd73504bd"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo57: "4174f5ac6387901eed85ffd200fcd35109244989b3f6c7f00a19d46e6c54a904"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo:   "889f8d37ee15d5ebb7606a1ef5c5c0e186950c3503c6ba737b8aa5aa00befcfc"
  end

  deny_network_access!

  def install
    args = %W[PREFIX=#{prefix} ARGON2_VERSION=#{version} LIBRARY_REL=lib]
    # The Makefile knows how to link a shared library only on systems it
    # names. Kandelo takes the same flags as Linux.
    args << "KERNEL_NAME=Linux" unless OS.mac?

    system "make", *args
    system "make", "test", *args
    system "make", "install", *args
    doc.install "argon2-specs.pdf"
  end

  test do
    output = pipe_output("#{bin}/argon2 somesalt -t 2 -m 16 -p 4", "password", 0)
    assert_match "c29tZXNhbHQ$IMit9qkFULCMA/ViizL57cnTLOa5DiVM9eMwpAvPw", output
  end
end
