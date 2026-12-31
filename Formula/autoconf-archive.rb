class AutoconfArchive < Formula
  desc "Collection of over 500 reusable autoconf macros"
  homepage "https://savannah.gnu.org/projects/autoconf-archive/"
  url "https://ftpmirror.gnu.org/autoconf-archive/autoconf-archive-2026.12.26.tar.xz"
  mirror "https://ftp.gnu.org/gnu/autoconf-archive/autoconf-archive-2026.12.26.tar.xz"
  sha256 "82195c897bde411400d15addbf7c6df8c39237e3ae324b336f1beaf3b47349a9"
  license "GPL-3.0-or-later"
  compatibility_version 1

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "1ed076fc2ffce9bc0dca7b0dced847ca1357f40e9bacbc6dd082906787e9e27a"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo56: "40a1138d2eaa86076342525d65c2897ff118cbc0e29409f2f5d94f32edd1eede"
  end

  depends_on "texinfo" => :build
  # autoconf-archive is useless without autoconf
  depends_on "autoconf"

  deny_network_access!

  def install
    # Build `:all` bottle
    contain_homebrew_prefix = %w[ChangeLog m4/ax_boost_base.m4 doc/autoconf-archive.info]
    inreplace contain_homebrew_prefix, "/opt/homebrew", HOMEBREW_PREFIX

    system "./configure", *std_configure_args
    system "make", "install"
  end

  test do
    (testpath/"configure.ac").write <<~M4
      AC_INIT([test], [0.1])
      AX_CHECK_ENABLE_DEBUG
      AC_OUTPUT
    M4

    system formula_opt_bin("autoconf")/"autoconf", "configure.ac"
    assert_path_exists testpath/"autom4te.cache"
  end
end
