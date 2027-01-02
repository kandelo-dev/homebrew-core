class Libunistring < Formula
  desc "C string library for manipulating Unicode strings"
  homepage "https://www.gnu.org/software/libunistring/"
  url "https://ftpmirror.gnu.org/libunistring/libunistring-1.5.tar.gz"
  mirror "https://ftp.gnu.org/gnu/libunistring/libunistring-1.5.tar.gz"
  mirror "http://ftp.gnu.org/gnu/libunistring/libunistring-1.5.tar.gz"
  sha256 "5b0ecd46cbf225375f20ab4056197e66a7ac590e2684c069af407ae3383c9d81"
  license any_of: ["GPL-2.0-or-later", "LGPL-3.0-or-later"]
  revision 1
  compatibility_version 1

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "9ca5379cbe057604e74ff6ef741f3d0031e3bba2dfa668281c8c4ff24c3943e9"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo57: "23760bb918ad1a961a962f78cf05e7a9f29f7f3818fd0dd508c72a157d4fa8be"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo:   "a5cb030f13362d4ba0758c41ecf81c9021d5fc1059bc54d3887d83fe9023f10f"
  end

  # Give libunistring's configure Kandelo's shared library rules; see the patch.
  patch do
    file "Patches/libtool/configure-kandelo.patch"
    type :unofficial
  end

  # Let gnulib find musl's locale names on Kandelo; see the patch.
  patch do
    file "Patches/libunistring/getlocalename_l-unsafe.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    # macOS iconv implementation is slightly broken since Sonoma.
    # This is also why we skip `make check`.
    # https://github.com/coreutils/gnulib/commit/bab130878fe57086921fa7024d328341758ed453
    # https://savannah.gnu.org/bugs/?65686
    use_iconv_workaround = OS.mac? && MacOS.version >= :sonoma
    ENV["am_cv_func_iconv_works"] = "yes" if use_iconv_workaround
    system "./configure", "--disable-silent-rules", *std_configure_args
    system "make"
    system "make", "check" unless use_iconv_workaround
    system "make", "install"
  end

  test do
    (testpath/"test.c").write <<~C
      #include <uniname.h>
      #include <unistdio.h>
      #include <unistr.h>
      #include <stdlib.h>
      int main (void) {
        uint32_t s[2] = {};
        uint8_t buff[12] = {};
        if (u32_uctomb (s, unicode_name_character ("BEER MUG"), sizeof s) != 1) abort();
        if (u8_sprintf (buff, "%llU", s) != 4) abort();
        printf ("%s\\n", buff);
        return 0;
      }
    C
    system ENV.cc, "test.c", "-I#{include}", "-L#{lib}", "-lunistring",
                   "-o", "test"
    assert_equal "🍺", shell_output("./test").chomp
  end
end
