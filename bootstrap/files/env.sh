# Sourced inside Kandelo's dev shell, with RB (the build directory) and
# KANDELO_TREE (a Kandelo checkout) set.
export WASM_POSIX_SYSROOT=$RB/sysroot/usr WASM_POSIX_GLUE_DIR=$RB/sysroot/usr/lib/kandelo/wasm32posix/glue
export KANDELO_LLVM=$RB/opt/opt/llvm
export KANDELO_LIBS=$RB/opt/opt/zstd/lib:$RB/opt/zlib-pic/lib
# What cargo links, all static. curl-sys, libgit2-sys and libssh2-sys build the
# copies they carry: the curl and libgit2 bottles need Kerberos and llhttp,
# which have no static library, and libgit2-sys then needs libssh2-sys's headers.
export WASM32_UNKNOWN_KANDELO_OPENSSL_DIR=$RB/opt/opt/openssl@4 WASM32_UNKNOWN_KANDELO_OPENSSL_STATIC=1
export LIBSQLITE3_SYS_USE_PKG_CONFIG=1 PKG_CONFIG_ALLOW_CROSS=1 PKG_CONFIG_ALL_STATIC=1
export PKG_CONFIG_LIBDIR=$(printf '%s:' $RB/opt/opt/{openssl@4,sqlite,zlib-ng-compat,zstd}/lib/pkgconfig)
# The runner's own programs are built with its tools, not the dev shell's.
unset AR RANLIB CC CXX LD NM STRIP CFLAGS CXXFLAGS LDFLAGS PKG_CONFIG_PATH PKG_CONFIG_PATH_FOR_TARGET LD_LIBRARY_PATH NIX_LDFLAGS NIX_CFLAGS_COMPILE
# The cc crate leaves out -fPIC on wasm32; rustc is a shared library here.
# libgit2 1.9.6 mixes size_t (unsigned long here) with unsigned int.
export CFLAGS_wasm32_unknown_kandelo="-fPIC -Wno-error=incompatible-pointer-types" CXXFLAGS_wasm32_unknown_kandelo=-fPIC
