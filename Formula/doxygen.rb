class Doxygen < Formula
  desc "Generate documentation for several programming languages"
  homepage "https://www.doxygen.nl/"
  url "https://doxygen.nl/files/doxygen-1.19.0.src.tar.gz"
  mirror "https://downloads.sourceforge.net/project/doxygen/rel-1.19.0/doxygen-1.19.0.src.tar.gz"
  sha256 "cc251f5cb22e567494d4438d4974fed676b89233bcbd1bcedc75fd5aff2a7f21"
  license "GPL-2.0-only"
  compatibility_version 1
  head "https://github.com/doxygen/doxygen.git", branch: "master"

  livecheck do
    url "https://www.doxygen.nl/download.html"
    regex(/href=.*?doxygen[._-]v?(\d+(?:\.\d+)+)[._-]src\.t/i)
  end

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "3bd3014c82bd534175ee140ebf1ccb6779551e2e44a681a246866cec397fa055"
    sha256 wasm32_kandelo56: "c3d12c68c3c33a958f2bdcb635fa868d877b1ce01e69d3a87aee88720869cc7c"
  end

  depends_on "bison" => :build
  depends_on "cmake" => :build
  depends_on "fmt"
  depends_on "spdlog"

  uses_from_macos "flex" => :build, since: :big_sur
  uses_from_macos "python" => :build
  uses_from_macos "sqlite"

  # Let doxygen's copy of ghc::filesystem compile on Kandelo; see the patch.
  patch do
    file "Patches/doxygen/filesystem-kandelo.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    # Remove bundled dependencies
    rm_r(%w[
      deps/fmt
      deps/spdlog
      deps/sqlite3
    ])

    args = %W[
      -DPython_EXECUTABLE=#{which("python3")}
      -Duse_sys_fmt=ON
      -Duse_sys_spdlog=ON
      -Duse_sys_sqlite3=ON
    ]

    system "cmake", "-S", ".", "-B", "build", *args, *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    system bin/"doxygen", "-g"
    system bin/"doxygen", "Doxyfile"
  end
end
