class Simdjson < Formula
  desc "SIMD-accelerated C++ JSON parser"
  homepage "https://simdjson.org"
  url "https://github.com/simdjson/simdjson/archive/refs/tags/v5.6.1.tar.gz"
  sha256 "376812f4f80689f085514720f69196fb22a8db839eb64e77c6b8f1e5bd63e742"
  license "Apache-2.0"
  compatibility_version 7
  head "https://github.com/simdjson/simdjson.git", branch: "master"

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "6435220b3e371adb2916248add7328e5d2723fd05ac7ce430674cac76fba0503"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo: "90c4376ce395179ab90d0946a1237d87099dcd93d198a2765470758dab0f3af5"
  end

  depends_on "cmake" => :build

  deny_network_access!

  def install
    # The static library reuses the shared library's precompiled header, which
    # Clang accepts only when both are compiled with -fPIC, as macOS always is.
    system "cmake", "-S", ".", "-B", "build",
                    "-DBUILD_SHARED_LIBS=ON",
                    "-DCMAKE_POSITION_INDEPENDENT_CODE=ON",
                    "-DSIMDJSON_BUILD_STATIC_LIB=ON",
                    *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    (testpath/"test.json").write({ name: "Homebrew", isNull: nil }.to_json)
    (testpath/"test.cpp").write <<~CPP
      #include <iostream>
      #include <simdjson.h>
      int main(void) {
        simdjson::dom::parser parser;
        simdjson::dom::element json = parser.load("test.json");
        std::cout << json["name"] << std::endl;
      }
    CPP

    system ENV.cxx, "test.cpp", "-std=c++11",
           "-I#{include}", "-L#{lib}", "-lsimdjson", "-o", "test"
    assert_equal "\"Homebrew\"\n", shell_output("./test")
  end
end
