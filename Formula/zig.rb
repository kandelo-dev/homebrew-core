class Zig < Formula
  desc "Programming language designed for robustness, optimality, and clarity"
  homepage "https://ziglang.org/"
  url "https://ziglang.org/download/0.17.1/zig-0.17.1.tar.xz"
  sha256 "1e89bf06610b769a8c77676c6c8d54b093a0db60f4891f2f91014829012f0e24"
  license "MIT"
  compatibility_version 1

  livecheck do
    url "https://ziglang.org/download/"
    regex(/href=.*?zig[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "4feed3cfa0d05653e8983b7a8fd931df0c7985d499e1ce7c8dc3873e02eb6eda"
    sha256 wasm32_kandelo: "ef0c090dc5d44782c8ff67345464bb4c1827e8973ac5f3911b2796c45aa85aba"
  end

  depends_on "cmake" => :build
  depends_on "lld@22"
  depends_on "llvm@22"

  # Kandelo's own `file` doesn't know Mach-O.
  uses_from_macos "file-formula" => :test

  # NOTE: `z3` should be macOS-only dependency whenever we need to re-add
  on_macos do
    depends_on "zstd"
  end

  # https://github.com/Homebrew/homebrew-core/issues/209483
  skip_clean "lib/zig/libc/darwin/libSystem.tbd"

  # Force Zig to use the system libc++ on Darwin. Without this, the vendored
  # libc++ gives `zig` a private std::error_code category that disagrees with
  # libLLVM.dylib's, breaking comparisons across the boundary — e.g. `zig ar`
  # can't create new archives with ZIG_SHARED_LLVM=ON.
  # https://github.com/Homebrew/homebrew-core/issues/278849
  patch do
    file "Patches/zig/0.16.patch"
    type :unofficial
  end

  # Know Kandelo as a target; see the patches.
  patch do
    file "Patches/zig/kandelo-target.patch"
    type :unofficial
  end
  patch do
    file "Patches/zig/kandelo-link.patch"
    type :unofficial
  end
  patch do
    file "Patches/zig/kandelo-musl.patch"
    type :unofficial
  end

  # Fit the compiler in Kandelo's memory and stacks; see the patches.
  patch do
    file "Patches/zig/threads-by-address-space.patch"
    type :unofficial
  end
  patch do
    file "Patches/zig/nested-code-on-threads.patch"
    type :unofficial
  end

  # Build Zig itself on Kandelo; see the patches.
  patch do
    file "Patches/zig/first-stage-memory.patch"
    type :unofficial
  end
  patch do
    file "Patches/zig/kandelo-build.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    # KANDELO-REVISIT: drop this once Zig's first stage knows Kandelo. It is a
    # Wasm file with the names of the systems it knows. Name one of them, which
    # has the same C types and a name of the same length, Kandelo.
    zig1 = buildpath/"stage1/zig1.wasm"
    wasm = zig1.binread
    odie "Expected one system to rename in zig1.wasm!" if wasm.scan("fuchsia").length != 1
    zig1.binwrite wasm.sub("fuchsia", "kandelo")

    # Reduce max_rss to build on CI with less than 8GB memory available
    inreplace "build.zig", ".max_rss = 8_000_000_000,", ".max_rss = 6_900_000_000,"

    llvm = dep("llvm").to_formula
    if llvm.versioned_formula? && deps.any? { |dep| dep.name == "z3" }
      # Don't remove this check even if we're using a versioned LLVM
      # to avoid accidentally keeping it when not needed in the future.
      odie "`z3` dependency should be removed!"
    end

    # Workaround for https://github.com/Homebrew/homebrew-core/pull/141453#discussion_r1320821081.
    # This will likely be fixed upstream by https://github.com/ziglang/zig/pull/16062.
    unless OS.mac?
      ENV["NIX_LDFLAGS"] = ENV["HOMEBREW_RPATH_PATHS"].split(":")
                                                      .map { |p| "-rpath #{p}" }
                                                      .join(" ")
    end

    args = ["-DZIG_SHARED_LLVM=ON"]
    args << "-DZIG_TARGET_MCPU=#{Hardware.zig_cpu(ENV.effective_arch)}" if build.bottle?

    system "cmake", "-S", ".", "-B", "build", *args, *std_cmake_args
    if OS.mac?
      system "cmake", "--build", "build"
      system "cmake", "--install", "build"
    else
      # Zig builds itself in stages. The second one, zig2, goes through C, and
      # the last through LLVM, in one process that needs more than the 4GB a
      # Kandelo program can have. zig2 lacks commands that the last stage
      # doesn't need, so have it write the full compiler as C and build that in
      # its place.
      system "cmake", "--build", "build", "--target", "zig2"
      cp "build/config.zig", "build/config-full.zig"
      inreplace "build/config-full.zig", "pub const dev = .core;", "pub const dev = .full;"
      cp "build/zig2", "build/zig2-core"
      system "build/zig2-core", "build-exe", "-ofmt=c", "-lc", "-OReleaseSmall", "-fno-single-threaded",
             "--name", "zig2", "-femit-bin=build/zig2.c", "-target", "wasm32-kandelo-musl", "--zig-lib-dir", "lib",
             "--dep", "build_options", "-Mroot=src/main.zig", "-Mbuild_options=build/config-full.zig"
      system "cmake", "--build", "build", "--target", "zig2"

      # The language reference is left out: it runs examples that WebAssembly
      # doesn't support.
      system "build/zig2", "build", "--zig-lib=#{buildpath}/lib", "-Dno-langref", "-Dlib-files-only",
             "--prefix", prefix
      bin.install "build/zig2" => "zig"
    end
  end

  test do
    (testpath/"hello.zig").write <<~ZIG
      const std = @import("std");
      pub fn main(init: std.process.Init) !void {
          try std.Io.File.stdout().writeStreamingAll(init.io, "Hello, world!");
      }
    ZIG
    system bin/"zig", "build-exe", "hello.zig"
    assert_equal "Hello, world!", shell_output("./hello")

    arches = ["aarch64", "x86_64"]
    systems = ["macos", "linux"]
    arches.each do |arch|
      systems.each do |os|
        system bin/"zig", "build-exe", "hello.zig", "-target", "#{arch}-#{os}", "--name", "hello-#{arch}-#{os}"
        assert_path_exists testpath/"hello-#{arch}-#{os}"
        file_output = shell_output("file --brief hello-#{arch}-#{os}").strip
        if os == "linux"
          assert_match(/\bELF\b/, file_output)
          assert_match(/\b#{arch.tr("_", "-")}\b/, file_output)
        else
          assert_match(/\bMach-O\b/, file_output)
          expected_arch = arch
          expected_arch = "arm64" if arch == "aarch64"
          assert_match(/\b#{expected_arch}\b/, file_output)
        end
      end
    end

    # Kandelo isn't one of the systems above, so upstream's test that the
    # program for this system runs is left out. The first program did.

    # error: 'TARGET_OS_IPHONE' is not defined, evaluates to 0
    # https://github.com/ziglang/zig/issues/10377
    ENV.delete "CPATH"
    (testpath/"hello.c").write <<~C
      #include <stdio.h>
      int main() {
        fprintf(stdout, "Hello, world!");
        return 0;
      }
    C
    system bin/"zig", "cc", "hello.c", "-o", "hello-c"
    assert_equal "Hello, world!", shell_output("./hello-c")

    # Regression test for `zig ar` creating a new archive.
    # https://github.com/Homebrew/homebrew-core/issues/278849
    system bin/"zig", "cc", "-c", "hello.c", "-o", "hello.o"
    system bin/"zig", "ar", "rcs", "test.a", "hello.o"
    assert_path_exists testpath/"test.a"

    return unless OS.mac?

    # Guards against `zig` vendoring its own libc++. Before removing,
    # confirm the binary has no private libc++ of its own.
    # https://github.com/Homebrew/homebrew-core/issues/278849
    require "utils/linkage"
    library = "/usr/lib/libc++.1.dylib"
    assert Utils.binary_linked_to_library?(bin/"zig", library), "No linkage with #{library}!"
  end
end
