class KandeloMemgroup < Formula
  desc "Start a program in a Kandelo memory group"
  homepage "https://github.com/Automattic/kandelo"
  url "https://github.com/Automattic/kandelo/archive/refs/tags/v0.1.0.tar.gz"
  sha256 "a37dd0780a3f895aad6bdb1d1b94142d272b385507c757303616358f511ab354"
  license "GPL-2.0-or-later"

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "f3704cfa04d3b534ab09d87f0f2400b2f2344afcf834dbcbbaa1d4f14e9c7b53"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo: "c8062568a6541f00d51241e0efa8e19b2ee41a075d6cd4aea5a16e96e11f0b0a"
  end

  depends_on "help2man" => :build
  depends_on "rust" => :build

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    # Kandelo's own Cargo settings are for building its kernel.
    rm ".cargo/config.toml"
    system "cargo", "install", *std_cargo_args(path: "crates/kandelo-memgroup")
    system "help2man", "--no-info", "--output=kandelo-memgroup.1", bin/"kandelo-memgroup"
    man1.install "kandelo-memgroup.1"
  end

  test do
    assert_match version.major_minor.to_s, shell_output("#{bin}/kandelo-memgroup --version")
    assert_match(/^machine: .* reserved/, shell_output("#{bin}/kandelo-memgroup --list"))
  end
end
