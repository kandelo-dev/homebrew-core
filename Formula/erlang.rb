class Erlang < Formula
  desc "Programming language for highly scalable real-time systems"
  homepage "https://www.erlang.org/"
  # Download tarball from GitHub; it is served faster than the official tarball.
  # Don't forget to update the documentation resource along with the url!
  url "https://github.com/erlang/otp/releases/download/OTP-29.2.1/otp_src_29.2.1.tar.gz"
  sha256 "f0e009b4279f0ec8c1071b470e83203ffe510ba48ac978f1f5ab394552b72491"
  license "Apache-2.0"
  compatibility_version 2

  livecheck do
    url :stable
    regex(/^OTP[._-]v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "053585c729a619b7426b3b8a866baf7de452e19e5cbbc6f8cb0c9e048ae36860"
    sha256 wasm32_kandelo: "3bab2e2ccef9d8dc2850bb8cad5aaae0a4a4fbd3fee21485e99021feb388076a"
  end

  head do
    url "https://github.com/erlang/otp.git", branch: "master"

    depends_on "autoconf" => :build
    depends_on "libtool" => :build
  end

  depends_on "openssl@4"
  depends_on "unixodbc"

  uses_from_macos "libxslt" => :build
  uses_from_macos "ncurses"

  on_linux do
    depends_on "zlib-ng-compat"
  end

  resource "html" do
    url "https://github.com/erlang/otp/releases/download/OTP-29.2.1/otp_doc_html_29.2.1.tar.gz"
    sha256 "1c52d11383ec459139df5acfe6b45d51d2670d88aa9c0791e069b52b71e35502"

    livecheck do
      formula :parent
    end
  end

  # https://github.com/erlang/otp/blob/OTP-#{version}/make/ex_doc_link
  resource "ex_doc" do
    url "https://github.com/elixir-lang/ex_doc/releases/download/v0.40.4/ex_doc_otp_28"
    version "0.40.4/ex_doc_otp_28"
    sha256 "118ba88f04a1bedf665d34f3c1f6312c6d28fcbea34bb1166c74c54339e02b69"

    livecheck do
      url "https://raw.githubusercontent.com/erlang/otp/refs/tags/OTP-#{LATEST_VERSION}/make/ex_doc_link"
      regex(%r{/v?(\d+(?:\.\d+)+/ex_doc_otp_\d+)$}i)
    end
  end

  # Call a driver's start function with the arguments it declares; see the patch.
  patch do
    file "Patches/erlang/driver-start.patch"
    type :unofficial
  end

  allow_network_access! :test

  def install
    ex_doc_url = (buildpath/"make/ex_doc_link").read.strip
    odie "`ex_doc` resource needs updating!" if ex_doc_url != resource("ex_doc").url
    odie "html resource needs to be updated" if version != resource("html").version

    # Unset these so that building wx, kernel, compiler and
    # other modules doesn't fail with an unintelligible error.
    %w[LIBS FLAGS AFLAGS ZFLAGS].each { |k| ENV.delete("ERL_#{k}") }

    # Do this if building from a checkout to generate configure
    system "./otp_build", "autoconf" unless File.exist? "configure"

    # OTP's makefiles run its config.sub on the machine's GNU type, which GNU
    # config doesn't recognise yet. Use the copies Kandelo's Automake installs.
    # KANDELO-REVISIT: drop once GNU config recognises Kandelo and OTP ships it.
    %w[make erts].each { |dir| cp Dir["/usr/share/automake-*/config.{guess,sub}"], "#{dir}/autoconf" }

    # On systems erl_interface doesn't know, it calls gethostbyname_r() as
    # Solaris declares it, which doesn't match Kandelo's C library. Use its own
    # replacement for systems without the function.
    ENV["ac_cv_func_gethostbyname_r"] = "no" unless OS.mac?

    # The emulator uses memrchr(), and configure asks for GNU interfaces only
    # on the systems it knows.
    ENV.append "CPPFLAGS", "-D_GNU_SOURCE" unless OS.mac?

    openssl_prefix = dep("openssl").opt_prefix
    # The wx application, for GUI apps like observer, needs OpenGL and GLU.
    # Kandelo has OpenGL ES and no GLU, so it isn't built.
    args = %W[
      --enable-dynamic-ssl-lib
      --with-odbc=#{formula_opt_prefix("unixodbc")}
      --with-ssl=#{openssl_prefix}
      --without-javac
      --without-wx
    ]

    if OS.mac?
      args << "--enable-darwin-64bit"
      args << "--enable-kernel-poll"
      args << "--with-dynamic-trace=dtrace" if MacOS::CLT.installed?
    end

    system "./configure", *std_configure_args, *args
    system "make"
    system "make", "install"
    resource("ex_doc").stage do |r|
      (buildpath/"bin").install File.basename(r.url) => "ex_doc"
    end
    chmod "+x", "bin/ex_doc"

    # Build the doc chunks (manpages are also built by default)
    ENV.deparallelize { system "make", "docs", "install-docs", "DOC_TARGETS=chunks man" }

    doc.install resource("html")
  end

  def caveats
    <<~EOS
      Man pages can be found in:
        #{opt_lib}/erlang/man

      Access them with `erl -man`, or add this directory to MANPATH.
    EOS
  end

  test do
    system bin/"erl", "-noshell", "-eval", "crypto:start().", "-s", "init", "stop"
    (testpath/"factorial").write <<~ERLANG
      #!#{bin}/escript
      %% -*- erlang -*-
      %%! -smp enable -sname factorial -mnesia debug verbose
      main([String]) ->
          try
              N = list_to_integer(String),
              F = fac(N),
              io:format("factorial ~w = ~w\n", [N,F])
          catch
              _:_ ->
                  usage()
          end;
      main(_) ->
          usage().

      usage() ->
          io:format("usage: factorial integer\n").

      fac(0) -> 1;
      fac(N) -> N * fac(N-1).
    ERLANG

    chmod 0755, "factorial"
    assert_match "usage: factorial integer", shell_output("./factorial")
    assert_match "factorial 42 = 1405006117752879898543142606244511569936384000000000", shell_output("./factorial 42")
  end
end
