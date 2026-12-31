class Libtirpc < Formula
  desc "Port of Sun's Transport-Independent RPC library to Linux"
  homepage "https://sourceforge.net/projects/libtirpc/"
  url "https://downloads.sourceforge.net/project/libtirpc/libtirpc/1.3.8/libtirpc-1.3.8.tar.bz2"
  sha256 "8839959bfcc7a0f4c609d8e4f53f1c67ae33de23775ec35beb39ff15adf11920"
  license "BSD-3-Clause"
  compatibility_version 1

  bottle do
    root_url "https://ghcr.io/v2/kandelo-dev/homebrew-core"
    manifest_sha256 "a2520818634d41e83b62fe668ec428aa9edd1dfe78ace4ed7e3ff55142999662"
    sha256 wasm32_kandelo: "cd180a597c35b53112b8d75b227746e0937f06402bee2d85e629b53f658d3781"
  end

  depends_on "krb5"

  # Give libtirpc's configure Kandelo's shared library rules; see the patch.
  patch do
    file "Patches/libtool/configure-kandelo.patch"
    type :unofficial
  end

  # Use POSIX threads and sockets on systems libtirpc doesn't know; see the patch.
  patch do
    file "Patches/libtirpc/unknown-systems.patch"
    type :unofficial
  end

  # Call XDR filters with their real type on WebAssembly; see the patch.
  patch do
    file "Patches/libtirpc/wasm-filters.patch"
    type :unofficial
  end

  deny_network_access!

  def install
    ENV.append_to_cflags "-D__APPLE_USE_RFC_3542" if OS.mac?
    args = ["--disable-silent-rules"]
    # Kandelo's C library has no getrpcbynumber() and its like.
    args << "--enable-rpcdb" unless OS.mac?
    system "./configure", *args, *std_configure_args.reject { |s| s["--disable-debug"] }
    system "make", "install"
  end

  test do
    (testpath/"test.c").write <<~C
      #include <rpc/rpc.h>
      #include <rpc/xdr.h>
      #include <stdio.h>

      int main() {
        XDR xdr;
        char buf[256];
        xdrmem_create(&xdr, buf, sizeof(buf), XDR_ENCODE);
        int i = 42;
        xdr_destroy(&xdr);
        printf("xdr_int succeeded");
        return 0;
      }
    C
    system ENV.cc, "test.c", "-L#{lib}", "-I#{include}/tirpc", "-ltirpc", "-o", "test"
    system "./test"
  end
end
