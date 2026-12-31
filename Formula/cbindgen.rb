class Cbindgen < Formula
  desc "Project for generating C bindings from Rust code"
  homepage "https://github.com/mozilla/cbindgen"
  url "https://github.com/mozilla/cbindgen/archive/refs/tags/v0.29.4.tar.gz"
  sha256 "9b5757e915cf8be523d3aca282b9b5651bafa112e14bf1ba488562ba282807d6"
  license "MPL-2.0"
  compatibility_version 1

  # Upstream uses GitHub releases to indicate that a version is released
  # (there's also sometimes a notable gap between when a version is tagged and
  # and the release is created), so the `GithubLatest` strategy is necessary.
  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "9988195ea3fc0e24916b982b4260b51fa4b8d3dabeac762985f4d961acdde6c4"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo: "0525adfff85b4c67f7d01bd99f7141f5aa1d9c519a8b8d4dfaf88064f89b34c0"
  end

  depends_on "rust" => :build

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args
    pkgshare.install "tests"
  end

  test do
    cp pkgshare/"tests/rust/extern.rs", testpath
    output = shell_output("#{bin}/cbindgen extern.rs")
    assert_match "extern int32_t foo()", output
  end
end
