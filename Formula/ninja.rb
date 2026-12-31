class Ninja < Formula
  desc "Small build system for use with gyp or CMake"
  homepage "https://ninja-build.org/"
  url "https://github.com/ninja-build/ninja/archive/refs/tags/v1.13.2.tar.gz"
  sha256 "974d6b2f4eeefa25625d34da3cb36bdcebe7fbce40f4c16ac0835fd1c0cbae17"
  license "Apache-2.0"
  compatibility_version 1
  head "https://github.com/ninja-build/ninja.git", branch: "master"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "b6c015dab9b695c4915d3b1b32b5d89acf917348bee34a6c0043b80dd5bcee23"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo: "b09e51a32454d7f06ded088e17d831acdd6f03375da8f585262448ac5c401e66"
  end

  uses_from_macos "python" => [:build, :test]

  # runs a server in the test
  allow_network_access! :test

  def install
    system "python3", "configure.py", "--bootstrap", "--verbose", "--with-python=python3"

    bin.install "ninja"
    bash_completion.install "misc/bash-completion" => "ninja"
    zsh_completion.install "misc/zsh-completion" => "_ninja"
    doc.install "doc/manual.asciidoc"
    (share/"vim/vimfiles/syntax").install "misc/ninja.vim"
  end

  test do
    (testpath/"build.ninja").write <<~NINJA
      cflags = -Wall

      rule cc
        command = gcc $cflags -c $in -o $out

      build foo.o: cc foo.c
    NINJA
    system bin/"ninja", "-t", "targets"
    port = free_port
    with_test_process(bin/"ninja", "-t", "browse", "--port=#{port}", "--hostname=127.0.0.1",
                      "--no-browser", "foo.o") do
      assert_match "foo.c", shell_output("curl --silent --retry 5 --retry-connrefused http://127.0.0.1:#{port}?foo.o")
    end
  end
end
