class Lsof < Formula
  desc "Utility to list open files"
  homepage "https://github.com/lsof-org/lsof"
  url "https://github.com/lsof-org/lsof/archive/refs/tags/4.99.7.tar.gz"
  sha256 "bac1b0acbc50aede42fc97dffaa0b0475e97973e36a6351de5f349c6155afc68"
  license "lsof"
  compatibility_version 1

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "fd4a553d472bb844cfdbf9cfa1899d583c393d9c664730b4a3ee9d84e99d6699"
    sha256 wasm32_kandelo: "e4e43ffcc1192bc3f6f7e1883bf966dd5ebaec0039e4e329767eb7b375f4fb45"
  end

  keg_only :provided_by_macos

  on_linux do
    depends_on "groff" => :build
    depends_on "libtirpc"
  end

  # Fix segfault when epoll fdinfo is unavailable, e.g. inside a container
  patch do
    url "https://github.com/lsof-org/lsof/commit/e1f8076051c1adb02fd7c1a4c824e8f373a1ab7a.patch?full_index=1"
    sha256 "dfa5eac284b77ebb932f1b7defaf9d6852e0f97a021dbe2d4e8ae6983f27031d"
    type :backport
    resolves "https://github.com/lsof-org/lsof/pull/368"
  end

  deny_network_access!

  def install
    if OS.mac?
      ENV["LSOF_INCLUDE"] = MacOS.sdk_path/"usr/include"
      soelim = "mandoc_soelim"

      # Source hardcodes full header paths at /usr/include
      inreplace "lib/dialects/darwin/machine.h", "/usr/include", MacOS.sdk_path/"usr/include"
    else
      ENV["LSOF_INCLUDE"] = HOMEBREW_PREFIX/"include"
      soelim = "soelim"

      # Kandelo's C library is musl, which lsof doesn't detect. It has the
      # networking headers under their portable names only.
      ENV["LINUX_CLIB"] = "-DNEEDS_NETINET_TCPH"
      inreplace "lib/dialects/linux/dlsof.h", "<linux/if_ether.h>", "<netinet/if_ether.h>"
    end

    ENV["LSOF_CC"] = ENV.cc
    ENV["LSOF_CCV"] = ENV.cxx

    mv "00README", "README"
    # lsof's Linux code reads /proc, which Kandelo has too.
    system "./Configure", "-n", OS.mac? ? OS.kernel_name.downcase : "linux"

    system "make"
    bin.install "lsof"
    (man8/"lsof.8").write Utils.safe_popen_read(soelim, "Lsof.8")
  end

  test do
    (testpath/"test").open("w") do
      system bin/"lsof", testpath/"test"
    end
  end
end
