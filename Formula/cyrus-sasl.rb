class CyrusSasl < Formula
  desc "Simple Authentication and Security Layer"
  homepage "https://www.cyrusimap.org/sasl/"
  url "https://github.com/cyrusimap/cyrus-sasl/releases/download/cyrus-sasl-2.1.28/cyrus-sasl-2.1.28.tar.gz"
  mirror "http://fresh-center.net/linux/misc/cyrus-sasl-2.1.28.tar.gz"
  sha256 "7ccfc6abd01ed67c1a0924b353e526f1b766b21f42d4562ee635a8ebfc5bb38c"
  license "BSD-3-Clause-Attribution"
  compatibility_version 1

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "b6730006a9e74c9e670d2b275adba0b4ca7671ca269df1b9696cd7881938aa27"
    sha256 wasm32_kandelo: "974fd40e61e3e9938df5bfc968b143f3ea13ee85a8620802b22c2786deaf8be2"
  end

  head do
    url "https://github.com/cyrusimap/cyrus-sasl.git", branch: "master"

    depends_on "autoconf" => :build
    depends_on "automake" => :build
    depends_on "libtool" => :build
  end

  keg_only :provided_by_macos

  depends_on "krb5"
  depends_on "openssl@4"

  uses_from_macos "libxcrypt"

  # Give cyrus-sasl's configure Kandelo's shared library rules; see the patch.
  patch do
    file "Patches/libtool/configure-kandelo.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    # Workaround for missing time.h. Fixed upstream but backport would require autotools deps
    # https://github.com/cyrusimap/cyrus-sasl/commit/266f0acf7f5e029afbb3e263437039e50cd6c262
    # Also force C standard on newer GCC to avoid build failures
    if build.stable?
      odie "Remove workarounds!" if version > "2.1.28"
      ENV.append_to_cflags "-include time.h"
      if ENV.compiler.to_s.start_with?("gcc") && DevelopmentTools.gcc_version(ENV.compiler) >= 15
        ENV.append "CFLAGS", "-std=gnu17"
      end
      # md5.c passes pointers of other types, which newer Clang rejects.
      ENV.append_to_cflags "-Wno-incompatible-pointer-types" if DevelopmentTools.clang_build_version >= 2300
    end

    args = %w[
      --disable-macos-framework
      --disable-sample
      --disable-silent-rules
    ]

    configure = build.head? ? "./autogen.sh" : "./configure"
    system configure, *args, *std_configure_args
    system "make", "install"
  end

  test do
    (testpath/"test.cpp").write <<~CPP
      #include <sasl/saslutil.h>
      #include <assert.h>
      #include <stdio.h>
      int main(void) {
        char buf[123] = "\\0";
        unsigned len = 0;
        int ret = sasl_encode64("Hello, world!", 13, buf, sizeof buf, &len);
        assert(ret == SASL_OK);
        printf("%u %s", len, buf);
        return 0;
      }
    CPP

    system ENV.cxx, "-o", "test", "test.cpp", "-I#{include}", "-L#{lib}", "-lsasl2"
    assert_equal "20 SGVsbG8sIHdvcmxkIQ==", shell_output("./test")
  end
end
