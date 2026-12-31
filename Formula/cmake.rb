class Cmake < Formula
  desc "Cross-platform make"
  homepage "https://www.cmake.org/"
  url "https://github.com/Kitware/CMake/releases/download/v4.5.2/cmake-4.5.2.tar.gz"
  mirror "http://fresh-center.net/linux/misc/cmake-4.5.2.tar.gz"
  sha256 "643d30d1e939eaf827a9a8c4f1ec3ff67c2f6df9f8b90dc523f2c37eb545a2a7"
  license "BSD-3-Clause"
  compatibility_version 1
  head "https://gitlab.kitware.com/cmake/cmake.git", branch: "master"

  # The "latest" release on GitHub has been an unstable version before, and
  # there have been delays between the creation of a tag and the corresponding
  # release, so we check the website's downloads page instead.
  livecheck do
    url "https://cmake.org/download/"
    regex(/href=.*?cmake[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "b8e18d2798c2cf749ec2840bd38f7a287765f379d965c50b3b88d33e36b3d754"
    sha256 wasm32_kandelo: "3aa328d902aa9be0d1fcd10cb692caea3bb61e5864298d0f47ef150da4d2f680"
  end

  uses_from_macos "ncurses"

  on_linux do
    depends_on "openssl@4"
  end

  # Teach CMake the Kandelo platform; see the patch.
  patch do
    file "Patches/cmake/kandelo-platform.patch"
    type :unofficial
  end

  # Let `cmake --install` edit run paths in Wasm files; see the patch.
  patch do
    file "Patches/cmake/wasm-run-paths.patch"
    type :unofficial
  end

  # Build the bundled libuv's POSIX backend on Kandelo; see the patch.
  patch do
    file "Patches/cmake/cmlibuv-posix-backend.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    args = %W[
      --prefix=#{prefix}
      --no-system-libs
      --parallel=#{ENV.make_jobs}
      --datadir=/share/cmake
      --docdir=/share/doc/cmake
      --mandir=/share/man
    ]
    if OS.mac?
      args += %w[
        --system-zlib
        --system-bzip2
        --system-curl
      ]
    end

    system "./bootstrap", *args, "--", *std_cmake_args,
                                       "-DCMake_INSTALL_BASH_COMP_DIR=#{bash_completion}",
                                       "-DCMake_INSTALL_EMACS_DIR=#{elisp}",
                                       "-DCMake_BUILD_LTO=ON"
    system "make"
    system "make", "install"

    # Move ctest completion because of problems with macOS system bash 3
    (share/"bash-completion/completions").install bash_completion/"ctest"
  end

  def caveats
    <<~EOS
      To install the CMake documentation, run:
        brew install cmake-docs
    EOS
  end

  test do
    (testpath/"CMakeLists.txt").write <<~CMAKE
      cmake_minimum_required(VERSION #{version.major_minor})
      find_package(Ruby)
    CMAKE
    system bin/"cmake", "."

    # These should be supplied in a separate cmake-docs formula.
    refute_path_exists doc/"html"
    refute_path_exists man
  end
end
