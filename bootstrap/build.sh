#!/bin/bash
# Build Swift 6.4.4 to run inside Kandelo.
#
# Swift is partly written in Swift, and has no compiler for Kandelo to
# download. The swift formula builds itself with this one, once.
#
#   build.sh host <work directory>     Swift for this machine that compiles for
#                                      Kandelo, from the same sources
#   build.sh guest <work directory>    after it: Swift for Kandelo
#
# The two are apart because GitHub ends a job after six hours. Leaves
# swift-6.4.4-kandelo-wasm32.tar.xz and its sha256 in <work directory>/dist.
# Needs KANDELO_TREE, a checkout of Kandelo; its dev shell runs the build.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd) step=$1
mkdir -p "$2"; W=$(cd "$2" && pwd); export W
V=6.4.4 N=swift-6.4.4-kandelo-wasm32
devshell() { # the dev shell drops variables it does not know
  (cd "$KANDELO_TREE" && bash scripts/dev-shell.sh env W="$W" KANDELO_SWIFT_BUILD_JOBS="$(nproc)" bash -euo pipefail -c "$1")
}
fetch() { # repository directory sha256
  curl -fsSL --retry 5 -o "$W/archive.tar.gz" "https://github.com/swiftlang/$1/archive/refs/tags/swift-$V-RELEASE.tar.gz"
  echo "$3  $W/archive.tar.gz" | sha256sum -c -
  mkdir "$W/src/$2"; tar xzf "$W/archive.tar.gz" -C "$W/src/$2" --strip-components 1; rm "$W/archive.tar.gz"
}
if [ ! -d "$W/src" ]; then
  mkdir "$W/src"
  # As in the formula.
  fetch swift swift 610eac504e85cb2d4c1137ba27354f17c61178d8769d2aa37d7e6ef2f3d8a788
  fetch llvm-project llvm-project 200db4c662350780138de7232bc1dee14a3dad5e59bb4b32f4b8bbd5654e68d0
  fetch swift-cmark cmark 3f042e4cda0703cab6d7e5bf6ab4384c41c1e98fa1d61647f0d0e1d434ef7a4d
  fetch swift-experimental-string-processing swift-experimental-string-processing 3507a5d89aa650db7ce8faba4e57fea11f6fa13a2ee55688999dad25e744fbd9
  for p in kandelo 32-bit-host wasm-export swift-cross; do patch -s -p1 -d "$W/src/swift" < "$HERE/patches/$p.patch"; done
  for p in llvm-kandelo llvm-kandelo-target; do patch -s -p1 -d "$W/src/llvm-project" < "$HERE/patches/$p.patch"; done
  patch -s -p1 -d "$W/src/llvm-project" < "$KANDELO_TREE/sdk/swift/llvm-project-swift-6.4.2-kandelo-spawn.patch"
fi
[ $step = host ] || patch -s -p1 -d "$KANDELO_TREE" < "$HERE/patches/build-guest.patch"
if [ $step = host ]; then
  # The compiler's own Swift modules read LLVM's headers. LLVM's source tree
  # has Clang module maps for them, and those modules clash with GCC 16's C++
  # library ("missing '#include <bits/stl_set.h>'"). Nixpkgs builds the same
  # Swift with the same GCC against installed LLVM headers, which have no maps.
  # Leave them out here too, with the includes nixpkgs adds for that
  # (0004-sil-missing-headers.patch).
  rm -f "$W/src/llvm-project/llvm/include/module.modulemap" "$W/src/llvm-project/clang/include/module.modulemap"
  maps=$W/src/llvm-project/llvm/include/module.modulemap.build
  [ ! -s "$maps" ] || : > "$maps" # its date counts when a build goes on
  bridging=$W/src/swift/include/swift/AST/ASTBridging.h
  grep -q DeclLookups.h "$bridging" ||
    sed -i.orig 's|^#include "swift/AST/Decl.h"$|&\n#include "clang/AST/DeclLookups.h"\n#include "clang/AST/DependentDiagnostic.h"|' "$bridging"
  grep -q DeclLookups.h "$bridging"
  # This function is for Swift's new parser, which this build leaves out, and
  # calls two functions of it. macOS's linker drops the unused function, but
  # gold wants all it calls. Swift guards the parser's other parts like this.
  context=$W/src/swift/lib/AST/Bridging/ASTContextBridging.cpp
  grep -q SWIFT_BUILD_SWIFT_SYNTAX "$context" ||
    sed -i.orig '/^void \*BridgedASTContext_staticBuildConfiguration(/,/^}/{
      s/^void /#if SWIFT_BUILD_SWIFT_SYNTAX\n&/
      s/^}$/&\n#endif/
    }' "$context"
  grep -q SWIFT_BUILD_SWIFT_SYNTAX "$context"
fi
(cd "$KANDELO_TREE" && bash "$HERE/dev-shell-flags.sh")
# The Swift that builds the first of the two, prebuilt by Nix. The compiler
# made with it needs its libraries.
devshell '"$KANDELO_NIX_BIN" build --accept-flake-config --out-link "$W/swift-nix" "$PWD#swift-bootstrap"'

case $step in
  host) devshell 'bash sdk/swift/build-host.sh "$W/src" "$W/swift-nix" "$W/host"' ;;
  guest)
    devshell 'bash scripts/build-musl.sh
      libcxx=$(cargo xtask build-deps resolve libcxx | tail -1) libuuid=$(cargo xtask build-deps resolve libuuid | tail -1)
      bash sdk/swift/build-guest.sh "$W/src" "$W/host" "$libcxx" "$libuuid" "$W/guest"'
    mkdir -p "$W/$N" "$W/dist"; cp -a "$W/guest/install/usr" "$W/$N/"
    for l in swift swiftc swift-autolink-extract; do ln -s swift-frontend "$W/$N/usr/bin/$l"; done
    cd "$W"; tar -cJf "dist/$N.tar.xz" --owner=0 --group=0 "$N"
    (cd dist && sha256sum ./*.tar.xz | sed 's|\./||' | tee SHA256SUMS) ;;
esac
