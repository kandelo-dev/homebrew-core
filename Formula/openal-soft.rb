class OpenalSoft < Formula
  desc "Implementation of the OpenAL 3D audio API"
  homepage "https://openal-soft.org/"
  url "https://openal-soft.org/openal-releases/openal-soft-1.25.2.tar.bz2"
  sha256 "1dbaac44e7579d5bc8847ca8db4b2e8b9fd3961041f35ee20def4958301e1089"
  license "LGPL-2.0-or-later"
  compatibility_version 1
  head "https://github.com/kcat/openal-soft.git", branch: "master"

  livecheck do
    url :homepage
    regex(/href=.*?openal-soft[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  keg_only :shadowed_by_macos, "macOS provides OpenAL.framework"

  depends_on "cmake" => :build
  depends_on "pkgconf" => :build

  on_macos do
    depends_on "llvm" => :build if DevelopmentTools.clang_build_version <= 1699
  end

  # Kandelo has none of Linux's sound systems (ALSA, PipeWire and PulseAudio).
  # OpenAL Soft plays through OSS's /dev/dsp there.

  fails_with :clang do
    build 1699
    cause "error: no member named 'join' in namespace 'std::ranges::views'"
  end

  # Don't take the address of a standard library function, which libc++ 23
  # refuses. Remove with the next release.
  patch do
    url "https://github.com/kcat/openal-soft/commit/7f9c6de1162b1d4604b9a2f8bcd6c53021566221.patch?full_index=1"
    sha256 "4de46e031b127353ac59990edf2e9147925ed20c4b6a9ad7e27503d23b199821"
    type :cherry_pick
  end

  deny_network_access!

  def install
    # Please don't re-enable example building. See:
    # https://github.com/Homebrew/homebrew/issues/38274
    args = %W[
      -DALSOFT_BACKEND_PORTAUDIO=OFF
      -DALSOFT_EXAMPLES=OFF
      -DCMAKE_INSTALL_RPATH=#{rpath}
    ]
    args += if OS.mac?
      %w[
        -DALSOFT_BACKEND_PULSEAUDIO=OFF
      ]
    else
      # Without the last option, a build with Clang stops at every function
      # called on the audio thread that Clang can't prove never blocks,
      # including libc++'s.
      %w[
        -DALSOFT_REQUIRE_OSS=ON
        -DHAVE_WFUNCTION_EFFECTS=OFF
      ]
    end

    system "cmake", "-S", ".", "-B", "build", *args, *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    (testpath/"test.c").write <<~C
      #include "AL/al.h"
      #include "AL/alc.h"
      int main() {
        ALCdevice *device;
        device = alcOpenDevice(0);
        alcCloseDevice(device);
        return 0;
      }
    C
    system ENV.cc, "test.c", "-o", "test", "-I#{include}", "-L#{lib}", "-lopenal"
    system "./test"
  end
end
