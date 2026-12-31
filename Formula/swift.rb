class Swift < Formula
  desc "High-performance system programming language"
  homepage "https://www.swift.org"
  # NOTE: Keep version in sync with resources below
  url "https://github.com/swiftlang/swift/archive/refs/tags/swift-6.4.4-RELEASE.tar.gz"
  sha256 "610eac504e85cb2d4c1137ba27354f17c61178d8769d2aa37d7e6ef2f3d8a788"
  license "Apache-2.0"
  compatibility_version 1

  # This uses the `GithubLatest` strategy because a `-RELEASE` tag is often
  # created several days before the version is officially released.
  livecheck do
    url :stable
    regex(/swift[._-]v?(\d+(?:\.\d+)+)/i)
    strategy :github_latest
  end

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "dbe1996be171f6dbd41b6ab5768b92e6684b3edb0a27cb1bf86acd4e4923dfc1"
    sha256 wasm32_kandelo: "605e7c0d7e814fe1dab2903ba2534a0fce3950acc0e15069bbfe9180271bce82"
  end

  keg_only :provided_by_macos

  depends_on "cmake" => :build
  depends_on "ninja" => :build

  depends_on "python@3.15" => :build
  depends_on "zstd"

  uses_from_macos "llvm" => :build

  on_macos do
    # As a starting point, check `minimum_version` in `validate_xcode_compatibility`:
    # https://github.com/swiftlang/swift/tree/swift-#{version}-RELEASE/utils/build-script
    # This is community-sourced so may not be accurate. If the version in this formula
    # is higher then that is likely why.
    depends_on xcode: ["14.3", :build]
  end

  on_linux do
    depends_on "lld" => :build
    depends_on "util-linux"
    depends_on "zlib-ng-compat"

    # Doesn't have to be in sync but does need to be no older than X.(Y - 1).0
    resource "bootstrap" do
      # Swift has no compiler for Kandelo to download, so this one was built from
      # 6.4.4 on another system, in this repository's GitHub Actions.
      url "https://github.com/kandelo-dev/homebrew-core/releases/download/swift-6.4.4-kandelo/swift-6.4.4-kandelo-wasm32.tar.xz"
      sha256 "0644bc8693de788f825567f9cc1ac4439df3c8c958f4e649d7c046daa26f397c"
      on_arm do
        url "https://download.swift.org/swift-6.3.3-release/ubuntu2404-aarch64/swift-6.3.3-RELEASE/swift-6.3.3-RELEASE-ubuntu24.04-aarch64.tar.gz"
        sha256 "47126395429653fa768d370655876ec1b68f6a95c7884f5e4f179700141c9b7f"
      end
      on_intel do
        url "https://download.swift.org/swift-6.3.3-release/ubuntu2404/swift-6.3.3-RELEASE/swift-6.3.3-RELEASE-ubuntu24.04.tar.gz"
        sha256 "da8272a5fddccd65b1529ed0e52e04526e2eadd4237d58d6220efeb973c6cd19"
      end
    end
  end

  # Swift adds RPATHs so we can keep `@rpath` install names. This also avoids
  # needing to patch in `-headerpad_max_install_names` for swift-built dylibs
  preserve_rpath

  fails_with :gcc do
    cause "Currently requires Clang to build successfully."
  end

  resource "llvm-project" do
    url "https://github.com/swiftlang/llvm-project/archive/refs/tags/swift-6.4.4-RELEASE.tar.gz"
    sha256 "200db4c662350780138de7232bc1dee14a3dad5e59bb4b32f4b8bbd5654e68d0"

    livecheck do
      formula :parent
    end

    # Build LLVM on Kandelo; see the patch.
    patch do
      file "Patches/swift/llvm-kandelo.patch"
      type :unofficial
    end

    # Let the clang inside Swift read C headers as Kandelo's cc does; see the patch.
    patch do
      file "Patches/swift/llvm-kandelo-target.patch"
      type :unofficial
    end
  end

  resource "cmark" do
    url "https://github.com/swiftlang/swift-cmark/archive/refs/tags/swift-6.4.4-RELEASE.tar.gz"
    sha256 "3f042e4cda0703cab6d7e5bf6ab4384c41c1e98fa1d61647f0d0e1d434ef7a4d"

    livecheck do
      formula :parent
    end
  end

  resource "swift-experimental-string-processing" do
    url "https://github.com/swiftlang/swift-experimental-string-processing/archive/refs/tags/swift-6.4.4-RELEASE.tar.gz"
    sha256 "3507a5d89aa650db7ce8faba4e57fea11f6fa13a2ee55688999dad25e744fbd9"

    livecheck do
      formula :parent
    end
  end

  # Homebrew-specific patch to make the default resource directory use opt rather than Cellar.
  # This fixes output binaries from `swiftc` having a runpath pointing to the Cellar.
  # This should only be removed if an alternative solution is implemented.
  patch do
    file "Patches/swift/homebrew-resource-dir.diff"
    type :unofficial
  end

  # Let Swift compile programs for Kandelo, and be built there; see the patch.
  patch do
    file "Patches/swift/kandelo.patch"
    type :unofficial
  end

  # Fix a compiler that runs on a 32-bit system; see the patch.
  patch do
    file "Patches/swift/32-bit-host.patch"
    type :unofficial
  end

  # Fix the libraries' exported functions on WebAssembly; see the patch.
  patch do
    file "Patches/swift/wasm-export.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    workspace = buildpath.parent
    build = workspace/"build"

    install_prefix = if OS.mac?
      toolchain_prefix = "/Swift-#{version.major_minor}.xctoolchain"
      "#{toolchain_prefix}/usr"
    else
      # Swift Build expects a `<toolchain>/usr/bin/swiftc` layout
      "/libexec/usr"
    end

    ln_sf buildpath, workspace/"swift"
    resources.each { |r| r.stage(workspace/r.name) }

    extra_cmake_options = []

    mkdir build do
      # List of components to build
      swift_components = %w[
        autolink-driver compiler clang-resource-dir-symlink
        editor-integration license stdlib
      ]
      llvm_components = %w[clang-resource-headers]

      swift_components << (OS.mac? ? "back-deployment" : "sdk-overlay")

      # KANDELO-REVISIT: build swift-syntax and the early swift-driver, and with
      # them macros and Swift's own driver, then Foundation, libdispatch, LLDB,
      # SourceKit and SwiftPM, as homebrew-core does, once they know Kandelo.
      # They bring back homebrew-core's dependencies, such as libxml2.
      # Until then `swiftc` is the driver that is part of the compiler, and
      # programs link with the system's cc, so Swift's own clang isn't built.
      args = %W[
        --host-cc=#{which(ENV.cc)}
        --host-cxx=#{which(ENV.cxx)}
        --release --no-assertions
        --no-swift-stdlib-assertions
        --build-subdir=#{build}
        --jobs=#{ENV.make_jobs}
        --verbose-build

        --skip-early-swift-driver
        --skip-early-swiftsyntax
        --skip-build-clang-tools-extra
        --skip-build-compiler-rt
        --skip-build-lld
        --build-toolchain-only
        --build-runtime-with-host-compiler

        --workspace=#{workspace}
        --install-destdir=#{prefix}
        --toolchain-prefix=#{toolchain_prefix}
        --install-prefix=#{install_prefix}
        --swift-include-tests=0
        --llvm-include-tests=0
        --skip-build-benchmarks
        --build-swift-private-stdlib=0
        --install-swift
        --swift-install-components=#{swift_components.join(";")}
        --install-llvm
        --llvm-install-components=#{llvm_components.join(";")}
      ]

      extra_llvm_cmake_options = []
      extra_swift_cmake_options = %w[
        -DSWIFT_INCLUDE_TEST_BINARIES=OFF
        -DSWIFT_BUILD_SOURCEKIT=OFF
        -DSWIFT_TOOL_LIBSWIFTSCAN_BUILD=OFF
        -DSWIFT_TOOL_SWIFT_SCAN_TEST_BUILD=OFF
      ]

      if OS.mac?
        args += %W[
          --host-target=macosx-#{Hardware::CPU.arch}
          --darwin-deployment-version-osx=#{MacOS.version}
          --swift-darwin-supported-archs=#{Hardware::CPU.arch}
          --swift-darwin-module-archs=x86_64;arm64
        ]
        args << "--swift-enable-backtracing=0" if MacOS.version < :sonoma
        extra_swift_cmake_options += %W[
          -DSWIFT_STANDARD_LIBRARY_SWIFT_FLAGS=-disable-sandbox
          -DSWIFT_HOST_LIBRARIES_RPATH=#{loader_path}
        ]
      else
        clang_bin = which(ENV.cc).dirname
        # Swift's standard library is only a static library on WebAssembly. The
        # other settings are those of Swift's own WebAssembly build, in
        # utils/swift_build_support/swift_build_support/products/wasistdlib.py.
        args += %W[
          --host-target=kandelo-wasm32
          --stdlib-deployment-targets=kandelo-wasm32
          --native-clang-tools-path=#{clang_bin}
          --native-llvm-tools-path=#{formula_opt_bin("llvm")}
          --build-swift-libexec=0
          --build-swift-remote-mirror=0
          --swift-enable-backtracing=0
          --swift-enable-dispatch=0
          --swift-stdlib-has-dladdr=0
          --swift-stdlib-single-threaded-concurrency=1
          --swift-stdlib-stable-abi=1
          --swift-stdlib-supports-backtrace-reporting=0
        ]
        extra_swift_cmake_options += %w[
          -DSWIFT_RUNTIME_CRASH_REPORTER_CLIENT=OFF
          -DSWIFT_STDLIB_COMPACT_ABSOLUTE_FUNCTION_POINTER=ON
          -DSWIFT_STDLIB_HAS_ASLR=OFF
        ]

        # With --build-runtime-with-host-compiler, Swift installs a link to the
        # C headers of its clang in the build directory, not the installed ones.
        llvm_version_file = workspace/"llvm-project/cmake/Modules/LLVMVersion.cmake"
        llvm_major = llvm_version_file.read[/LLVM_VERSION_MAJOR (\d+)/, 1]
        extra_swift_cmake_options << "-DSWIFT_CLANG_RESOURCE_DIR_SYMLINK_INSTALL_TARGET=../clang/#{llvm_major}"

        # KANDELO-REVISIT: drop this once GNU config, whose config.guess LLVM
        # carries, recognises Kandelo.
        cp Dir["/usr/share/automake-*/config.guess"], workspace/"llvm-project/llvm/cmake"
        # Clang searches no system directories by itself for this target.
        extra_llvm_cmake_options << "-DDEFAULT_SYSROOT=/usr"
        # LLVM's own benchmarks read a cycle counter, which WebAssembly has not.
        extra_llvm_cmake_options << "-DLLVM_INCLUDE_BENCHMARKS=OFF"
        # Swift needs clang's libraries and the features.json in its driver's
        # directory, but none of its tools, which are large.
        extra_llvm_cmake_options << "-DCLANG_BUILD_TOOLS=OFF" << "-DCLANG_TOOL_DRIVER_BUILD=ON"
        # LLVM's JIT changes the protection of its memory, which Kandelo's C
        # library does only in programs that link this library.
        ENV.append "LDFLAGS", "-lkandelo-mprotect"
        # KANDELO-REVISIT: drop this once Kandelo limits a program's arguments
        # only by their total size. Some link commands are one argument of
        # `sh -c`, and longer than the 64 KiB Kandelo allows.
        extra_cmake_options << "-DCMAKE_NINJA_FORCE_RESPONSE_FILE=ON"

        ENV.prepend_path "PATH", workspace/"bootstrap/usr/bin"
      end

      args << "--extra-cmake-options=#{extra_cmake_options.join(" ")}"
      args << "--extra-llvm-cmake-options=#{extra_llvm_cmake_options.join(" ")}"
      args << "--extra-swift-cmake-options=#{extra_swift_cmake_options.join(" ")}"

      system "#{workspace}/swift/utils/build-script", *args
    end

    bin.install_symlink Dir["#{prefix}#{install_prefix}/bin/swift*"]
    unless OS.mac?
      # KANDELO-REVISIT: drop this once swift-driver is built. The driver that
      # is part of the compiler warns at every use that it isn't there.
      %w[swift swiftc].each do |cmd|
        rm bin/cmd
        (bin/cmd).write_env_script libexec/"usr/bin"/cmd,
                                   SWIFT_USE_OLD_DRIVER: "1", SWIFT_AVOID_WARNING_USING_OLD_DRIVER: "1"
      end
    end
    elisp.install_symlink "#{prefix}#{install_prefix}/share/emacs/site-lisp/swift-mode.el"
  end

  test do
    # Don't use global cache which is long-lasting and often requires clearing.
    module_cache = testpath/"ModuleCache"
    module_cache.mkdir

    (testpath/"test.swift").write <<~'SWIFT'
      let base = 2
      let exponent_inner = 3
      let exponent_outer = 4
      var answer = 1

      for _ in 1...exponent_outer {
        for _ in 1...exponent_inner {
          answer *= base
        }
      }

      print("(\(base)^\(exponent_inner))^\(exponent_outer) == \(answer)")
    SWIFT
    # WebAssembly can't run code it makes while running, so `swift test.swift`,
    # which compiles a program in memory and runs it there, can't work.
    system bin/"swiftc", "-module-cache-path", module_cache, "-v", "test.swift", "-o", "test"
    assert_equal "(2^3)^4 == 4096\n", shell_output("./test")

    # Test concurrency, regular expressions and the C library
    (testpath/"library-test.swift").write <<~'SWIFT'
      import Musl
      import Synchronization

      actor Counter {
        var count = 0
        func add(_ number: Int) -> Int {
          count += number
          return count
        }
      }

      let counter = Counter()
      let total = Mutex(0)
      await withTaskGroup(of: Int.self) { group in
        for number in 1...4 {
          group.addTask {
            try? await Task.sleep(nanoseconds: 1_000_000)
            return await counter.add(number)
          }
        }
        for await _ in group { total.withLock { $0 += 1 } }
      }
      let url = "https://www.swift.org"
      let host = try Regex("//([a-z.]+)").firstMatch(in: url)![1].substring!
      print("\(host) \(await counter.count) \(total.withLock { $0 }) \(getpid() > 0)")
    SWIFT
    system bin/"swiftc", "-module-cache-path", module_cache, "-O", "library-test.swift", "-o", "library-test"
    assert_equal "www.swift.org 10 4 true\n", shell_output("./library-test")

    # Make sure the default resource directory is not using a Cellar path
    default_resource_dir = JSON.parse(shell_output("#{bin}/swift -print-target-info"))["paths"]["runtimeResourcePath"]
    expected_resource_dir = if OS.mac?
      opt_prefix/"Swift-#{version.major_minor}.xctoolchain/usr/lib/swift"
    else
      opt_libexec/"usr/lib/swift"
    end.to_s
    assert_equal expected_resource_dir, default_resource_dir
  end
end
