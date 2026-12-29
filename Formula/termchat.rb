class Termchat < Formula
  desc "Chat and exchange files over the local network, without a server"
  homepage "https://github.com/lemunozm/termchat"
  url "https://static.crates.io/crates/termchat/termchat-1.3.1.crate"
  sha256 "761acee2e480a47bb6aa54a406f9a9965328cd9c79d1456a52d9497d381d9e0e"
  license "Apache-2.0"

  depends_on "rust" => :build

  # Kandelo's entry for termchat in its network panel.
  resource "kandelo" do
    url "https://github.com/Automattic/kandelo/archive/refs/tags/v0.1.0.tar.gz"
    sha256 "a37dd0780a3f895aad6bdb1d1b94142d272b385507c757303616358f511ab354"
  end

  deny_network_access!

  def fetch
    # The release in Cargo.lock takes every wasm32 system for one that can't run procedural macros.
    system "cargo", "update", "--package", "proc-macro2", "--precise", "1.0.113"
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args

    resource("kandelo").stage do
      inreplace "packages/registry/termchat/sessions.json", "/usr/bin/termchat", opt_bin/"termchat"
      (share/"kandelo/sessions").install "packages/registry/termchat/sessions.json" => "termchat.json"
    end
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/termchat --version")
    output = shell_output("#{bin}/termchat --discovery nowhere 2>&1", 1)
    assert_match "The value must have syntax ipv4:port", output
  end
end
