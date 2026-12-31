class LittleCms2 < Formula
  desc "Color management engine supporting ICC profiles"
  homepage "https://www.littlecms.com/"
  # Ensure release is announced at https://sourceforge.net/p/lcms/mailman/lcms-user/
  # Ref: https://github.com/mm2/Little-CMS/issues/569#issuecomment-4414911319
  url "https://downloads.sourceforge.net/project/lcms/lcms/2.20/lcms2-2.20.tar.gz"
  sha256 "18ff5504fa9cc8a2b1f3591180d90ead16c8a2ea78e530523b46eab70e1ca6b9"
  license "MIT"
  version_scheme 1
  compatibility_version 1

  # The Little CMS website has been redesigned and there's no longer a
  # "Download" page we can check for releases. As of writing this, checking the
  # "Releases" blog posts seems to be our best option and we just have to hope
  # that the post URLs, headings, etc. maintain a consistent format.
  livecheck do
    url "https://www.littlecms.com/categories/releases/"
    regex(/Little\s*CMS\s+v?(\d+(?:\.\d+)+)\s+released/im)
  end

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "86265b1fb710650f026254eefe89d07144cbbdd088489a98ac81a4a5af87c8ca"
    sha256 wasm32_kandelo: "11f01f6337164deb32401f62285bba951f1c333c0b400e957627966dd55dd98d"
  end

  depends_on "jpeg-turbo"
  depends_on "libtiff"

  # Give Little CMS's configure Kandelo's shared library rules; see the patches.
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
    system "./configure", *std_configure_args
    system "make", "install"

    # Avoid rebuilding dependents that hard-code the prefix.
    inreplace lib/"pkgconfig/lcms2.pc", prefix, opt_prefix
  end

  test do
    system bin/"jpgicc", test_fixtures("test.jpg"), "out.jpg"
    assert_path_exists testpath/"out.jpg"
  end
end
