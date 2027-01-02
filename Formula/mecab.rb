class Mecab < Formula
  desc "Yet another part-of-speech and morphological analyzer"
  homepage "https://taku910.github.io/mecab/"
  # Canonical url is https://drive.google.com/uc?export=download&id=0B4y35FiV1wh7cENtOXlicTFaRUE
  url "https://deb.debian.org/debian/pool/main/m/mecab/mecab_0.996.orig.tar.gz"
  sha256 "e073325783135b72e666145c781bb48fada583d5224fb2490fb6c1403ba69c59"
  license any_of: ["GPL-2.0-only", "LGPL-2.1-only", "BSD-3-Clause"]
  compatibility_version 1

  livecheck do
    url :homepage
    regex(/mecab[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "d9db4e11f63ac97dafc88b5a742daf84832f49465b4bfb1dede636b31073f6a4"
    sha256 wasm32_kandelo57: "79dbd77224dba390a60490978aaf54d267f647667f9aadb00c617985b2cd693d"
    sha256 wasm32_kandelo:   "fbbf7252f039ecef0526a760ad9c39f7ca828c9c19ec0b598cf58538f06e5f9c"
  end

  # Give MeCab's configure Kandelo's shared library rules. It checks the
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
    # Put dic files in HOMEBREW_PREFIX/lib instead of lib
    inreplace "mecab-config.in", "@libdir@/mecab/dic", HOMEBREW_PREFIX/"lib/mecab/dic"
    inreplace "mecabrc.in", "@prefix@/lib/mecab/dic", HOMEBREW_PREFIX/"lib/mecab/dic"

    # Help old config scripts identify arm64 linux
    args = ["--build=aarch64-unknown-linux-gnu"] if OS.linux? && Hardware::CPU.arm64?

    # MeCab uses the `register` keyword, which C++17 removed. GCC only warns
    # about it, but Clang, whose default is C++17, reports an error.
    ENV.cxx11 unless OS.mac?

    # Manually install etc files to avoid overwriting any existing files
    system "./configure", "--sysconfdir=#{etc}", *args, *std_configure_args
    system "make", "install", "sysconfdir=#{prefix}/etc"
    etc.install (prefix/"etc").children
  end

  post_install_steps do
    mkdir_p "{{HOMEBREW_PREFIX}}/lib/mecab/dic"
  end

  test do
    assert_equal "#{HOMEBREW_PREFIX}/lib/mecab/dic", shell_output("#{bin}/mecab-config --dicdir").chomp
    return unless OS.mac?

    require "utils/linkage"
    library = "/usr/lib/libiconv.2.dylib"
    assert Utils.binary_linked_to_library?(bin/"mecab", library), "No linkage with #{library}!"
  end
end
