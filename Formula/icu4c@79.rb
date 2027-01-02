class Icu4cAT79 < Formula
  desc "C/C++ and Java libraries for Unicode and globalization"
  homepage "https://icu.unicode.org/home"
  url "https://github.com/unicode-org/icu/releases/download/release-79.1/icu4c-79.1-sources.tgz"
  sha256 "06fa63ecb521048f8082f12ad988f6b678d90cbd88aafce24cbc94902b191d99"
  license "Unicode-3.0"
  compatibility_version 1

  # We allow the livecheck to detect new `icu4c` major versions in order to
  # automate version bumps. To make sure PRs are created correctly, we output
  # an error during installation to notify when a new formula is needed.
  livecheck do
    url :stable
    regex(/^release[._-]v?(\d+(?:[.-]\d+)+)$/i)
    strategy :git do |tags, regex|
      tags.filter_map { |tag| tag[regex, 1]&.tr("-", ".") }
    end
  end

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "ea3b51202b0d4939afa44dd98cc81a80c55e0f2ea3cf5e1c07486283caaf7faa"
    sha256 wasm32_kandelo57: "0e9fdc2ed16e1f307cdd137d6a71bea38047f5adee2c0bea1d126cd21fbab5d6"
    sha256 wasm32_kandelo:   "d15d1e8e5a611ea97e465d8b2474dc3a2d4527f9d54dc71ca7ec535d31737df2"
  end

  keg_only :shadowed_by_macos, "macOS provides libicucore.dylib (but nothing else)"

  # Build the data library from one assembly file on Kandelo too; see the patch.
  patch do
    file "Patches/icu4c@79/wasm-assembly.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    odie "Major version bumps need a new formula!" if version.major.to_s != name[/@(\d+)$/, 1]

    args = %w[
      --disable-samples
      --disable-tests
      --enable-static
    ]
    args << "--with-library-bits=64" if Hardware::CPU.is_64_bit?

    # ICU chooses its build rules by the system's name, which it doesn't know
    # for Kandelo. Its Linux rules are those of clang and ELF-style libraries.
    ENV["icu_cv_host_frag"] = "mh-linux" unless OS.mac?

    cd "source" do
      system "./configure", *args, *std_configure_args
      system "make"
      system "make", "install"
    end

    inreplace [bin/"icu-config", *lib.glob("pkgconfig/icu-*.pc")], prefix, opt_prefix
  end

  test do
    if File.exist? "/usr/share/dict/words"
      system bin/"gendict", "--uchars", "/usr/share/dict/words", "dict"
    else
      (testpath/"hello").write "hello\nworld\n"
      system bin/"gendict", "--uchars", "hello", "dict"
    end
  end
end
