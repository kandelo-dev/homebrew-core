class M4 < Formula
  desc "Macro processing language"
  homepage "https://www.gnu.org/software/m4/"
  url "https://ftpmirror.gnu.org/m4/m4-1.4.21.tar.xz"
  mirror "https://ftp.gnu.org/gnu/m4/m4-1.4.21.tar.xz"
  mirror "http://ftp.gnu.org/gnu/m4/m4-1.4.21.tar.xz"
  sha256 "f25c6ab51548a73a75558742fb031e0625d6485fe5f9155949d6486a2408ab66"
  license "GPL-3.0-or-later"
  compatibility_version 1

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "b8b30dda6464428373634c3241d04a78e68904ddb9e56d73ac4be3638d92da77"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo57: "ba41d30405aac606ac41158e52ef25c91f8f09c4e8cbc9dc954fc108128c704d"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo:   "555003becdc61b604f107cd7265ebc865fc79fcf448020c3439259df15230ec6"
  end

  keg_only :provided_by_macos

  # Let gnulib find musl's locale names on Kandelo; see the patch.
  patch do
    file "Patches/m4/getlocalename_l-unsafe.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    # KANDELO-REVISIT: GNU config doesn't recognise Kandelo yet, so neither
    # do m4's config.guess and config.sub. Use the copies Kandelo's
    # Automake installs, which do; drop this once m4's release ships
    # GNU config files that recognise Kandelo.
    cp Dir["/usr/share/automake-*/config.{guess,sub}"], "build-aux"

    system "./configure", "--disable-dependency-tracking", "--prefix=#{prefix}"
    system "make"
    system "make", "install"
  end

  test do
    assert_match "Homebrew",
      pipe_output(bin/"m4", "define(TEST, Homebrew)\nTEST\n")
  end
end
