class Pygobject3 < Formula
  desc "GNOME Python bindings (based on GObject Introspection)"
  homepage "https://pygobject.gnome.org"
  url "https://download.gnome.org/sources/pygobject/3.58/pygobject-3.58.2.tar.gz"
  sha256 "8247a76cf09b259e604d2d57320aecd5f4e904c20ce85604030f8678e3ea49e9"
  license "LGPL-2.1-or-later"
  compatibility_version 1

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "e45406ede0227edc74a7d064191e70d84a8c87622c47f11822b1c1bd1c716492"
    sha256 wasm32_kandelo: "7e15dbe183e8d7e7d3ebdd90bbb4541aedbaa8187185eae7d884325911ecb069"
  end

  depends_on "meson" => :build
  depends_on "ninja" => :build
  depends_on "pkgconf" => :build
  # This tap has no python@3.14, which homebrew-core builds this for too.
  depends_on "python@3.15" => [:build, :test]

  depends_on "cairo"
  depends_on "glib"
  depends_on "gobject-introspection"
  depends_on "py3cairo"

  uses_from_macos "libffi"

  # Give two methods the parameters Python calls them with; see the patch.
  patch do
    file "Patches/pygobject3/method-parameters.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    python3_interpreters.each do |python|
      xy = Language::Python.major_minor_version(python)
      builddir = "buildpy#{xy}".delete(".")
      site_packages = prefix/Language::Python.site_packages(python)

      system "meson", "setup", builddir, "-Dpycairo=enabled",
                                         "-Dpython=#{python}",
                                         "-Dpython.platlibdir=#{site_packages}",
                                         "-Dpython.purelibdir=#{site_packages}",
                                         "-Dtests=false",
                                         *std_meson_args
      system "meson", "compile", "-C", builddir, "--verbose"
      system "meson", "install", "-C", builddir
    end
  end

  test do
    Pathname("test.py").write <<~PYTHON
      import gi
      gi.require_version("GLib", "2.0")
      assert("__init__" in gi.__file__)
      from gi.repository import GLib
      assert(31 == GLib.Date.get_days_in_month(GLib.DateMonth.JANUARY, 2000))
    PYTHON

    python3_interpreters.each do |python|
      system python, "test.py"
    end
  end
end
