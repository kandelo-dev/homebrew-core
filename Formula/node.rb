class Node < Formula
  desc "Open-source, cross-platform JavaScript runtime environment"
  homepage "https://nodejs.org/"
  # Node's own engine, V8, needs a CPU to generate code for. On Kandelo, Node runs
  # on Firefox's engine, SpiderMonkey, behind an adapter with V8's interface that
  # Kandelo maintains. The adapter fits this version of Node and of SpiderMonkey.
  url "https://nodejs.org/dist/v26.13.0/node-v26.13.0.tar.xz"
  sha256 "263f639ecfa7a17b49438d76cdbf9aff73179e3c7cb789da69b900718427fa2e"
  license all_of: ["MIT", "MPL-2.0", "GPL-2.0-or-later", "Apache-2.0", "BSD-3-Clause"]
  compatibility_version 1

  livecheck do
    url "https://nodejs.org/dist/"
    regex(%r{href=["']?v?(\d+(?:\.\d+)+)/?["' >]}i)
  end

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "063184f438bb228993bf4373c75bc59c591aa0855af1faaccced0deed01db9f2"
    sha256 wasm32_kandelo: "6912c20abd87f5e9faa780c192b7bd240489d15ba9194995b05219d5b5615f55"
  end

  depends_on "cbindgen" => :build
  depends_on "cmake" => :build
  depends_on "pkgconf" => :build
  depends_on "python@3.15" => :build
  depends_on "rust" => :build
  depends_on "ada-url"
  depends_on "brotli"
  depends_on "c-ares"
  depends_on "hdrhistogram_c"
  depends_on "icu4c@79"
  depends_on "libffi"
  depends_on "libnghttp2"
  depends_on "libuv"
  depends_on "llhttp"
  depends_on "merve"
  depends_on "nbytes"
  depends_on "openssl@4"
  depends_on "simdjson"
  depends_on "sqlite"
  depends_on "uvwasi"
  depends_on "zstd"

  uses_from_macos "llvm" => :build
  uses_from_macos "m4" => :build

  on_linux do
    depends_on "zlib-ng-compat"
  end

  link_overwrite "bin/npm", "bin/npx"

  resource "kandelo" do
    url "https://github.com/Automattic/kandelo/archive/refs/tags/v0.1.0.tar.gz"
    sha256 "a37dd0780a3f895aad6bdb1d1b94142d272b385507c757303616358f511ab354"
  end

  # Turns TypeScript into JavaScript. Node bundles it as WebAssembly, which this Node can't run yet.
  resource "amaro" do
    url "https://github.com/nodejs/amaro/archive/aa10506eb6115cbc7571237d6d1cfff20753ef9c.tar.gz"
    sha256 "df8672f7eb435d80007813f40af7c68ae6ea3d92395ad949b598311f1d210e90"
  end

  resource "serde-wasm-bindgen" do
    url "https://static.crates.io/crates/serde-wasm-bindgen/serde-wasm-bindgen-0.6.5.crate"
    sha256 "8302e169f0eddcc139c70f139d19d6467353af16f9fce27e8c30158036a1e16b"
  end

  resource "spidermonkey" do
    url "https://archive.mozilla.org/pub/firefox/releases/153.7.0esr/source/firefox-153.7.0esr.source.tar.xz"
    sha256 "7f8715ee7de2cf36a156216a9b1c7f26d1653010e65793bb2fce66e12edb6ea0"
  end

  # We track major/minor from upstream Node releases.
  # We will accept *important* npm patch releases when necessary.
  resource "npm" do
    url "https://registry.npmjs.org/npm/-/npm-11.20.0.tgz"
    sha256 "d1a92f40e6c407b84c3a00c3cf978a10b24fd42f153c527e2016cef7bb34a483"

    livecheck do
      url "https://raw.githubusercontent.com/nodejs/node/refs/tags/v#{LATEST_VERSION}/deps/npm/package.json"
      strategy :json do |json|
        json["version"]
      end
    end
  end

  allow_network_access! :test

  def python3
    which("python3.15")
  end

  # Kandelo's patches, adapter and scripts for Node, SpiderMonkey and Amaro.
  def port
    buildpath/"kandelo-port/packages/registry"
  end

  def apply_patches(patches, dir)
    patches.sort.each { |patch| system "patch", "--batch", "-F0", "-p1", "-d", dir, "-i", patch }
  end

  def fetch
    (buildpath/"kandelo-port").install resource("kandelo")
    amaro = buildpath/"amaro"
    amaro.install resource("amaro")
    apply_patches port.glob("node-amaro/patches/*.patch"), amaro

    swc = amaro/"deps/swc"
    cp port.glob("node-amaro/src/kandelo_{native,values}.rs"), swc/"bindings/binding_typescript_wasm/src"
    resource("serde-wasm-bindgen").stage do
      system python3, port/"node-amaro/prepare-native-serde.py", Pathname.pwd,
             swc/"bindings/kandelo_serde_values", port/"node-amaro/src/kandelo_js.rs"
    end
    inreplace swc/"Cargo.toml", /^members = \[.*?^\]/m, 'members = ["bindings/binding_typescript_wasm"]'
    rm swc/".cargo/config.toml" # its flags need a nightly Rust
    system "cargo", "fetch", "--manifest-path", swc/"Cargo.toml", "--target", "host-tuple"
  end

  def install
    ENV["PYTHON"] = python3
    ENV.append_to_cflags "-D__kandelo__=1"
    node_source = buildpath/"node-unpatched"
    tracing = buildpath/"tracing"
    core = buildpath/"core"
    bridge = buildpath/"bridge"
    engine = buildpath/"engine"

    # The adapter is built from parts of Node's source as released.
    (node_source/"deps").mkpath
    cp_r ["src", "LICENSE"], node_source
    cp_r "deps/v8", node_source/"deps"

    # Kandelo's scripts call its compiler and archiver by these names.
    shims = buildpath/"shims"
    %w[cc c++ ar nm].each do |tool|
      (shims/"wasm32posix-#{tool}").write "#!/bin/sh\nexec #{tool} \"$@\"\n"
      chmod "+x", shims/"wasm32posix-#{tool}"
    end
    ENV.prepend_path "PATH", shims

    core_port = port/"spidermonkey-core"
    # Kandelo's own build uses Rust's bare WebAssembly target; here Rust has one for Kandelo.
    rm core_port/"base-patches/0002-kandelo-rust-target.patch"
    source = buildpath/"spidermonkey"
    source.install resource("spidermonkey")
    system python3, core_port/"apply-engine-patches.py", "--source", source, "--package", core_port,
           "--receipt", buildpath/"spidermonkey-patches.json"
    cp core_port/"platform/getrandom.rs", source/"build/rust/getrandom/kandelo_getrandom.rs"
    inreplace source.glob("build/rust/getrandom/{kandelo_getrandom,lib}.rs"),
              'target_os = "unknown"', 'target_os = "kandelo"'
    cp core_port/"platform/wasm_binary_symbols.py", source/"python/mozbuild/mozbuild/action"
    # KANDELO-REVISIT: drop once Kandelo can fork a program with more than 4096 mappings, which
    # Cargo has with all of Firefox's crates loaded. Mozilla's js/src/make-source-package.py
    # keeps only the engine's crates too.
    inreplace source/"Cargo.toml", /^members = \[$.*?^\]$/m, <<~TOML.chomp
      members = [
        "js/src/rust",
        "js/src/builtin/normalizer_glue",
      ]
    TOML
    # Mozilla's description of the build machine stops at a system it doesn't know.
    inreplace source/"testing/mozbase/mozinfo/mozinfo/mozinfo.py", '("solaris", "sunos5")', '("kandelo",)'
    # KANDELO-REVISIT: drop once Kandelo's Cargo changes vendored crates too, not only those
    # it downloads. As Cargo does, use the libc crate that Rust's standard library is built from.
    libc = source/"third_party/rust/libc"
    libc_version = (libc/"Cargo.toml").read[/^version = ".+"$/]
    checksum = JSON.parse((libc/".cargo-checksum.json").read).fetch("package")
    rm_r libc
    cp_r formula_opt_prefix("rust").glob("lib/rustlib/src/rust/library/vendor/libc-0.2.*").first, libc
    inreplace libc/"Cargo.toml", /^version = ".+"$/, libc_version, global: false
    rm libc/".cargo-checksum.json", force: true
    (libc/".cargo-checksum.json").write JSON.generate(files: {}, package: checksum)
    # KANDELO-REVISIT: drop once GNU config recognises Kandelo and Firefox ships that version.
    cp Dir["/usr/share/automake-*/config.{guess,sub}"], source/"build/autoconf"

    objdir = buildpath/"spidermonkey-build"
    (buildpath/"mozconfig").write <<~SH
      export RUSTFLAGS='--cfg=getrandom_backend="custom"'
      ac_add_options --enable-project=js
      ac_add_options --host=wasm32-unknown-kandelo
      ac_add_options --target=wasm32-unknown-kandelo
      ac_add_options --prefix=#{core}
      ac_add_options --disable-bootstrap
      ac_add_options --disable-clang-plugin
      ac_add_options --disable-debug
      ac_add_options --disable-debug-symbols
      ac_add_options --disable-jemalloc
      ac_add_options --disable-jit
      ac_add_options --disable-js-shell
      ac_add_options --disable-shared-js
      ac_add_options --disable-tests
      ac_add_options --enable-icu4x
      ac_add_options --enable-optimize=-O2
      ac_add_options --enable-release
      ac_add_options --enable-shared-memory
      ac_add_options --with-intl-api
      ac_add_options --with-system-icu
      ac_add_options --with-system-zlib
      mk_add_options MOZ_OBJDIR=#{objdir}
      mk_add_options MOZ_MAKE_FLAGS="-j#{ENV.make_jobs}"
    SH
    with_env(
      MOZCONFIG:                               buildpath/"mozconfig",
      MOZBUILD_STATE_PATH:                     buildpath/"mozbuild",
      MACH_BUILD_PYTHON_NATIVE_PACKAGE_SOURCE: "none",
      CC:                                      "#{ENV.cc} -D__kandelo__=1",
      CXX:                                     "#{ENV.cxx} -D__kandelo__=1",
      HOST_CC:                                 "#{ENV.cc} -D__kandelo__=1",
      HOST_CXX:                                "#{ENV.cxx} -D__kandelo__=1",
      CFLAGS:                                  "#{ENV.cflags} -D_GNU_SOURCE",
      CXXFLAGS:                                "#{ENV.cxxflags} -D_GNU_SOURCE -fexceptions",
    ) do
      cd(source) { system "./mach", "--no-interactive", "build" }
      system "make", "-C", objdir/"js/src/build", "STATIC_LIBRARY_NAME=js_static", "install"
    end
    ln_s "wasm32-unknown-kandelo", objdir/"wasm32-unknown-unknown"
    system python3, core_port/"install-core.py", "--object", objdir, "--output", core,
           "--source", source, "--patch-receipt", buildpath/"spidermonkey-patches.json"

    # V8's trace events, which don't need V8's engine.
    tracing_source = buildpath/"tracing-source"
    cp_r node_source, tracing_source
    apply_patches port.glob("v8-tracing/patches/*.patch"), tracing_source/"deps/v8"
    system "cmake", "-S", port/"v8-tracing/cmake", "-B", "build-tracing",
           "-DCMAKE_CXX_SCAN_FOR_MODULES=OFF", "-DNODE_SOURCE_DIR=#{tracing_source}",
           *std_cmake_args(install_prefix: tracing, install_libdir: "lib")
    system "cmake", "--build", "build-tracing"
    system "cmake", "--install", "build-tracing"

    ENV["WASM_POSIX_DEP_WORK_DIR"] = work = buildpath/"bridge-work"
    work.mkpath
    with_env(PKG_CONFIG_PATH: "#{core}/lib/pkgconfig:#{ENV.fetch("PKG_CONFIG_PATH")}") do
      system python3, port/"spidermonkey-node/bridge/build-bridge.py",
             "--repository", buildpath/"kandelo-port", "--work", work/"bridge",
             "--node-source", node_source, "--core", core, "--libcxx", "/usr",
             "--libuv", formula_opt_prefix("libuv"), "--tracing", tracing, "--output", bridge
    end
    (engine/"include").mkpath
    (engine/"lib").mkpath
    cp_r [*bridge.glob("include/*"), *tracing.glob("include/*")], engine/"include"
    cp [core, bridge, tracing].flat_map { |dir| dir.glob("lib/*.a") }, engine/"lib"
    system python3, port/"spidermonkey-node/check-engine-sdk.py", "--core", core, "--bridge", bridge,
           "--tracing", tracing, "--sysroot", engine, "--output", buildpath/"engine-config"

    # Node loads these two when it first needs them, in place of their WebAssembly versions.
    swc = buildpath/"amaro/deps/swc"
    with_env(CARGO_PROFILE_RELEASE_LTO: "false", CARGO_PROFILE_RELEASE_PANIC: "unwind",
             RUSTFLAGS: "-Crelocation-model=pic", CFLAGS: "#{ENV.cflags} -fPIC") do
      system "cargo", "build", "--jobs", ENV.make_jobs, "--lib", "--release", "--offline",
             "--manifest-path", swc/"Cargo.toml", "--package", "binding_typescript_wasm",
             "--features", "kandelo-native", "--target", "host-tuple"
    end
    exports = %w[transform_values abi_version transform result_bytes result_release]
    lib.mkpath
    system ENV.cc, "-shared", "-Wl,--no-export-dynamic", *exports.map { |name| "-Wl,--export=kandelo_amaro_#{name}" },
           swc.glob("target/*/release/libbinding_typescript_wasm.a").first,
           "-lunwind-module", "-o", lib/shared_library("libnode-amaro")

    parser = buildpath/"deps/undici/src/deps/llhttp"
    parser_port = port/"node-undici-llhttp"
    system python3, parser_port/"namespace-prefix.py", parser, buildpath/"undici-llhttp.h"
    system ENV.cc, "-shared", "-fPIC", "-fvisibility=hidden", "-include", buildpath/"undici-llhttp.h",
           "-I#{parser}/include", "-I#{parser_port}", *parser.glob("src/*.c"), parser_port/"provider.c",
           "-Wl,--no-export-dynamic", "-Wl,--export=kandelo_undici_llhttp_get_api_v1",
           "-o", lib/shared_library("libnode-undici-llhttp")

    node_port = port/"spidermonkey-node"
    # libuv has no 64-bit `stat` call of its own on Kandelo, which these two use.
    rm node_port.glob("patches/{0020,0021}-*.patch")
    apply_patches node_port.glob("patches/*.patch"), buildpath
    apply_patches node_port.glob("bridge/native-source-patches/*.patch"), buildpath
    cp [node_port/"node_amaro.cc", node_port/"node_undici_llhttp.cc",
        *port.glob("node-amaro/src/*.h"), port/"node-undici-llhttp/kandelo_undici_llhttp.h"], "src"
    inreplace ["src/node_amaro.cc", "src/node_undici_llhttp.cc"], "/usr/lib/libnode", "#{lib}/libnode"

    # Use the TypeScript library in place of the WebAssembly in Amaro's wrapper.
    backend = (port/"node-amaro/src/native-backend.js").read.sub(/^export default /, "module2.exports = ")
    inreplace "deps/amaro/dist/index.js",
              %r{(?<="lib/wasm\.js"\(exports2, module2\) \{\n).*?(?=^  \}\n\}\);)}m, backend

    # Ensure Homebrew deps are used
    rm_r(["deps/icu-small", "deps/npm"])

    # Never install the bundled "npm", always prefer our
    # installation from tarball for better packaging control.
    args = %W[
      --prefix=#{prefix}
      --dest-cpu=wasm32
      --dest-os=kandelo
      --without-bundled-v8
      --without-inspector
      --without-node-snapshot
      --without-npm
      --with-intl=system-icu
      --openssl-use-def-ca-store
      --disable-single-executable-application
    ]

    # Devendor libraries available as formulae. The following maps the name
    # used in configure (e.g. `--shared-<flag>`) to the bundled subdirectory
    # and corresponding formula name as these can all differ.
    # simdutf stays bundled because the adapter is built with that copy.
    {
      # flag name         sub-directory                formula name
      "ada"           => ["ada",                       "ada-url"],
      "brotli"        => ["brotli",                    "brotli"],
      "cares"         => ["cares",                     "c-ares"],
      "ffi"           => ["libffi",                    "libffi"],
      "hdr-histogram" => ["histogram",                 "hdrhistogram_c"],
      "http-parser"   => ["llhttp",                    "llhttp"],
      "libuv"         => ["uv",                        "libuv"],
      "merve"         => ["merve",                     "merve"],
      "nbytes"        => ["nbytes",                    "nbytes"],
      "nghttp2"       => ["nghttp2",                   "libnghttp2"],
      "openssl"       => ["openssl/openssl",           "openssl@4"],
      "simdjson"      => ["simdjson",                  "simdjson"],
      "sqlite"        => ["sqlite",                    "sqlite"],
      "uvwasi"        => ["uvwasi",                    "uvwasi"],
      "zlib"          => ["zlib",                      "zlib-ng-compat"],
      "zstd"          => ["zstd",                      "zstd"],
    }.each do |flag, (subdir, formula)|
      rm_r(buildpath/"deps"/subdir)
      args << "--shared-#{flag}"
      args << "--shared-#{flag}-includes=#{formula_opt_include(formula)}"
      args << "--shared-#{flag}-libpath=#{formula_opt_lib(formula)}"
    end

    # Node only sets this when it builds for another system.
    ENV["GYP_DEFINES"] = "host_os=kandelo"
    ENV.prepend_path "PKG_CONFIG_PATH", buildpath/"engine-config"
    ENV.append "CFLAGS", "-DUV_PLATFORM_KANDELO=1"
    ENV.append "CXXFLAGS", "-DUV_PLATFORM_KANDELO=1 -DV8_PLATFORM_KANDELO=1 " \
                           "-isystem #{engine}/include/kandelo-node-engine -isystem #{engine}/include"
    # Add-ons import Node's functions from this module.
    ENV.append "LDFLAGS", "-Wl,--kandelo-provide-import-module=napi"

    system "./configure", *args
    # A plain `make` also builds test programs, which need parts of V8 that the adapter doesn't have.
    system "make", "-C", "out", "BUILDTYPE=Release", "node"
    system python3, "tools/install.py", "install", "--dest-dir", "", "--prefix", prefix

    # Allow npm to find Node before installation has completed.
    ENV.prepend_path "PATH", bin

    bootstrap = buildpath/"npm_bootstrap"
    bootstrap.install resource("npm")
    # These dirs must exists before npm install.
    (libexec/"lib").mkpath
    system "node", bootstrap/"bin/npm-cli.js", "install", "--loglevel=silly", "--global",
           "--prefix=#{libexec}", resource("npm").cached_download

    # The `package.json` stores integrity information about the above passed
    # in `cached_download` npm resource, which breaks `npm -g outdated npm`.
    # This copies back over the vanilla `package.json` to fix this issue.
    (libexec/"lib/node_modules/npm").install bootstrap/"package.json"

    # These symlinks are never used & they've caused issues in the past.
    rm_r libexec/"share" if (libexec/"share").exist?

    # Create temporary npm and npx symlinks until post_install is done.
    bin.install_symlink libexec/"lib/node_modules/npm/bin/npm-cli.js" => "npm"
    bin.install_symlink libexec/"lib/node_modules/npm/bin/npx-cli.js" => "npx"

    # Use the _npm completion included in Zsh rather than generating broken completion
    generate_completions_from_executable(bin/"npm", "completion", shells: [:bash], shell_parameter_format: :none)

    (libexec/"lib/node_modules/npm/npmrc").write("prefix = #{HOMEBREW_PREFIX}\n")
  end

  # Replace npm but preserve all other modules across node updates/upgrades.
  # The bin symlink is to overwrite the temporary npm and npx symlinks to use
  # global path. Also create manpage symlinks (or overwrite the old ones).
  post_install_steps do
    mkdir_p "{{HOMEBREW_PREFIX}}/lib/node_modules"
    mkdir_p "{{HOMEBREW_PREFIX}}/share/man/man1"
    mkdir_p "{{HOMEBREW_PREFIX}}/share/man/man5"
    mkdir_p "{{HOMEBREW_PREFIX}}/share/man/man7"
    if_path_exists "{{HOMEBREW_PREFIX}}/lib/node_modules/npm" do
      remove "{{HOMEBREW_PREFIX}}/lib/node_modules/npm", recursive: true
    end
    copy "{{libexec}}/lib/node_modules/npm", "{{HOMEBREW_PREFIX}}/lib/node_modules", recursive: true
    symlink "{{HOMEBREW_PREFIX}}/lib/node_modules/npm/bin/npm-cli.js", "{{bin}}/npm", overwrite: true
    symlink "{{HOMEBREW_PREFIX}}/lib/node_modules/npm/bin/npx-cli.js", "{{bin}}/npx", overwrite: true
    symlink "{{HOMEBREW_PREFIX}}/lib/node_modules/npm/man/man1/{npm,npx,package-}*",
            "{{HOMEBREW_PREFIX}}/share/man/man1", overwrite: true, source_glob: true
    symlink "{{HOMEBREW_PREFIX}}/lib/node_modules/npm/man/man5/{npm,npx,package-}*",
            "{{HOMEBREW_PREFIX}}/share/man/man5", overwrite: true, source_glob: true
    symlink "{{HOMEBREW_PREFIX}}/lib/node_modules/npm/man/man7/{npm,npx,package-}*",
            "{{HOMEBREW_PREFIX}}/share/man/man7", overwrite: true, source_glob: true
  end

  test do
    path = testpath/"test.js"
    path.write "console.log('hello');"

    output = shell_output("#{bin}/node #{path}").strip
    assert_equal "hello", output
    output = shell_output("#{bin}/node -e 'console.log(new Intl.NumberFormat(\"en-EN\").format(1234.56))'").strip
    assert_equal "1,234.56", output

    output = shell_output("#{bin}/node -e 'console.log(new Intl.NumberFormat(\"de-DE\").format(1234.56))'").strip
    assert_equal "1.234,56", output

    output = shell_output("#{bin}/node -e 'console.log(new Temporal.Instant(0n).toString())'").strip
    assert_equal "1970-01-01T00:00:00Z", output

    # make sure npm can find node
    ENV.prepend_path "PATH", opt_bin
    ENV.delete "NVM_NODEJS_ORG_MIRROR"
    assert_equal which("node"), opt_bin/"node"
    assert_path_exists HOMEBREW_PREFIX/"bin/npm", "npm must exist"
    assert_predicate HOMEBREW_PREFIX/"bin/npm", :executable?, "npm must be executable"
    npm_args = ["-ddd", "--cache=#{HOMEBREW_CACHE}/npm_cache", "--build-from-source"]
    system HOMEBREW_PREFIX/"bin/npm", *npm_args, "install", "npm@latest"
    system HOMEBREW_PREFIX/"bin/npm", *npm_args, "install", "nan"
    assert_path_exists HOMEBREW_PREFIX/"bin/npx", "npx must exist"
    assert_predicate HOMEBREW_PREFIX/"bin/npx", :executable?, "npx must be executable"
    assert_match "< hello >", shell_output("#{HOMEBREW_PREFIX}/bin/npx --yes cowsay hello")

    # In place of homebrew-core's WASI test: this Node doesn't run WebAssembly yet.
    # Node loads its TypeScript library and its `fetch` parser when they are first used.
    (testpath/"types.ts").write "const n: number = 7;\nconsole.log(n);\n"
    assert_equal "7", shell_output("#{bin}/node types.ts").strip
    (testpath/"fetch.mjs").write <<~JAVASCRIPT
      import http from "node:http";
      const server = http.createServer((request, response) => response.end("fetched"));
      await new Promise((resolve) => server.listen(0, "127.0.0.1", resolve));
      const response = await fetch(`http://127.0.0.1:${server.address().port}/`);
      console.log(await response.text());
      server.close();
    JAVASCRIPT
    assert_equal "fetched", shell_output("#{bin}/node fetch.mjs").strip
  end
end
