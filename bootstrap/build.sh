#!/bin/bash
# Build Rust 1.99.0 to run inside Kandelo (host wasm32-unknown-kandelo), on a
# Linux x86_64 machine.
#
# Rust is written in Rust, and has no compiler for Kandelo to download. The
# rust formula builds itself with this one, once.
#
#   build.sh <work directory>
#
# Leaves rustc-, cargo- and rust-std-1.99.0-wasm32-unknown-kandelo.tar.xz and
# their sha256 in <work directory>/dist, laid out by Rust's own `x.py dist`.
# Needs Docker and:
#   KANDELO_TREE  a Kandelo checkout; its dev shell runs the build
#   IMAGE         a Kandelo image with brew, for the C and C++ libraries that
#                 programs link and for this tap's bottles
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
export RB=$1 KANDELO_TREE IMAGE JOBS=${JOBS:-$(nproc)}
V=1.99.0 T=wasm32-unknown-kandelo
SHA=cc41916a8c84f5d9ec4f55561b44e39f43b647b133f8a6f51be9ea13c83f7036
step() { printf '== %s %s\n' "$(date +%T)" "$*"; }
# Run commands in Kandelo's dev shell, which drops variables it does not know.
devshell() {
  (cd "$KANDELO_TREE" && bash scripts/dev-shell.sh bash -euo pipefail -c \
    "$(printf 'export RB=%q KANDELO_TREE=%q HERE=%q JOBS=%q; ' "$RB" "$KANDELO_TREE" "$HERE" "$JOBS")$1")
}
(cd "$KANDELO_TREE" && bash "$HERE/dev-shell-flags.sh")
mkdir -p "$RB"/{dl,opt/opt,sysroot/usr,dist}; cd "$RB"

# Kandelo builds these on first use, but files/env.sh points their SQLite at
# Kandelo's, and Cargo inside Rust's source has only the crates Rust carries.
step "Kandelo's compiler driver and fork instrumenter"
devshell 'bash "$KANDELO_TREE/scripts/build-kandelo-cc.sh" --if-stale
  bash "$KANDELO_TREE/scripts/build-fork-instrument-tool.sh" --if-stale'

step "source"
tarball=dl/rustc-$V-src.tar.xz
curl -fsSL --retry 5 -o $tarball https://static.rust-lang.org/dist/rustc-$V-src.tar.xz
echo "$SHA  $tarball" | sha256sum -c -
mkdir src; tar xJf $tarball -C src --strip-components 1; rm $tarball
for p in compiler library libc crates; do patch -s -d src -p1 --fuzz=0 < "$HERE/patches/$p.patch"; done
# Cargo checks vendored files against these lists, which the patches change.
find src/vendor src/library/vendor -maxdepth 2 -name .cargo-checksum.json -print0 | xargs -0 sed -i 's/"files":{[^}]*}/"files":{}/'

step "libraries, from $IMAGE"
c=$(docker run -d --privileged "$IMAGE" sleep infinity); trap 'docker rm -f $c >/dev/null' EXIT
docker exec "$c" sh -c 'cd /usr && ls lib | grep -v "^llvm$\|^ruby$\|^perl5$" | sed s,^,lib/, | tar cf - include -T -' </dev/null | tar xf - -C sysroot/usr
formulae="llvm openssl@4 sqlite zlib-ng-compat zstd"
docker exec -e HOMEBREW_NO_AUTO_UPDATE= "$c" sh -c "brew update && brew install $formulae" </dev/null
for n in $formulae; do
  docker exec "$c" sh -c "cd /usr/local/Cellar && tar cf - $n" </dev/null | tar xf - -C opt
  k=$(cd opt && ls -d $n/*); chmod -R u+w "opt/$k"
  find "opt/$k/lib" -name '*.so*' ! -path '*/ossl-modules/*' -delete   # link the .a files
  find "opt/$k" -name '*.pc' -type f -exec sed -i "s|/usr/local/Cellar|$RB/opt|g; s|/usr/local/opt|$RB/opt/opt|g" {} +
  ln -sfn "../$k" "opt/opt/$n"
done
docker rm -f "$c" >/dev/null; trap - EXIT

# The bottle's libz.a is not position independent, as librustc_driver.so needs
# for LLVM. libz-sys carries zlib's source.
mkdir -p opt/zlib-pic/{obj,lib}
devshell '. "$HERE/files/env.sh"; cd "$RB/opt/zlib-pic/obj"; B=$KANDELO_TREE/sdk/bin
  for f in "$RB"/src/vendor/libz-sys-1.1.29/src/zlib/*.c; do $B/wasm32posix-cc -O2 -fPIC -DHAVE_UNISTD_H -D_LARGEFILE64_SOURCE=1 -c "$f"; done
  $B/wasm32posix-ar rcs ../lib/libz.a *.o'
# rustdoc links these too, but is given only LLVM's library directory.
ln -sf "$RB/opt/zlib-pic/lib/libz.a" "$RB/opt/opt/zstd/lib/libzstd.a" opt/opt/llvm/lib/

step "x.py dist"
ln -sfn "$HERE/files" files
# The runner's gcc looks for these in PATH. The dev shell's ld makes a program
# load the dev shell's C library, which the runner's loader can't run.
mkdir -p runner-bin; ln -sf /usr/bin/ld /usr/bin/as runner-bin/
devshell '. "$RB/files/env.sh"; export PATH=$RB/runner-bin:$RB/files:$KANDELO_TREE/sdk/bin:$PATH; cd "$RB"
  exec python3 src/x.py dist rustc rust-std cargo --jobs $JOBS --host '$T' --target '$T' --config files/bootstrap.toml'

step "archives"
for n in rustc cargo rust-std; do
  cp build/dist/$n-$V-$T.tar.xz dist/
  names=$(tar xJOf dist/$n-$V-$T.tar.xz | LC_ALL=C grep -acF "$RB" || true)
  [ "$names" = 0 ] || echo "note: $n names $RB"
done
(cd dist && sha256sum ./*.tar.xz | sed 's|\./||' | tee SHA256SUMS)
step "done; the build directory holds $(du -sh "$RB" | cut -f1)"
