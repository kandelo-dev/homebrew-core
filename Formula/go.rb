class Go < Formula
  desc "Open source programming language to build simple/reliable/efficient software"
  homepage "https://go.dev/"
  # Kandelo's changes to Go, below, need WebAssembly work that no Go release has
  # yet, so this is the commit of Go 1.28's development that they are made for.
  url "https://github.com/golang/go/archive/6c49ac311e5642fa5399b46c736295a9dc4eeec9.tar.gz"
  version "1.28-devel"
  sha256 "d8cf6e974c19525714231130345acaf2085b2b840360dd68f72f2c439f2c5429"
  license "BSD-3-Clause"
  compatibility_version 1

  livecheck do
    url "https://go.dev/dl/?mode=json"
    regex(/^go[._-]?v?(\d+(?:\.\d+)+)[._-]src\.t.+$/i)
    strategy :json do |json, regex|
      json.map do |release|
        next if release["stable"] != true
        next if release["files"].none? { |file| file["filename"].match?(regex) }

        release["version"][/(\d+(?:\.\d+)+)/, 1]
      end
    end
  end

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "0b46715213c5dc7b8c12d8b7a0629efccda7b2c224575a1304d2762d44d3ca0d"
    sha256 wasm32_kandelo57: "35fe325602079d3d233f4543f92a01972d3d5eb9c254533976cb298a9990ff20"
    sha256 wasm32_kandelo:   "09d165d66cdd51119207c65e760c75d8e747d089ab4174050f2ce24eb7b7e8c3"
  end

  # Don't update this unless this version cannot bootstrap the new version.
  resource "gobootstrap" do
    # Go has no compiler for Kandelo to download, so this one was built from the
    # same source on Linux, by the workflow on this repository's go-bootstrap branch.
    url "https://github.com/kandelo-dev/homebrew-core/releases/download/go-1.28-devel-kandelo57/go1.28-devel.kandelo-wasm32.tar.gz"
    sha256 "d2c54a6b9ce23e63f6156ec5209cb39dda7c269a0b4bd42c83605eb2153815e6"
  end

  resource "kandelo" do
    url "https://github.com/Automattic/kandelo/archive/baea608998f820db805603f879599699ca481e4b.tar.gz"
    sha256 "c637a43d9c76baf8523516703382aaaf55399cd7a23f27fefbfcfd11bd6a3883"
  end

  # Go's port to Kandelo, which Kandelo maintains as these patches and the
  # generated files in the resource above.
  patch do
    url "https://github.com/Automattic/kandelo/archive/baea608998f820db805603f879599699ca481e4b.tar.gz"
    sha256 "c637a43d9c76baf8523516703382aaaf55399cd7a23f27fefbfcfd11bd6a3883"
    type :unofficial
    apply "sdk/go/patches/0001-cmd-compile-cmd-link-runtime-distinguish-pointer-and.patch",
          "sdk/go/patches/0002-runtime-pprof-use-synthetic-mappings-for-WebAssembly.patch",
          "sdk/go/patches/0003-cmd-internal-obj-wasm-avoid-widening-32-bit-import-r.patch",
          "sdk/go/patches/0004-internal-goarch-cmd-internal-sys-define-the-wasm32-a.patch",
          "sdk/go/patches/0005-cmd-compile-cmd-internal-obj-add-wasm32-code-generat.patch",
          "sdk/go/patches/0006-runtime-cmd-link-reflect-support-wasm32-function-val.patch",
          "sdk/go/patches/0007-runtime-internal-implement-wasm32-runtime-and-assemb.patch",
          "sdk/go/patches/0008-all-share-WebAssembly-library-implementations-with-w.patch",
          "sdk/go/patches/0009-runtime-syscall-use-typed-WASI-pointers-on-wasm32.patch",
          "sdk/go/patches/0010-all-enable-the-wasip1-wasm32-port.patch",
          "sdk/go/patches/0011-Go-Port-Kandelo-runtime-to-upstream-wasm32-architect.patch",
          "sdk/go/patches/0012-Go-Implement-homogeneous-wasm32-cgo-calls-and-callba.patch",
          "sdk/go/patches/0013-cgo-Preserve-wasm32-scalar-and-function-pointer-sema.patch",
          "sdk/go/patches/0014-runtime-Keep-Kandelo-scheduler-clock-reads-nosplit.patch",
          "sdk/go/patches/0015-runtime-Preserve-signal-delivery-at-clock-checkpoint.patch",
          "sdk/go/patches/0016-link-Accept-object-free-Wasm-C-archives.patch",
          "sdk/go/patches/0017-regexp-syntax-Compile-deep-expressions-without-recur.patch",
          "sdk/go/patches/0018-regexp-syntax-Reuse-traversal-storage-and-retain-equ.patch",
          "sdk/go/patches/0019-regexp-syntax-Bound-the-test-only-recursive-oracle-d.patch",
          "sdk/go/patches/0020-Kandelo-Bind-Wasm-executables-to-program-ABI-56.patch",
          "sdk/go/patches/0021-Kandelo-Use-existing-process-and-thread-initializati.patch",
          "sdk/go/patches/0022-Kandelo-Insert-scheduling-checks-in-Go-loops.patch",
          "sdk/go/patches/0023-Enable-file-locking-and-mapped-I-O-for-Go-tools.patch",
          "sdk/go/patches/0024-Select-supported-Go-command-paths-on-Kandelo.patch",
          "sdk/go/patches/0025-Use-channel-page-offsets-for-Go-mmap.patch",
          "sdk/go/patches/0026-syscall-Issue-Kandelo-syscalls-through-Syscall-and-R.patch",
          "sdk/go/patches/0027-net-Resolve-Kandelo-host-names-through-the-kernel.patch",
          "sdk/go/patches/0028-crypto-x509-Read-Kandelo-s-system-certificate-files.patch",
          "sdk/go/patches/0029-syscall-Add-Exec-and-Setrlimit-for-Kandelo.patch",
          "sdk/go/patches/0030-syscall-Define-every-Kandelo-errno-value.patch",
          "sdk/go/patches/0031-syscall-Add-Chroot-and-socket-control-messages-for-K.patch",
          "sdk/go/patches/0032-runtime-Park-Kandelo-threads-in-the-kernel-futex.patch",
          "sdk/go/patches/0033-runtime-Keep-the-P-across-Kandelo-syscalls.patch",
          "sdk/go/patches/0034-runtime-Skip-Kandelo-note-wakes-that-cannot-wake-a-t.patch",
          "sdk/go/patches/0035-runtime-Wait-for-a-new-Kandelo-thread-in-the-kernel-.patch",
          "sdk/go/patches/0036-runtime-Ask-the-Kandelo-kernel-how-many-processors-t.patch",
          "sdk/go/patches/0037-runtime-Submit-Kandelo-syscalls-through-kandelo.sysca.patch",
          "sdk/go/patches/0038-runtime-Use-generated-Kandelo-channel-constants.patch",
          "sdk/go/patches/0039-runtime-Let-the-Kandelo-kernel-restart-interrupted-.patch",
          "sdk/go/patches/0040-runtime-Send-Kandelo-clock_gettime-and-fstat-as-reco.patch",
          "sdk/go/patches/0041-runtime-Sleep-in-the-Kandelo-kernel-in-usleep.patch",
          "sdk/go/patches/0042-runtime-Read-the-syscall-channel-address-from-env.__c.patch",
          "sdk/go/patches/0043-cmd-dist-Recognize-wasm32-from-uname-m.patch",
          "sdk/go/patches/0044-cmd-Read-files-instead-of-mapping-them-on-Kandelo.patch",
          "sdk/go/patches/0045-cmd-Turn-telemetry-off-on-Kandelo.patch",
          "sdk/go/patches/0046-cmd-dist-Keep-the-WebAssembly-rules-on-wasm32.patch",
          "sdk/go/patches/0047-cmd-go-Finish-compiles-before-dependents-on-Kandelo.patch",
          "sdk/go/patches/0048-cmd-link-Use-the-generated-Kandelo-program-ABI.patch",
          "sdk/go/patches/0049-runtime-Do-not-call-Kandelo-s-removed-heap-safepoint.patch",
          "sdk/go/patches/0050-cmd-link-Let-Kandelo-fill-the-memory-of-a-Go-program.patch",
          "sdk/go/patches/0051-cmd-link-Export-one-function-that-starts-a-thread.patch"
  end

  deny_network_access!

  def install
    resource("kandelo").stage { cp_r Dir["sdk/go/generated/*"], buildpath }
    # Go's releases carry this file. This is the name Go gives a checkout.
    commit = File.basename(stable.url)[0, 10]
    (buildpath/"VERSION").write "go#{version}_#{commit}\n"

    libexec.install Dir["*"]
    (buildpath/"gobootstrap").install resource("gobootstrap")
    ENV["GOROOT_BOOTSTRAP"] = buildpath/"gobootstrap"

    cd libexec/"src" do
      # Set portable defaults for CC/CXX to be used by cgo
      # KANDELO-REVISIT: drop CGO_ENABLED, and restore homebrew-core's cgo test,
      # once Kandelo's C library has the <kandelo/signal.h> and
      # <kandelo/syscall.h> that Go's cgo runtime includes. Until then this makes
      # cgo off by default, or programs that import net wouldn't build.
      with_env(CC: "cc", CXX: "c++", CGO_ENABLED: "0") { system "./make.bash" }
    end

    bin.install_symlink Dir[libexec/"bin/go*"]

    # Remove useless files.
    # Breaks patchelf because folder contains weird debug/test files
    rm_r(libexec/"src/debug/elf/testdata")
    # Binaries built for an incompatible architecture
    rm_r(libexec/"src/runtime/pprof/testdata")
    # Remove testdata with binaries for non-native architectures.
    rm_r(libexec/"src/debug/dwarf/testdata")
  end

  test do
    (testpath/"hello.go").write <<~GO
      package main

      import "fmt"

      func main() {
          fmt.Println("Hello World")
      }
    GO

    # Run go fmt check for no errors then run the program.
    # This is a a bare minimum of go working as it uses fmt, build, and run.
    system bin/"go", "fmt", "hello.go"
    assert_equal "Hello World\n", shell_output("#{bin}/go run hello.go")

    with_env(GOOS: "freebsd", GOARCH: "amd64") do
      system bin/"go", "build", "hello.go"
    end
  end
end
