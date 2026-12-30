class KandeloShell < Formula
  desc "Disk image that Kandelo's shell starts from"
  homepage "https://github.com/Automattic/kandelo"
  url "https://github.com/Automattic/kandelo/archive/refs/tags/v0.1.0.tar.gz"
  sha256 "a37dd0780a3f895aad6bdb1d1b94142d272b385507c757303616358f511ab354"
  license "GPL-2.0-or-later"

  depends_on "autoconf" => :build
  depends_on "autoconf-archive" => :build
  depends_on "automake" => :build
  depends_on "bash" => :build
  depends_on "bc" => :build
  depends_on "binaryen" => :build
  depends_on "bison" => :build
  depends_on "byacc" => :build
  depends_on "bzip2" => :build
  depends_on "ca-certificates" => :build
  depends_on "cmake" => :build
  depends_on "composer" => :build
  depends_on "coreutils" => :build
  depends_on "curl" => :build
  depends_on "diffutils" => :build
  depends_on "ed" => :build
  depends_on "espeak-ng" => :build
  depends_on "ffmpeg" => :build
  depends_on "file-formula" => :build
  depends_on "findutils" => :build
  depends_on "flang" => :build
  depends_on "flex" => :build
  depends_on "gawk" => :build
  depends_on "gettext" => :build
  depends_on "git" => :build
  depends_on "gnu-sed" => :build
  depends_on "gnu-tar" => :build
  depends_on "gnu-which" => :build
  depends_on "go" => :build
  depends_on "gpatch" => :build
  depends_on "gperf" => :build
  depends_on "grep" => :build
  depends_on "gzip" => :build
  depends_on "harper" => :build
  depends_on "help2man" => :build
  depends_on "jq" => :build
  depends_on "kandelo-exchange" => :build
  depends_on "kandelo-memgroup" => :build
  depends_on "kandelo-xtask" => [:build, :test]
  # Everything below, with what it needs to run, is in the image.
  depends_on "ldc" => :build
  depends_on "less" => :build
  depends_on "lhasa" => :build
  depends_on "libtool" => :build
  depends_on "links" => :build
  depends_on "linux-run" => :build
  depends_on "login" => :build
  depends_on "lsof" => :build
  depends_on "make" => :build
  depends_on "mandoc" => :build
  depends_on "mariadb" => :build
  depends_on "meson" => :build
  depends_on "modeset" => :build
  depends_on "nano" => :build
  depends_on "ncurses" => :build
  depends_on "netcat" => :build
  depends_on "nethack" => :build
  depends_on "ninja" => :build
  depends_on "node" => :build
  depends_on "perl" => :build
  depends_on "php" => :build
  depends_on "pkgconf" => :build
  depends_on "posix-utils-lite" => :build
  depends_on "procps" => :build
  depends_on "python@3.15" => :build
  depends_on "redis" => :build
  depends_on "ruby" => :build
  depends_on "rust" => :build
  depends_on "sqlite" => :build
  depends_on "sudo" => :build
  depends_on "swift" => :build
  depends_on "sysklogd" => :build
  depends_on "texinfo" => :build
  depends_on "tmux" => :build
  depends_on "toybox" => :build
  depends_on "tree" => :build
  depends_on "unzip" => :build
  depends_on "util-linux" => :build
  depends_on "vim" => :build
  depends_on "wasm-fork-instrument" => :build
  depends_on "wasm-tools" => :build
  depends_on "wget" => :build
  depends_on "xz" => :build
  depends_on "zig" => :build
  depends_on "zip" => :build
  depends_on "zstd" => :build

  # The system Homebrew runs on: Kandelo's C library, compiler and settings. As a disk
  # and the files that disk fetches when a program first opens them.
  resource "base" do
    url "https://github.com/Automattic/kandelo/releases/download/v0.1.0/kandelo-base-0.1.0.tar"
    sha256 "784661128713a3c4050107d8c2f7bf11fb08bbefe27545252cf5a9b8425f37e7"
  end

  deny_network_access!

  def install
    resource("base").stage { (buildpath/"base").install Dir["*"] }

    formulae = deps.map(&:to_formula).reject { |f| f.name == "kandelo-xtask" }
    formulae = formulae.flat_map { |f| [f, *f.runtime_formula_dependencies] }.uniq(&:name).sort_by(&:name)

    # The formulae are the image's system: their files are in /usr, /etc and /var, without a Cellar or links to it,
    # so that `brew` in the image starts with an empty one. Each is an archive that the image fetches when a program
    # first opens one of its files.
    #
    # Homebrew doesn't link keg-only formulae, because their files would hide another's. LLVM's would hide the
    # compiler of Kandelo's SDK.
    private_formulae = formulae.select { |f| f.keg_only? || f.name == "llvm" }
    private_options = private_formulae.flat_map { |f| ["--private", f.name] }
    archives = "base/programs/homebrew"
    manifest = ["# @section homebrew"]
    manifest += Utils.safe_popen_read(
      "kandelo-xtask", "vfs-image", "lay-out-kegs", "--cellar", HOMEBREW_CELLAR, "--base", "base/base.kandelo-disk",
      *private_options, "--setuid", "/usr/bin/sudo", "--without", "/etc/sudoers", "--without", "/usr/bin/login",
      "--out", archives, *formulae.map(&:name)
    ).lines(chomp: true)

    # Kandelo's base system has some of these programs in /bin. They are the same as those in /usr/bin here.
    directories = (formulae - private_formulae).flat_map { |f| [f.opt_bin, f.opt_libexec/"gnubin"] }
    programs = directories.select(&:directory?).flat_map(&:children).map { |file| file.basename.to_s }
    describe = Utils.safe_popen_read("kandelo-xtask", "vfs-image", "describe", "base/base.kandelo-disk")
    entries = JSON.parse(describe).fetch("entries")
    base_programs = entries.map { |entry| Pathname(entry.fetch("path")) }
    base_programs.select! { |path| %w[/bin /usr/bin].include?(path.dirname.to_s) }
    base_programs.each do |path|
      next if path.dirname.to_s != "/bin" || path.basename.to_s == "login" || programs.exclude?(path.basename.to_s)

      manifest << "#{path} l 0777 0 0 target=/usr#{path} package=homebrew replaces=#{path}"
    end

    # toybox and posix-utils-lite have the utilities that no other formula here has.
    utilities = formula_opt_libexec("toybox").glob("bin/*").to_h { |file| [file.basename.to_s, "/usr/bin/toybox"] }
    posix_major = Formula["posix-utils-lite"].version.major
    formula_opt_bin("posix-utils-lite").children.each do |file|
      utilities[file.basename.to_s] ||= "/usr/lib/posix-utils-lite-#{posix_major}/bin/#{file.basename}"
    end
    utilities.sort.each do |name, target|
      next if programs.include?(name)

      path = base_programs.find { |file| file.basename.to_s == name }
      place = path || "/usr/bin/#{name}"
      line = "#{place} l 0777 0 0 target=#{target}"
      line += " package=homebrew replaces=#{path}" if path
      manifest << line
    end

    # The system starts with `login`, so it is in the image itself. It runs as root to read the passwords.
    cp formula_opt_bin("login")/"login", "base/login"
    manifest << "/bin/login f 4755 0 0 src=login package=homebrew replaces=/bin/login"
    manifest << "/usr/bin/login l 0777 0 0 target=../../bin/login"

    # `man` finds a page in mandoc's index. Homebrew names its `man` bsdman, and mandoc acts by the name it is called
    # by. The base system's own shows only a few pages.
    pages = formulae.flat_map { |f| (f.opt_share/"man").glob("man*/*") + (f.opt_libexec/"gnuman").glob("man*/*") }
    # npm keeps its pages with its own files. Homebrew links them after it installs node.
    npm_pages = formula_opt_libexec("node").glob("lib/node_modules/npm/man/man*/*")
    manifest += npm_pages.map { |page| "/usr/share/man/#{page.dirname.basename} d 0755 0 0" }.uniq
    manifest += npm_pages.map do |page|
      name = "#{page.dirname.basename}/#{page.basename}"
      "/usr/share/man/#{name} l 0777 0 0 target=/usr/lib/node/lib/node_modules/npm/man/#{name}"
    end
    pages += npm_pages
    pages.select(&:file?).each do |page|
      directory = buildpath/"man"/page.dirname.basename
      directory.mkpath
      rm directory/page.basename if (directory/page.basename).exist?
      cp page, directory
      # GNU programs and their pages have their usual names in the image, without Homebrew's `g`.
      prefixed = directory/"g#{page.basename}"
      rm prefixed if page.symlink? && page.readlink.basename == prefixed.basename && prefixed.exist?
    end
    system Formula["mandoc"].opt_sbin/"bsdmakewhatis", buildpath/"man"
    (buildpath/"base").install "man/mandoc.db"
    (buildpath/"base/man").write "#!/bin/sh\nexec /usr/bin/bsdman \"$@\"\n"

    # Kandelo's own settings for some of the formulae, which name Homebrew's directories.
    settings = %w[man.conf profile.d/linux-run.sh profile.d/man.sh profile.d/node.sh]
    cd "images/vfs/manifests/shell/files" do
      settings.each do |file|
        inreplace "etc/#{file}", "/usr/local/", "/usr/", audit_result: false
        (buildpath/"base/etc"/file).dirname.install "etc/#{file}"
        manifest << "/etc/#{file} f 0644 0 0 src=etc/#{file}"
      end
    end

    llvm_major = Formula["llvm"].version.major
    llvm = "../lib/llvm-#{llvm_major}/bin"
    manifest += <<~EOS.lines(chomp: true)
      /usr/bin/man f 0755 0 0 src=man package=homebrew replaces=/usr/bin/man
      /usr/share/man/mandoc.db f 0644 0 0 src=mandoc.db
      /usr/bin/apropos l 0777 0 0 target=bsdapropos
      /usr/bin/whatis l 0777 0 0 target=bsdwhatis
      /usr/bin/makewhatis l 0777 0 0 target=bsdmakewhatis
      /usr/bin/python l 0777 0 0 target=python3
      /usr/bin/llvm-cov l 0777 0 0 target=#{llvm}/llvm-cov
      /usr/bin/llvm-profdata l 0777 0 0 target=#{llvm}/llvm-profdata
      remove /usr/bin/arch package=homebrew
      remove /usr/bin/chcon package=homebrew
      remove /usr/bin/runcon package=homebrew
      /usr/sbin/chroot l 0777 0 0 target=../bin/chroot package=homebrew replaces=/usr/sbin/chroot
      /etc/ca-certificates d 0755 0 0
      /etc/ca-certificates/cert.pem l 0777 0 0 target=/etc/ssl/cert.pem
      /etc/openssl@4/cert.pem l 0777 0 0 target=/etc/ssl/cert.pem
    EOS

    # Homebrew's prefix belongs to the user who runs `brew`. NetHack writes its saved games and scores there.
    directories = entries.select { |entry| entry["kind"] == "dir" }.map { |entry| entry["path"] }
    directories = directories.grep(%r{\A#{HOMEBREW_PREFIX}(/|\z)}o)
    directories += ["#{HOMEBREW_PREFIX}/share/nethack", "#{HOMEBREW_PREFIX}/share/nethack/save"]
    manifest += directories.map { |directory| "#{directory} d 0755 1000 1000" }
    touch buildpath/"base/empty"
    %w[perm record logfile xlogfile].each do |file|
      manifest << "#{HOMEBREW_PREFIX}/share/nethack/#{file} f 0644 1000 1000 src=empty"
    end

    (buildpath/"base/homebrew.kandelo-manifest").write "#{manifest.join("\n")}\n"
    pkgshare.mkpath
    system "kandelo-xtask", "vfs-image", "build", "base/homebrew.kandelo-manifest#homebrew", "base",
           "--base", "base/base.kandelo-disk", "--repo-root", "base",
           "-o", pkgshare/"shell.kandelo-disk", "--compress"
    pkgshare.install "base/programs"
  end

  test do
    image = JSON.parse(shell_output("kandelo-xtask vfs-image describe #{pkgshare}/shell.kandelo-disk"))
    paths = image.fetch("entries").map { |entry| entry["path"] }
    %w[flang git ldc2 node python3.15 sudo swiftc vim zig].each do |program|
      assert_includes paths, "/usr/bin/#{program}"
    end
    refute_includes paths, "#{HOMEBREW_CELLAR}/git"
    assert_path_exists pkgshare/"programs/homebrew/git.zip"
  end
end
