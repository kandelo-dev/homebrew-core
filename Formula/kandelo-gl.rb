class KandeloGl < Formula
  desc "EGL and OpenGL ES driver for Kandelo"
  homepage "https://github.com/Automattic/kandelo"
  url "https://github.com/Automattic/kandelo/archive/refs/tags/v0.1.0.tar.gz"
  sha256 "a37dd0780a3f895aad6bdb1d1b94142d272b385507c757303616358f511ab354"
  license "MIT"
  compatibility_version 1

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "5b48fe0a449ff7afcb127a25c5c872d9e886384182e21eb10bbba3fb8a93bbb8"
    sha256 cellar: :any_skip_relocation, wasm32_kandelo: "9c39cbccd073f9fc2bee34dcf77cff9db0e80909349f59a236fe751dffbbf574"
  end

  depends_on "rust" => :build

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    # Kandelo's own Cargo settings are for building its kernel.
    rm ".cargo/config.toml"
    # The driver uses two unstable features of Rust, thread_local and linkage.
    ENV["RUSTC_BOOTSTRAP"] = "1"
    ENV["CARGO_PROFILE_RELEASE_PANIC"] = "abort"
    system "cargo", "rustc", "--jobs", ENV.make_jobs.to_s, "--release", "--lib", "--package", "kandelo-gl",
                    "--features", "shared", "--crate-type", "staticlib", "--", "-Crelocation-model=pic"

    # EGL and GLES are one driver with one state, so they are one library.
    # libEGL and libGLESv2 are names of it for the linker.
    system ENV.cc, "-shared", "-Wl,-soname,libkandelo-gl.so.1", "-o", "libkandelo-gl.so.1",
                   "-Wl,--whole-archive", "target/release/libkandelo_gl.a", "-Wl,--no-whole-archive"
    lib.install "libkandelo-gl.so.1"
    %w[libkandelo-gl.so libEGL.so libGLESv2.so].each { |name| lib.install_symlink "libkandelo-gl.so.1" => name }

    { "egl" => ["1.5", "EGL"], "glesv2" => ["3.0", "GLESv2"] }.each do |name, (api, library)|
      (lib/"pkgconfig/#{name}.pc").write <<~EOS
        prefix=#{opt_prefix}
        libdir=${prefix}/lib

        Name: #{name}
        Description: #{library} library of Kandelo's GL driver
        Version: #{api}
        Libs: -L${libdir} -l#{library}
      EOS
    end
  end

  test do
    (testpath/"test.c").write <<~C
      #include <EGL/egl.h>
      #include <GLES2/gl2.h>
      #include <stdio.h>
      int main(void) {
        printf("%d %d\\n", eglBindAPI(EGL_OPENGL_ES_API) == EGL_TRUE,
               eglGetProcAddress("glClear") == (__eglMustCastToProperFunctionPointerType)glClear);
        return 0;
      }
    C
    system ENV.cc, "test.c", "-o", "test", "-L#{lib}", "-lEGL", "-lGLESv2"
    assert_equal "1 1", shell_output("./test").chomp
  end
end
