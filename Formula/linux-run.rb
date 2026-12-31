class LinuxRun < Formula
  desc "Run Linux programs from Kandelo's shell"
  homepage "https://github.com/Automattic/kandelo"
  url "https://github.com/Automattic/kandelo/archive/refs/tags/v0.1.0.tar.gz"
  sha256 "a37dd0780a3f895aad6bdb1d1b94142d272b385507c757303616358f511ab354"
  license "GPL-2.0-or-later"
  compatibility_version 1

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "725a65d3dbba119976b613b6476d742fa4d45d33a2849980448ec75d66830752"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo: "1df13c29fcf6014afea7a78f8e04445e4c7e4f53beab8158b3940d2dcb5e0f71"
  end

  depends_on "help2man" => :build

  deny_network_access!

  def install
    cd "packages/registry/linux-run" do
      system ENV.cc, "-std=c11", "-Wall", "-Wextra", "-o", "linux-run",
                     "linux-run.c", "linux-run-state.c", "linux-run-agent.c"
      system "help2man", "--no-info", "--output=linux-run.1", "./linux-run"
      bin.install "linux-run"
      man1.install "linux-run.1"
    end
  end

  test do
    assert_match version.major_minor.to_s, shell_output("#{bin}/linux-run --version")

    # The machine that runs Kandelo offers Linux only when asked to.
    output = shell_output("#{bin}/linux-run --list-distros 2>&1", 127)
    assert_match "Linux host capability is unavailable", output
  end
end
