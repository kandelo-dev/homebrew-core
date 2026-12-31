class Lz4 < Formula
  desc "Extremely Fast Compression algorithm"
  homepage "https://lz4.github.io/lz4/"
  url "https://github.com/lz4/lz4/archive/refs/tags/v1.12.0.tar.gz"
  mirror "http://fresh-center.net/linux/misc/lz4-1.12.0.tar.gz"
  mirror "http://fresh-center.net/linux/misc/legacy/lz4-1.12.0.tar.gz"
  sha256 "90da509d3f0e5d4c6457ab1046a32c986a8e0785ab899086df1cffbcc2220954"
  license "BSD-2-Clause"
  compatibility_version 1
  head "https://github.com/lz4/lz4.git", branch: "dev"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "8db69f9ce430837652a7416005f61d1bbf6ba83cd7feb7633427328237d12442"
    sha256 wasm32_kandelo56: "c300be03ed4953930e5fc2a02e4e9af7e5d2aa76eae1e0b470ccd00b76e07d71"
  end

  depends_on "cmake" => :build

  deny_network_access!

  def install
    # lz4's makefiles define `install` only for the systems they name, and
    # Kandelo isn't one yet. POSIX_ENV is their own switch for it; every
    # system they name already sets it.
    system "make", "install", "PREFIX=#{prefix}", "POSIX_ENV=Yes"
    # Prevent dependents from hardcoding Cellar paths.
    inreplace lib/"pkgconfig/liblz4.pc", prefix, opt_prefix

    # We use CMake for package configuration files. These are currently needed to build `tiledb`.
    # The Makefile is used for everything else as official build system and installs multi-threaded CLI.
    ENV["DESTDIR"] = buildpath
    system "cmake", "-S", "build/cmake", "-B", "build",
                    "-DBUILD_SHARED_LIBS=ON",
                    "-DBUILD_STATIC_LIBS=ON", # for LZ4::lz4_static target
                    "-DLZ4_BUILD_CLI=OFF",
                    *std_cmake_args
    system "cmake", "--build", "build" # needed to run `--install` which rewrites build path in .cmake file
    system "cmake", "--install", "build"
    lib.install File.join(buildpath, lib, "cmake")
  end

  test do
    input = "testing compression and decompression"
    compressed = pipe_output(bin/"lz4", input)
    refute_empty compressed
    decompressed = pipe_output("#{bin}/lz4 -d", compressed)
    assert_equal decompressed, input

    # Make sure lz4 executable is built multi-threaded
    assert_match "multithread", shell_output("#{bin}/lz4 -V")
  end
end
