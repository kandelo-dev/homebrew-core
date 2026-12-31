class Libvmaf < Formula
  desc "Perceptual video quality assessment based on multi-method fusion"
  homepage "https://github.com/Netflix/vmaf"
  url "https://github.com/Netflix/vmaf/archive/refs/tags/v3.2.1.tar.gz"
  sha256 "5df7386911bc15fd1ca783132528748d219768ae4fc5f8e0b61184f041648092"
  license "BSD-2-Clause-Patent"
  compatibility_version 1

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "97388618eb8cbb962dd5f93faac2d22aa43b422c23539956ce8e7a44fffd5a7d"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo: "4cb56f7b7b5e03a0a8e65c59c6353a1ad933e2c6427873779f5687afbf82ad47"
  end

  depends_on "meson" => :build
  depends_on "ninja" => :build
  uses_from_macos "vim" => :build # needed for xxd

  on_intel do
    depends_on "nasm" => :build
  end

  # Fix "call to 'swap' is ambiguous" with Clang 23's libc++
  patch do
    url "https://github.com/Netflix/vmaf/commit/cf677baaa039723876fff8c2677164f25102e684.patch?full_index=1"
    sha256 "261442f8b4feacbc74f801e163720e2699e9cf679ee21d7b47af53574fde9d8a"
    type :cherry_pick
    resolves "https://github.com/Netflix/vmaf/issues/1616"
  end

  deny_network_access!

  def install
    # libvmaf compiles as strict C11 and turns the rest of the C library back
    # on only for the systems it lists. Kandelo's musl needs it as Linux's does.
    ENV.append_to_cflags "-D_GNU_SOURCE" unless OS.mac?

    system "meson", "setup", "build", "libvmaf", *std_meson_args
    system "meson", "compile", "-C", "build", "--verbose"
    system "meson", "install", "-C", "build"
    pkgshare.install "model"
  end

  test do
    (testpath/"test.c").write <<~C
      #include <libvmaf/libvmaf.h>
      int main() {
        return 0;
      }
    C

    flags = [
      "-I#{HOMEBREW_PREFIX}/include/libvmaf",
      "-L#{lib}",
    ]

    system ENV.cc, "test.c", "-o", "test", *flags
    system "./test"
  end
end
