class Tllist < Formula
  desc "C header file only implementation of a typed linked list"
  homepage "https://codeberg.org/dnkl/tllist"
  url "https://codeberg.org/dnkl/tllist/releases/download/1.1.0/tllist-1.1.0.tar.gz"
  sha256 "a1f0ce0dc4fcb4ce59c37202a1d914c853a8bd2d7c5d57d623b15a8dd9778767"
  license "MIT"
  compatibility_version 1

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "19307d0d48ed169c5c46538fbd0d82899800d596b6e1cda686308ab73321da9e"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo: "8c299f48d8ce25cb0ff9034285fa5877877d2b5944352a02fdf8d12ffba844ab"
  end

  depends_on "meson" => :build
  depends_on "ninja" => :build

  deny_network_access!

  def install
    system "meson", "setup", "build", *std_meson_args
    system "meson", "compile", "-C", "build", "--verbose"
    system "meson", "install", "-C", "build"
  end

  test do
    (testpath/"test.c").write <<~C
      #include <stdio.h>
      #include <tllist.h>

      int main() {
        tll(int) an_integer_list = tll_init();

        tll_push_back(an_integer_list, 4711);
        tll_push_back(an_integer_list, 1234);

        printf("%zu", tll_length(an_integer_list));
      }
    C

    system ENV.cc, "test.c", "-I#{include}", "-o", "test"

    assert_equal "2", shell_output("./test")
  end
end
