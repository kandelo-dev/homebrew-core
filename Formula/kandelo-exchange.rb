class KandeloExchange < Formula
  desc "Pass files between Kandelo and the computer that runs it"
  homepage "https://github.com/Automattic/kandelo"
  url "https://github.com/Automattic/kandelo/archive/refs/tags/v0.1.0.tar.gz"
  sha256 "a37dd0780a3f895aad6bdb1d1b94142d272b385507c757303616358f511ab354"
  license "GPL-2.0-or-later"

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "87494d98bbe769b2a1285f363bad293b5da7c2b686943add60406a99495b3d67"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo: "158557e359453074de55fb8985e4e78c14f19c0e5ae24872f5add34f7e946231"
  end

  depends_on "help2man" => :build

  deny_network_access!

  def install
    cd "programs/kandelo-exchange" do
      # Formulae install their handlers under Homebrew's share. The administrator's own
      # handlers and the account they run as stay in /etc/kandelo: the agent starts as root.
      inreplace "kx-rules.h", "/usr/share/kandelo", HOMEBREW_PREFIX/"share/kandelo"

      %w[kxchgd kandelo-exchange kandelo-publish exchange-save].each do |program|
        system ENV.cc, "-std=c11", "-Wall", "-Wextra", "#{program}.c", "-o", program
      end
      bin.install "kandelo-exchange", "kandelo-publish"
      # Kandelo starts the agent by this name.
      (libexec/"kandelo").install "exchange-save", "kxchgd" => "exchange-agent"
    end

    %w[kandelo-exchange kandelo-publish].each do |program|
      system "help2man", "--no-info", "--output=#{program}.1", bin/program
      man1.install "#{program}.1"
    end
  end

  def caveats
    <<~EOS
      Kandelo starts the agent as /usr/libexec/kandelo/exchange-agent. To use this one, link it there:
        ln -s #{opt_libexec}/kandelo/exchange-agent /usr/libexec/kandelo/exchange-agent
    EOS
  end

  test do
    assert_match version.major_minor.to_s, shell_output("#{bin}/kandelo-publish --version")

    # Outside an exchange session there is nobody to publish to.
    (testpath/"work").mkpath
    (testpath/"file").write "content"
    output = with_env(KANDELO_WORK: testpath/"work") { shell_output("#{bin}/kandelo-publish file 2>&1", 1) }
    assert_match "kandelo-publish: publish", output
  end
end
