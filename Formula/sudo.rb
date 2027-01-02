class Sudo < Formula
  desc "Run a command as another user"
  homepage "https://www.sudo.ws/"
  url "https://www.sudo.ws/dist/sudo-1.9.17p2.tar.gz"
  version "1.9.17p2"
  sha256 "4a38a1ab3adb1199257edc2a7c4a2bd714665eb605b04368843b06dada2cfcfb"
  license "ISC"

  livecheck do
    url "https://www.sudo.ws/dist/"
    regex(/href=.*?sudo[._-]v?(\d+(?:\.\d+)+(?:p\d+)?)\.t/i)
  end

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "cd27b238b2fd925ff14443593d97becc1b61eafd9b09b0d4968bf2b65ea83a72"
    sha256 wasm32_kandelo57: "41c16cdddec91d232fa214fa6803a29be06680b036d71e5517bab20913e4ef29"
    sha256 wasm32_kandelo:   "ac5c0cc20541162d41404f6776f7d51d3be645ca7899f82a369cd303514b4850"
  end

  deny_network_access!

  def install
    # Kandelo has no PAM. The policy is part of the program, so that a copy of it works alone.
    system "./configure", "--disable-log-client",
           "--disable-log-server",
           "--disable-shared",
           "--disable-shared-libutil",
           "--enable-static-sudoers",
           "--with-iologdir=#{var}/log/sudo-io",
           "--with-logging=file",
           "--with-rundir=#{var}/run/sudo",
           "--with-vardir=#{var}/lib/sudo",
           "--without-pam",
           "--without-sendmail",
           "--sysconfdir=#{etc}",
           *std_configure_args
    system "make"
    system "make", "install", "INSTALL_OWNER=", "sudoers_mode=0640"
  end

  test do
    assert_match version.to_s, shell_output("#{sbin}/visudo --version")
    # Homebrew installs it without the owner and mode that it needs. An image makes a copy that has them.
    assert_match "must be owned by uid 0", shell_output("#{bin}/sudo --version 2>&1", 1)
    (testpath/"sudoers").write "root ALL=(ALL) ALL\n"
    assert_match "parsed OK", shell_output("#{sbin}/visudo --check --file=#{testpath}/sudoers")
  end
end
