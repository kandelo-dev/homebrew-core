class Dav1d < Formula
  desc "AV1 decoder targeted to be small and fast"
  homepage "https://code.videolan.org/videolan/dav1d"
  url "https://code.videolan.org/videolan/dav1d/-/archive/1.6.0/dav1d-1.6.0.tar.bz2"
  sha256 "5df52713ac44bb3465aa423ff6000974a783ff09d6b0bff4099488ea30bdc061"
  license "BSD-2-Clause"
  compatibility_version 1

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "f9137443cf8f26deeec5b15eed5027849d6fbc843efd07205732fbb3eaf31fe1"
    sha256 wasm32_kandelo56: "b9fa92da655e1986ed49f12e0741ac46d3bebccb8a9677f93ddc303f3459997e"
  end

  depends_on "meson" => :build
  depends_on "ninja" => :build

  on_intel do
    depends_on "nasm" => :build
  end

  resource "homebrew-00000000.ivf", :test do
    url "https://code.videolan.org/videolan/dav1d-test-data/raw/1.1.0/8-bit/data/00000000.ivf"
    sha256 "52b4351f9bc8a876c8f3c9afc403d9e90f319c1882bfe44667d41c8c6f5486f3"
  end

  deny_network_access!

  def install
    # dav1d compiles as strict C99 and turns the rest of the C library back on
    # only for the systems it lists. Kandelo's musl needs it as Linux's does.
    ENV.append_to_cflags "-D_GNU_SOURCE" unless OS.mac?

    system "meson", "setup", "build", *std_meson_args
    system "meson", "compile", "-C", "build", "--verbose"
    system "meson", "install", "-C", "build"
  end

  test do
    testpath.install resource("homebrew-00000000.ivf")
    system bin/"dav1d", "-i", testpath/"00000000.ivf", "-o", testpath/"00000000.md5"

    assert_path_exists (testpath/"00000000.md5")
    assert_match "0b31f7ae90dfa22cefe0f2a1ad97c620", (testpath/"00000000.md5").read
  end
end
