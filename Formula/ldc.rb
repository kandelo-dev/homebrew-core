class Ldc < Formula
  desc "Portable D programming language compiler"
  homepage "https://wiki.dlang.org/LDC"
  url "https://github.com/ldc-developers/ldc/releases/download/v1.43.0/ldc-1.43.0-src.tar.gz"
  sha256 "d655aad0daf0ce9a17b2ffffb947bb79ec6968bc7fb88bc918316dbe78c616e7"
  license "BSD-3-Clause"
  compatibility_version 1
  head "https://github.com/ldc-developers/ldc.git", branch: "master"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "d4674074baaf5403e04047e0a0d595a37285aaaa39fb4a50999a80853069cd95"
    sha256 wasm32_kandelo: "f8aa042b721267e9f87893f39da960a9aa8a8350abc78307f668d5d9512e9f7f"
  end

  depends_on "cmake" => :build
  depends_on "pkgconf" => :build
  depends_on "lld" => :test
  depends_on "llvm"

  resource "ldc-bootstrap" do
    on_macos do
      on_arm do
        url "https://github.com/ldc-developers/ldc/releases/download/v1.42.0/ldc2-1.42.0-osx-arm64.tar.xz"
        sha256 "7a68e21c5305766a74f4736cc891a7942db7842a9226623209504bc85c701382"
      end
      on_intel do
        url "https://github.com/ldc-developers/ldc/releases/download/v1.42.0/ldc2-1.42.0-osx-x86_64.tar.xz"
        sha256 "3d3d4283c2f0856f65aca4af3c1e14d25f12619808893ca755ea6f088508503e"
      end
    end
    on_linux do
      # LDC has no compiler for Kandelo to download, so this one was built from
      # 1.43.0 on another system, in this repository's GitHub Actions.
      url "https://github.com/kandelo-dev/homebrew-core/releases/download/ldc-1.43.0-kandelo/ldc2-1.43.0-kandelo-wasm32.tar.xz"
      sha256 "c02553c1b8f08af86e57cdd96650afecf3206cf014499364d84b5c14a45c729b"
      on_arm do
        url "https://github.com/ldc-developers/ldc/releases/download/v1.42.0/ldc2-1.42.0-linux-aarch64.tar.xz"
        sha256 "687707c3e20ff910528eb2d92f27a98cb0960284de3b026e6bf20284ac1c8511"
      end
      on_intel do
        url "https://github.com/ldc-developers/ldc/releases/download/v1.42.0/ldc2-1.42.0-linux-x86_64.tar.xz"
        sha256 "a7bc9c956138f558cadf9c962352f59d41c80df6eb3ae3f8039f25be14a69303"
      end
    end
  end

  # Let LDC compile programs for Kandelo, and run there; see the patch.
  patch do
    file "Patches/ldc/kandelo.patch"
    type :unofficial
  end

  # Keep D's and C++'s exceptions apart in one program; see the patch.
  patch do
    file "Patches/ldc/wasm-eh.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    (buildpath/"ldc-bootstrap").install resource("ldc-bootstrap")

    llvm = dep("llvm")
    args = %W[
      -DCMAKE_INSTALL_RPATH=#{rpath}
      -DD_COMPILER=#{buildpath}/ldc-bootstrap/bin/ldmd2
      -DINCLUDE_INSTALL_DIR=#{include}/dlang/ldc
      -DLLVM_ROOT_DIR=#{llvm.opt_prefix}
      -DCOMPILER_RT_BASE_DIR=#{llvm.opt_lib}/clang
    ]

    system "cmake", "-S", ".", "-B", "build", *args, *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    (testpath/"test.d").write <<~D
      import std.stdio;
      void main() {
        writeln("Hello, world!");
      }
    D
    system bin/"ldc2", "test.d"
    assert_match "Hello, world!", shell_output("./test")
    lld_bin = dep("lld").opt_bin
    with_env(PATH: "#{lld_bin}:#{ENV["PATH"]}") do
      system bin/"ldc2", "-flto=thin", "--linker=lld", "test.d"
      assert_match "Hello, world!", shell_output("./test")
      system bin/"ldc2", "-flto=full", "--linker=lld", "test.d"
      assert_match "Hello, world!", shell_output("./test")
    end
    system bin/"ldmd2", "test.d"
    assert_match "Hello, world!", shell_output("./test")
  end
end
