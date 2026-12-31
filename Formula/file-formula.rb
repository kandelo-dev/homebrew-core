# "File" is a reserved class name
class FileFormula < Formula
  desc "Utility to determine file types"
  homepage "https://darwinsys.com/file/"
  url "https://astron.com/pub/file/file-5.48.tar.gz"
  sha256 "ed14656883b23a364b4057c05595d93252da9bc473d30106519519d0da141283"
  license "BSD-2-Clause-Darwin"
  compatibility_version 1
  head "https://github.com/file/file.git", branch: "master"

  livecheck do
    url "https://astron.com/pub/file/"
    regex(/href=.*?file[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "76a4a15221dc60214b92e3f34322cb54bc29d1cca3f8711352b77a145da7122a"
    sha256 wasm32_kandelo: "4ae80e63a4c9226001cee863f9fcc20a99546579405c894571864d5a2f179085"
  end

  keg_only :provided_by_macos

  depends_on "libmagic"

  # Give file's configure Kandelo's shared library rules; see the patch.
  patch do
    file "Patches/libtool/configure-kandelo.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    ENV.prepend "LDFLAGS", "-L#{formula_opt_lib("libmagic")} -lmagic"

    system "./configure", *std_configure_args
    system "make", "install-exec", "file_DEPENDENCIES=", "file_LDADD=$(LDADD) -lm"
    system "make", "-C", "doc", "install-man1"
    rm_r lib
  end

  test do
    system bin/"file", test_fixtures("test.mp3")
  end
end
