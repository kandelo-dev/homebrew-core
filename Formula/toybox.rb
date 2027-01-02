class Toybox < Formula
  desc "Many small command-line utilities in one program"
  homepage "https://landley.net/toybox/"
  url "https://landley.net/toybox/downloads/toybox-0.8.15.tar.gz"
  sha256 "44e2bab43dfe2c171743297631ce558c6d9ed38b87a66fd751cef617574b375e"
  license "0BSD"

  livecheck do
    url "https://landley.net/toybox/downloads/"
    regex(/href=.*?toybox[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "d3534f0cc3dcfd109e52e1bf06b3618f02f3d105b62518014f5bc9e41edd3ace"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo57: "075d9fc4debea674ac99c714c08e5af7c5ae02dff76fd6b27a47146a9abbeb15"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo:   "4dcee432aa7fc57c839754549a2875455b6022decefefb196966ea8bebebd38d"
  end

  deny_network_access!

  # Ask for the interfaces that toybox needs, not for Linux; see the patch.
  patch do
    file "Patches/toybox/gate-portability-on-headers.patch"
    type :unofficial
  end

  # Give exit handlers the argument that they are called with; see the patch.
  patch do
    file "Patches/toybox/type-the-exit-handler.patch"
    type :unofficial
  end

  # Don't take pkill's signal for a pattern; see the patch.
  patch do
    file "Patches/toybox/pkill-signal-is-not-a-pattern.patch"
    type :unofficial
  end

  # The utilities that work with the interfaces Kandelo has.
  def utilities
    %w[ascii count cpio crc32 dmesg dos2unix fallocate flock fsync getopt hostname kill killall logger mountpoint
       pgrep pidof pkill ps pwdx renice rev setsid sha3sum ts unicode unix2dos uuidgen watch xxd]
  end

  def install
    options = %w[toybox toybox_color toybox_float toybox_free toybox_help toybox_help_dashdash]
    (buildpath/"utilities.config").write (options + utilities).map { |name| "CONFIG_#{name.upcase}=y\n" }.join
    ENV["HOSTCC"] = ENV.cc
    # Toybox chooses linker options for GNU ld by the name of the system.
    ENV["LDOPTIMIZE"] = "-Wl,--gc-sections"
    ENV["NOSTRIP"] = "1"
    system "make", "allnoconfig", "KCONFIG_ALLCONFIG=utilities.config"
    system "make"
    bin.install "toybox"
    # Other formulae have fuller versions of many of these.
    utilities.each { |name| (libexec/"bin").install_symlink bin/"toybox" => name }
  end

  def caveats
    <<~EOS
      The utilities are links in #{opt_libexec}/bin. Run one as `toybox <name>`, or add that directory to your PATH.
    EOS
  end

  test do
    assert_equal "a\r\n", pipe_output("#{bin}/toybox unix2dos", "a\n")
    assert_equal utilities.sort, shell_output(bin/"toybox").split.sort
  end
end
