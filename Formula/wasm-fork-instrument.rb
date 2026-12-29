class WasmForkInstrument < Formula
  desc "Prepare WebAssembly programs to call fork on Kandelo"
  homepage "https://github.com/Automattic/kandelo"
  url "https://github.com/Automattic/kandelo/archive/refs/tags/v0.1.0.tar.gz"
  sha256 "a37dd0780a3f895aad6bdb1d1b94142d272b385507c757303616358f511ab354"
  license "MIT"
  compatibility_version 1

  depends_on "rust" => :build

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    # Kandelo's own Cargo settings are for building its kernel.
    rm ".cargo/config.toml"
    system "cargo", "install", *std_cargo_args(path: "crates/fork-instrument")
  end

  test do
    (testpath/"fork.c").write <<~C
      #include <stdio.h>
      #include <sys/wait.h>
      #include <unistd.h>
      int main(void) {
        int status;
        if (fork() == 0) _exit(42);
        wait(&status);
        printf("%d\\n", WEXITSTATUS(status));
      }
    C
    # Kandelo's compiler prepares programs itself unless told to leave it to a later step.
    with_env(KANDELO_CC_DEFER_FORK_INSTRUMENTATION: "1") { system ENV.cc, "fork.c", "-o", "unprepared" }
    system bin/"wasm-fork-instrument", "unprepared", "-o", "fork"
    chmod 0755, "fork"
    assert_equal "42", shell_output("./fork").chomp
  end
end
