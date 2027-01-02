class Portaudio < Formula
  desc "Cross-platform library for audio I/O"
  homepage "https://www.portaudio.com"
  url "https://files.portaudio.com/archives/pa_stable_v190700_20210406.tgz"
  version "19.7.0"
  sha256 "47efbf42c77c19a05d22e627d42873e991ec0c1357219c0d74ce6a2948cb2def"
  license "MIT"
  version_scheme 1
  compatibility_version 1
  head "https://github.com/PortAudio/portaudio.git", branch: "master"

  livecheck do
    url "https://files.portaudio.com/download.html"
    regex(/href=.*?pa[._-]stable[._-]v?(\d+)(?:[._-]\d+)?\.t/i)
    strategy :page_match do |page, regex|
      # Modify filename version (190700) to match formula version (19.7.0)
      page.scan(regex).map { |match| match[0].scan(/\d{2}/).map(&:to_i).join(".") }
    end
  end

  no_autobump! because: :incompatible_version_format

  depends_on "pkgconf" => :build

  # ALSA and JACK play sound through the Linux kernel. Kandelo plays it through
  # OSS's /dev/dsp, which PortAudio uses when it finds <sys/soundcard.h>.

  # Give PortAudio's configure Kandelo's shared library rules. It checks the
  # system again for C++, so it needs both; see the patches.
  patch do
    file "Patches/libtool/configure-kandelo.patch"
    type :unofficial
  end

  patch do
    file "Patches/libtool/configure-kandelo-cxx.patch"
    type :unofficial
  end

  # The C++ bindings have a configure of their own.
  patch do
    file "Patches/libtool/configure-kandelo.patch"
    directory "bindings/cpp"
    type :unofficial
  end

  patch do
    file "Patches/libtool/configure-kandelo-cxx.patch"
    directory "bindings/cpp"
    type :unofficial
  end

  deny_network_access!

  def install
    system "./configure", "--enable-mac-universal=no",
                          "--enable-cxx",
                          *std_configure_args
    system "make", "install"

    # Need 'pa_mac_core.h' to compile PyAudio
    include.install "include/pa_mac_core.h" if OS.mac?
  end

  test do
    (testpath/"test.c").write <<~C
      #include <stdio.h>
      #include "portaudio.h"

      int main() {
        printf("%s",Pa_GetVersionInfo()->versionText);
      }
    C

    (testpath/"test.cpp").write <<~CPP
      #include <iostream>
      #include "portaudiocpp/System.hxx"

      int main() {
        std::cout << portaudio::System::versionText();
      }
    CPP

    system ENV.cc, "test.c", "-I#{include}", "-L#{lib}", "-lportaudio", "-o", "test"
    system ENV.cxx, "test.cpp", "-I#{include}", "-L#{lib}", "-lportaudiocpp", "-o", "test_cpp"
    assert_match stable.version.to_s, shell_output("./test")
    assert_match stable.version.to_s, shell_output("./test_cpp")
  end
end
