class Libnghttp2 < Formula
  desc "HTTP/2 C Library"
  homepage "https://nghttp2.org/"
  url "https://github.com/nghttp2/nghttp2/releases/download/v1.72.0/nghttp2-1.72.0.tar.gz"
  mirror "http://fresh-center.net/linux/www/nghttp2-1.72.0.tar.gz"
  # this http mirror is for user to install from the source when https not working for them
  # see discussions in here, https://github.com/Homebrew/homebrew-core/pull/133078#discussion_r1221941917
  sha256 "443b05d6cae9ffe934257d350c6fb93a68d0a082503f09030a08f4b32d798dcd"
  license "MIT"
  compatibility_version 1

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "9b9896f1065979329cb5d3f6d9cf23b20428da11eeafa36e447ae8a70e3d5fa9"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo: "5ee6219e7b1eb4a36bfcaa31f52750cc77edf407d504082be1934f69b54c0e4d"
  end

  head do
    url "https://github.com/nghttp2/nghttp2.git", branch: "master"

    depends_on "autoconf" => :build
    depends_on "automake" => :build
    depends_on "libtool" => :build
  end

  depends_on "pkgconf" => :build

  # These used to live in `nghttp2`.
  link_overwrite "include/nghttp2"
  link_overwrite "lib/libnghttp2.a"
  link_overwrite "lib/libnghttp2.dylib"
  link_overwrite "lib/libnghttp2.14.dylib"
  link_overwrite "lib/libnghttp2.so"
  link_overwrite "lib/libnghttp2.so.14"
  link_overwrite "lib/pkgconfig/libnghttp2.pc"

  # Give nghttp2's configure Kandelo's shared library rules. It checks the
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
    system "autoreconf", "--force", "--install", "--verbose" if build.head?
    system "./configure", "--enable-lib-only", *std_configure_args
    system "make", "-C", "lib"
    system "make", "-C", "lib", "install"
  end

  test do
    (testpath/"test.c").write <<~C
      #include <nghttp2/nghttp2.h>
      #include <stdio.h>

      int main() {
        nghttp2_info *info = nghttp2_version(0);
        printf("%s", info->version_str);
        return 0;
      }
    C

    system ENV.cc, "test.c", "-I#{include}", "-L#{lib}", "-lnghttp2", "-o", "test"
    assert_equal version.to_s, shell_output("./test")
  end
end
