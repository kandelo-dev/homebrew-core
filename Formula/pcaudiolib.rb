class Pcaudiolib < Formula
  desc "Portable C Audio Library"
  homepage "https://github.com/espeak-ng/pcaudiolib"
  url "https://github.com/espeak-ng/pcaudiolib/releases/download/1.3/pcaudiolib-1.3.tar.gz"
  sha256 "e8bd15f460ea171ccd0769ea432e188532a7fb27fa73ec2d526088a082abaaad"
  license "GPL-3.0-or-later"
  compatibility_version 1

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "9636c2d891b3cd06d3141e161e88bfd5a93908e2d18f34126489e1e2020ecfd8"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo57: "e219897fbc7a1ec3f9be3d66d421a8e897b055b2c960bb6a6945014386f8a6ec"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo:   "3740bf07978099f9be9267e0e729ce513cac10eba0c37273d495ae75e2e6863e"
  end

  head do
    url "https://github.com/espeak-ng/pcaudiolib.git", branch: "master"

    depends_on "autoconf" => :build
    depends_on "automake" => :build
    depends_on "libtool" => :build
  end

  depends_on "pkgconf" => :build

  # ALSA is the Linux kernel's sound interface, and PulseAudio plays through
  # it. Kandelo has neither: it plays sound through OSS's /dev/dsp, which
  # pcaudiolib uses when it finds <sys/soundcard.h>.

  # Give pcaudiolib's configure Kandelo's shared library rules; see the patch.
  patch do
    file "Patches/libtool/configure-kandelo.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    system "./autogen.sh" if build.head?
    system "./configure", "--disable-silent-rules", *std_configure_args
    system "make", "install"
  end

  test do
    (testpath/"test.c").write <<~C
      #include <stdio.h>
      #include <pcaudiolib/audio.h>

      int main() {
        struct audio_object *my_audio = create_audio_device_object(NULL, "test", "test");
        int error = audio_object_open(my_audio, AUDIO_OBJECT_FORMAT_S16LE, 22050, 1);
        if (error != 0)
          printf("audio_object_open error: %s", audio_object_strerror(my_audio, error));
        audio_object_close(my_audio);
        audio_object_destroy(my_audio);
        return error;
      }
    C

    system ENV.cc, "test.c", "-o", "test", "-L#{lib}", "-lpcaudio"
    if OS.mac?
      assert_match "Runtime error fffff448", shell_output("./test", 72) # error from sandbox
    else
      system "./test"
    end
  end
end
