class LldAT22 < Formula
  desc "LLVM Project Linker"
  homepage "https://lld.llvm.org/"
  url "https://github.com/llvm/llvm-project/releases/download/llvmorg-22.1.8/llvm-project-22.1.8.src.tar.xz"
  sha256 "922f1817a0df7b1489272d18134ee0087a8b068828f87ac63b9861b1a9965888"
  # The LLVM Project is under the Apache License v2.0 with LLVM Exceptions
  license "Apache-2.0" => { with: "LLVM-exception" }
  compatibility_version 1

  livecheck do
    formula "llvm@22"
  end

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "b9a1dcdc27526cefc0ccc9cf89ec00a4edcd338948788588e5dd0d5ee6e4a0a0"
    sha256 wasm32_kandelo: "9c3b385e9dadf3e635dc77fc50d9b2ec78e29e0feb64a8d7be521533142dd287"
  end

  keg_only :versioned_formula

  depends_on "cmake" => :build
  depends_on "llvm@22"
  depends_on "zstd"

  on_linux do
    depends_on "zlib-ng-compat"
  end

  deny_network_access!

  def install
    system "cmake", "-S", "lld", "-B", "build",
                    "-DBUILD_SHARED_LIBS=ON",
                    "-DCMAKE_INSTALL_RPATH=#{rpath}",
                    "-DLLD_BUILT_STANDALONE=ON",
                    "-DLLD_VENDOR=#{tap&.user}",
                    "-DLLVM_ENABLE_LTO=ON",
                    "-DLLVM_INCLUDE_TESTS=OFF",
                    "-DLLVM_USE_SYMLINKS=ON",
                    *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/wasm-ld --version")

    (testpath/"test.c").write <<~C
      #include <stdio.h>
      int main() {
        printf("hello, world!");
        return 0;
      }
    C

    # KANDELO-REVISIT: check that `-fuse-ld=lld` picks up LLD from PATH, as
    # upstream's formula does, once this LLD can link programs for Kandelo.
    # Only the system's can, so cc always uses that one. Link a module instead.
    (testpath/"add.c").write "int add(int a, int b) { return a + b; }"
    system ENV.cc, "-c", "add.c"
    system bin/"wasm-ld", "--no-entry", "--export=add", "add.o", "-o", "add.wasm"
    assert_match(/ T add$/, shell_output("#{formula_opt_bin("llvm@22")}/llvm-nm add.wasm"))

    system ENV.cc, "-v", "-fuse-ld=lld", "test.c", "-o", "test"
    assert_match "hello, world!", shell_output("./test")
  end
end
