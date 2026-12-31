class Login < Formula
  desc "Begin a session as a user on Kandelo"
  homepage "https://github.com/Automattic/kandelo"
  url "https://github.com/Automattic/kandelo/archive/refs/tags/v0.1.0.tar.gz"
  sha256 "a37dd0780a3f895aad6bdb1d1b94142d272b385507c757303616358f511ab354"
  license "GPL-2.0-or-later"

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "88b129139e937beb77bd1126161cabb27f382f2887fcbaa9c737bc142b952e98"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo: "5a4e331ac688621e1f56d5d72e64ddd5572c543fad70e989de494e6445deaa95"
  end

  depends_on "help2man" => :build

  deny_network_access!

  def install
    system ENV.cc, "-std=c11", "-Wall", "-Wextra", "programs/login.c", "-lcrypt", "-o", "login"
    bin.install "login"
    system "help2man", "--no-info", "--output=login.1", bin/"login"
    man1.install "login.1"
  end

  def caveats
    <<~EOS
      To change to another user, login must belong to root and be setuid. Install such a copy with:
        sudo install -o root -m 4755 #{opt_bin}/login /bin/login
    EOS
  end

  test do
    assert_match version.major_minor.to_s, shell_output("#{bin}/login --version")
    assert_match "usage:", shell_output("#{bin}/login one two 2>&1", 2)
  end
end
