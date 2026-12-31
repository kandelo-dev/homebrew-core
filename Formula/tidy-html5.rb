class TidyHtml5 < Formula
  desc "Granddaddy of HTML tools, with support for modern standards"
  homepage "https://www.html-tidy.org/"
  url "https://github.com/htacg/tidy-html5/archive/refs/tags/5.8.0.tar.gz"
  sha256 "59c86d5b2e452f63c5cdb29c866a12a4c55b1741d7025cf2f3ce0cde99b0660e"
  license "Zlib"
  compatibility_version 1
  head "https://github.com/htacg/tidy-html5.git", branch: "next"

  livecheck do
    url :stable
    regex(/^v?(\d+\.\d*?[02468](?:\.\d+)*)$/i)
  end

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "fa0250109cb9ca78e503c1bd984e1eabb698021bcd8c79796e0f7623d169c2e5"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo: "374274a8b3dae0d7702f9eec74a9ffb5532817b138e98d0379044fa3aec2e06a"
  end

  depends_on "cmake" => :build

  deny_network_access!

  def install
    # Workaround for CMake 4.0+
    ENV["CMAKE_POLICY_VERSION_MINIMUM"] = "3.5"

    # On systems it doesn't know, tidy includes the old <sys/utime.h>, which
    # musl doesn't have. Choose what tidy chooses on Linux and macOS. Change the
    # header itself, because programs that use tidy include it, too.
    inreplace "include/tidyplatform.h", "define HAS_FUTIME 1", "define HAS_FUTIME 0"

    system "cmake", "-S", ".", "-B", "builddir", *std_cmake_args
    system "cmake", "--build", "builddir"
    system "cmake", "--install", "builddir"
  end

  test do
    output = pipe_output("#{bin}/tidy -q", "<!doctype html><title></title>")
    assert_match(/^<!DOCTYPE html>/, output)
    assert_match "HTML Tidy for HTML5", output
  end
end
