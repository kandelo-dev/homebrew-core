class Gettext < Formula
  desc "GNU internationalization (i18n) and localization (l10n) library"
  homepage "https://www.gnu.org/software/gettext/"
  url "https://ftpmirror.gnu.org/gettext/gettext-1.0.tar.gz"
  mirror "https://ftp.gnu.org/gnu/gettext/gettext-1.0.tar.gz"
  sha256 "85d99b79c981a404874c02e0342176cf75c7698e2b51fe41031cf6526d974f1a"
  license all_of: [
    "GPL-3.0-or-later",
    "LGPL-2.1-or-later", # libintl, libasprintf
  ]
  compatibility_version 1

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "248d00e35d65d60b95bebb5b75079b6af19ce09119a4e36b91e396c99453deb1"
    sha256 wasm32_kandelo: "cc82a0b4a158906087a9eb2c57c0c721615c5aa3c2b3184f42736b478c424c05"
  end

  depends_on "json-c" # for spit
  depends_on "libunistring"

  uses_from_macos "curl" # for spit
  uses_from_macos "libxml2"
  uses_from_macos "ncurses"

  # KANDELO-REVISIT: depend on acl, as homebrew-core does on Linux, once
  # Kandelo's filesystems store the extended attributes that hold ACLs.

  # Give gettext's configure scripts Kandelo's shared library rules; see the
  # patches.
  patch do
    file "Patches/libtool/configure-kandelo.patch"
    directory "gettext-runtime"
    type :unofficial
  end

  patch do
    file "Patches/libtool/configure-kandelo-cxx.patch"
    directory "gettext-runtime"
    type :unofficial
  end

  patch do
    file "Patches/libtool/configure-kandelo.patch"
    directory "gettext-runtime/intl"
    type :unofficial
  end

  patch do
    file "Patches/libtool/configure-kandelo.patch"
    directory "gettext-runtime/libasprintf"
    type :unofficial
  end

  patch do
    file "Patches/libtool/configure-kandelo-cxx.patch"
    directory "gettext-runtime/libasprintf"
    type :unofficial
  end

  patch do
    file "Patches/libtool/configure-kandelo.patch"
    directory "gettext-tools"
    type :unofficial
  end

  patch do
    file "Patches/libtool/configure-kandelo-cxx.patch"
    directory "gettext-tools"
    type :unofficial
  end

  patch do
    file "Patches/libtool/configure-kandelo.patch"
    directory "libtextstyle"
    type :unofficial
  end

  # Let gettext's copies of gnulib find musl's locale names; see the patch.
  patch :p2 do
    file "Patches/m4/getlocalename_l-unsafe.patch"
    directory "gettext-runtime/gnulib-lib"
    type :unofficial
  end

  patch :p2 do
    file "Patches/m4/getlocalename_l-unsafe.patch"
    directory "gettext-runtime/intl/gnulib-lib"
    type :unofficial
  end

  patch :p2 do
    file "Patches/m4/getlocalename_l-unsafe.patch"
    directory "gettext-tools/gnulib-lib"
    type :unofficial
  end

  deny_network_access!

  def install
    # Workaround for newer Clang
    ENV.append_to_cflags "-Wno-incompatible-function-pointer-types" if DevelopmentTools.clang_build_version >= 1500

    # macOS iconv implementation is slightly broken since Sonoma.
    # upstream bug report, https://savannah.gnu.org/bugs/index.php?66541
    ENV["am_cv_func_iconv_works"] = "yes" if OS.mac? && MacOS.version >= :sequoia

    args = [
      "--with-libunistring-prefix=#{formula_opt_prefix("libunistring")}",
      "--disable-silent-rules",
      "--with-included-glib",
      "--with-included-libcroco",
      "--with-emacs",
      "--with-lispdir=#{elisp}",
      "--disable-java",
      "--disable-csharp",
      # Don't use VCS systems to create these archives
      "--without-git",
      "--without-cvs",
      "--without-xz",
    ]
    args << if OS.mac?
      # Ship libintl.h. Disabled on linux as libintl.h is provided by glibc
      # https://gcc-help.gcc.gnu.narkive.com/CYebbZqg/cc1-undefined-reference-to-libintl-textdomain
      # There should never be a need to install gettext's libintl.h on
      # GNU/Linux systems using glibc. If you have it installed you've borked
      # your system somehow.
      "--with-included-gettext"
    else
      "--with-libxml2-prefix=#{formula_opt_prefix("libxml2")}"
    end

    system "./configure", *std_configure_args, *args
    system "make"
    ENV.deparallelize # install doesn't support multiple make jobs
    system "make", "install"
  end

  test do
    system bin/"gettext", "test"
    assert_match "spit: missing --model option\n", shell_output("#{bin}/spit 2>&1", 1)
  end
end
