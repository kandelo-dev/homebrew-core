class Nasm < Formula
  desc "Netwide Assembler (NASM) is an 80x86 assembler"
  homepage "https://www.nasm.us/"
  url "https://www.nasm.us/pub/nasm/releasebuilds/3.02/nasm-3.02.tar.xz"
  sha256 "87336eba53b4acfe917424ab5d500d2b0054d9f5148d35c2273ccf2cfb712f0d"
  license "BSD-2-Clause"
  compatibility_version 1

  livecheck do
    url "https://www.nasm.us/pub/nasm/releasebuilds/"
    regex(%r{href=.*?v?(\d+(?:\.\d+)+)/?["' >]}i)
  end

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "a3d240c7c3f2f7e33cedfbad97f9ee823133f8bdb99cea8f0a847b756a12c2c6"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo57: "d464accd66465b8301c5afde17fd07c9bfdd10c8afae08bb092239be68ff13b7"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo:   "9c0a690dca1f2f65d717a78b47fa6a384d531829fa9178042b23a2204134c34a"
  end

  head do
    url "https://github.com/netwide-assembler/nasm.git", branch: "master"

    depends_on "asciidoc" => :build
    depends_on "autoconf" => :build
    depends_on "automake" => :build
    depends_on "xmlto" => :build
  end

  deny_network_access!

  def install
    system "./autogen.sh" if build.head?
    system "./configure", "--prefix=#{prefix}"
    system "make", "manpages" if build.head?
    system "make", "install"
  end

  test do
    (testpath/"foo.s").write <<~ASM
      mov eax, 0
      mov ebx, 0
      int 0x80
    ASM

    system bin/"nasm", "foo.s"
    code = File.open("foo", "rb") { |f| f.read.unpack("C*") }
    expected = [0x66, 0xb8, 0x00, 0x00, 0x00, 0x00, 0x66, 0xbb,
                0x00, 0x00, 0x00, 0x00, 0xcd, 0x80]
    assert_equal expected, code
  end
end
