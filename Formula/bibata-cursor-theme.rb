class BibataCursorTheme < Formula
  desc "White cursor theme with rounded edges for Wayland and X11"
  homepage "https://github.com/ful1e5/Bibata_Cursor"
  url "https://github.com/ful1e5/Bibata_Cursor/releases/download/v2.0.7/Bibata-Modern-Ice.tar.xz"
  sha256 "a68cae60c4dc706350e194ebc91c5fe48bc7bc9d59e119555834a2a7ee5078ef"
  license "GPL-3.0-only"

  deny_network_access!

  def install
    (share/"icons/Bibata-Modern-Ice").install "index.theme", "cursor.theme", "cursors"

    # Programs that don't ask for a theme by name load the one called default.
    (share/"icons/default/index.theme").write <<~INI
      [Icon Theme]
      Name=Default
      Inherits=Bibata-Modern-Ice
    INI
  end

  test do
    cursors = share/"icons/Bibata-Modern-Ice/cursors"
    %w[default text pointer].each do |name|
      assert_equal "Xcur", (cursors/name).binread(4)
    end
  end
end
