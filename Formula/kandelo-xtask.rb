class KandeloXtask < Formula
  desc "Build, inspect and compare Kandelo disk images"
  homepage "https://github.com/Automattic/kandelo"
  url "https://github.com/Automattic/kandelo/archive/refs/tags/v0.1.0.tar.gz"
  sha256 "a37dd0780a3f895aad6bdb1d1b94142d272b385507c757303616358f511ab354"
  license "GPL-2.0-or-later"
  compatibility_version 1

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "59e5c368c3bf824e769589e3509f03a766c4d07088f61676420922c233172603"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo: "46c29893139e31e91915668e78fef7956033a7ca54109e94a578135d01306632"
  end

  depends_on "rust" => :build
  # The bundled SQLite asks for `-lz` but uses nothing from it.
  depends_on "zlib-ng-compat" => :build

  # Leave out the HTTPS library, which doesn't build for Wasm; see the patch.
  patch do
    file "Patches/kandelo-xtask/optional-tls.patch"
    type :backport
  end

  # Put formulae in an image as its system files; see the patch.
  patch do
    file "Patches/kandelo-xtask/homebrew-system-files.patch"
    type :backport
  end

  # Build and run where the source checkout is temporary; see the patch.
  patch do
    file "Patches/kandelo-xtask/run-on-kandelo.patch"
    type :backport
  end

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    # Kandelo's own Cargo settings are for building its kernel.
    rm ".cargo/config.toml"
    # xtask shares code with the kernel, which uses unstable Rust features.
    ENV["RUSTC_BOOTSTRAP"] = "1"
    # KANDELO-REVISIT: drop this once `rust` is 1.102 or newer, where this
    # attribute no longer needs a feature gate.
    inreplace "crates/runtime-core/src/crc32c.rs", "#[optimize(speed)]\n", ""
    system "cargo", "install", "--no-default-features", *std_cargo_args(path: "tools/xtask")
    bin.install bin/"xtask" => "kandelo-xtask"
  end

  test do
    (testpath/"tree/hello.txt").write "hello"
    (testpath/"test.kandelo-manifest").write <<~EOS
      /etc d 0755 0 0
      /etc/hello f 0644 0 0 src=tree/hello.txt
    EOS
    system bin/"kandelo-xtask", "vfs-image", "build", "test.kandelo-manifest", ".", "-o", "test.kandelo-disk"
    assert_match "/etc/hello", shell_output("#{bin}/kandelo-xtask vfs-image describe test.kandelo-disk")
  end
end
