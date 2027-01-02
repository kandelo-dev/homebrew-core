class Sysklogd < Formula
  desc "System log daemon with BSD roots"
  homepage "https://github.com/troglobit/sysklogd"
  url "https://github.com/troglobit/sysklogd/releases/download/v2.8.0/sysklogd-2.8.0.tar.gz"
  sha256 "67f49c6b2e9d75ce15202db815112719f4af0db8901032f0c3a0cec1b9f65551"
  license "BSD-3-Clause"
  compatibility_version 1

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "aad76d182ec29882a8b6e8384870d44caef0d53e8cb495302646a40412095a83"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo57: "5bb59c83c46f0927327cc8b6fc385525236a1939ad7172aa92dcd2400a083698"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo:   "0b408a73c6c716d4f1b2de1990bbca9bbf1fd64dfb821635af446325e3bf8811"
  end

  # Let libtool build shared libraries on Kandelo; see the patch.
  patch do
    file "Patches/libtool/configure-kandelo.patch"
    type :unofficial
  end

  # Listen where Kandelo's C library sends messages; see the patch.
  patch do
    file "Patches/sysklogd/path-log.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    # util-linux provides logger.
    system "./configure", "--without-logger",
                          "--without-systemd",
                          "--sysconfdir=#{etc}",
                          "--localstatedir=#{var}",
                          "--runstatedir=#{var}/run",
                          *std_configure_args
    system "make", "install"
    etc.install "syslog.conf"
  end

  service do
    run [opt_sbin/"syslogd", "-F", "-f", etc/"syslog.conf"]
    keep_alive true
    require_root true
  end

  test do
    require "socket"

    log = testpath/"test.log"
    socket = testpath/"log"
    (testpath/"syslog.conf").write "user.*\t#{log}\n"
    pid = spawn sbin/"syslogd", "-F", "-K", "-f", testpath/"syslog.conf", "-p", socket,
                "-P", testpath/"syslogd.pid", "-C", testpath/"cache"
    begin
      sleep 1 until socket.exist?
      Addrinfo.unix(socket.to_s, :DGRAM).connect { |s| s.write "<13>brew: hello" }
      sleep 1 until log.exist? && !log.empty?
      assert_match "brew: hello", log.read
    ensure
      Process.kill "TERM", pid
      Process.wait pid
    end
  end
end
