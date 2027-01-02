class Faad2 < Formula
  desc "ISO AAC audio decoder compatibility shim"
  homepage "https://freewareadvancedaudio.github.io"
  url "https://github.com/FreewareAdvancedAudio/faad2/archive/refs/tags/2.12.1.tar.gz"
  sha256 "f592b3c11d0d7dc11bf43db9acd93884e115a2e6b98c2d39a335f984776cfa7b"
  license "GPL-2.0-or-later"
  compatibility_version 2

  depends_on "cmake" => :build
  depends_on "pkgconf" => [:build, :test]
  depends_on "faac"

  deny_network_access!

  def install
    system "cmake", "-S", ".", "-B", "build", "-DFAAC_USE_BUNDLED_SOURCE=OFF", *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    assert_path_exists lib/shared_library("libfaad_drm", 2)

    (testpath/"test.c").write <<~C
      #include <neaacdec.h>

      int main(void)
      {
        NeAACDecHandle h = NeAACDecOpen();
        if (!h) return 1;
        NeAACDecClose(h);
        return 0;
      }
    C
    ENV.prepend_path "PKG_CONFIG_PATH", lib/"pkgconfig"
    flags = shell_output("pkgconf --cflags --libs faad2").chomp.split
    system ENV.cc, "test.c", "-o", "test", *flags, "-Wl,-rpath,#{lib}"
    system "./test"
  end
end
