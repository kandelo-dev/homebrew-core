class Libpaper < Formula
  desc "Library for handling paper characteristics"
  homepage "https://github.com/rrthomas/libpaper"
  url "https://github.com/rrthomas/libpaper/releases/download/v2.3.1/libpaper-2.3.1.tar.gz"
  sha256 "4620df57f6c9f1c95f80da63c556cb01ffbb57a77ee123f744cf97cd65f5aa84"
  license "LGPL-2.1-or-later"
  compatibility_version 1

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "86bee7180c7c1ae8db7f79087ecab81563170d51f90ca93c20d82e928f63693c"
    sha256 wasm32_kandelo56: "3071db40e651d60fda99529480b1f08c45ce9690e8db41f2a288f8a9c4f3b543"
  end

  depends_on "help2man" => :build

  # Give libpaper's configure Kandelo's shared library rules; see the patch.
  patch do
    file "Patches/libtool/configure-kandelo.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    system "./configure", *std_configure_args, "--sysconfdir=#{etc}"
    system "make", "install"
  end

  test do
    assert_match "A4: 210x297 mm", shell_output("#{bin}/paper --all")
    assert_match "paper #{version}", shell_output("#{bin}/paper --version")

    (testpath/"test.c").write <<~C
      #include <paper.h>
      int main()
      {
        enum paper_unit unit;
        int ret = paperinit();
        return 0;
      }
    C
    system ENV.cc, "test.c", "-I#{include}", "-L#{lib}", "-lpaper", "-o", "test"
    system "./test"
  end
end
