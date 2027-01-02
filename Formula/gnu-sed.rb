class GnuSed < Formula
  desc "GNU implementation of the famous stream editor"
  homepage "https://www.gnu.org/software/sed/"
  url "https://ftpmirror.gnu.org/sed/sed-4.10.tar.xz"
  mirror "https://ftp.gnu.org/gnu/sed/sed-4.10.tar.xz"
  sha256 "b8e72182b2ec96a3574e2998c47b7aaa64cc20ce000d8e9ac313cc07cecf28c7"
  license "GPL-3.0-or-later"
  compatibility_version 1

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "ae28357753981d8fbe811620841b8130db73e364abaafd2f81542d2d11765922"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo57: "ab895daee636f1fbabd2dbbc4dff77c0cda5bd3614c4ffe665a62af824d8828b"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo:   "6123f92f3846fc354f84685e7a09ccfaf24a417e49effecf796f965f215163d5"
  end

  # Let gnulib find musl's locale names on Kandelo; see the patch.
  patch :p2 do
    file "Patches/m4/getlocalename_l-unsafe.patch"
    directory "gnulib-tests"
    type :unofficial
  end

  deny_network_access!

  def install
    args = %W[
      --prefix=#{prefix}
      --disable-dependency-tracking
    ]

    args += if OS.mac?
      %w[--program-prefix=g]
    else
      %w[
        --disable-acl
        --without-selinux
      ]
    end
    system "./configure", *args
    system "make", "install"

    if OS.mac?
      (libexec/"gnubin").install_symlink bin/"gsed" =>"sed"
      (libexec/"gnuman/man1").install_symlink man1/"gsed.1" => "sed.1"
    end

    (libexec/"gnubin").install_symlink "../gnuman" => "man"
  end

  def caveats
    on_macos do
      <<~EOS
        GNU "sed" has been installed as "gsed".
        If you need to use it as "sed", you can add a "gnubin" directory
        to your PATH from your bashrc like:

            PATH="#{opt_libexec}/gnubin:$PATH"
      EOS
    end
  end

  test do
    test_file = testpath/"test.txt"
    test_file.write "Hello world!"
    if OS.mac?
      system bin/"gsed", "-i", "s/world/World/g", "test.txt"
      assert_match "Hello World!", test_file.read

      system opt_libexec/"gnubin/sed", "-i", "s/world/World/g", "test.txt"
    else
      system bin/"sed", "-i", "s/world/World/g", "test.txt"
    end
    assert_match "Hello World!", test_file.read
  end
end
