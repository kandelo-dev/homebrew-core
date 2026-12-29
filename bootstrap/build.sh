#!/bin/bash
# Build Go 1.28-devel to run inside Kandelo (GOOS=kandelo GOARCH=wasm32), on
# Linux x86_64 or an Apple silicon Mac.
#
# Go is written in Go, and has no compiler for Kandelo to download. The go
# formula builds itself with this one, once.
#
#   build.sh <new work directory>
#
# Leaves go1.28-devel.kandelo-wasm32.tar.gz and its sha256 in
# <work directory>/dist, laid out like the archives from go.dev.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
W=$1
COMMIT=6c49ac311e5642fa5399b46c736295a9dc4eeec9
KANDELO=0.1.0 HOSTGO=1.27.5
step() { printf '== %s %s\n' "$(date +%T)" "$*"; }
fetch() { # url sha256 directory
  curl -fsSL --retry 5 -o archive.tar.gz "$1"
  echo "$2  archive.tar.gz" | shasum -a 256 -c -
  mkdir "$3"; tar xzf archive.tar.gz -C "$3" --strip-components 1; rm archive.tar.gz
}
mkdir -p "$W/dist"; cd "$W"; W=$PWD

step "sources"
case $(uname -sm) in
  "Linux x86_64") host=linux-amd64 sha=174b28eaedab04ef98bf14ee72d24122d14f66fcde618c76028b61d9f88fff91 ;;
  "Darwin arm64") host=darwin-arm64 sha=fc3e42ad253316ca380b8c79650e5949a2070035240bcba14020400eef19d2b0 ;;
  *) echo "no Go to start from for $(uname -sm)" >&2; exit 1 ;;
esac
fetch "https://go.dev/dl/go$HOSTGO.$host.tar.gz" $sha hostgo
fetch "https://github.com/golang/go/archive/$COMMIT.tar.gz" d8cf6e974c19525714231130345acaf2085b2b840360dd68f72f2c439f2c5429 go
fetch "https://github.com/Automattic/kandelo/archive/refs/tags/v$KANDELO.tar.gz" a37dd0780a3f895aad6bdb1d1b94142d272b385507c757303616358f511ab354 kandelo

# As the go formula prepares its source.
export GIT_CEILING_DIRECTORIES=$W   # apply to plain files, not to a repository
for p in "$W"/kandelo/sdk/go/patches/*.patch "$HERE"/patches/*.patch; do (cd go && git apply --whitespace=nowarn "$p"); done
cp -R kandelo/sdk/go/generated/. go/
echo "go1.28-devel_${COMMIT:0:10}" > go/VERSION

step "bootstrap.bash"
# Go's script for a first toolchain on a new system. It copies the source to
# go-kandelo-wasm32-bootstrap and cross-compiles there.
(cd go/src && env -u GOFLAGS -u CC -u CXX GOROOT_BOOTSTRAP="$W/hostgo" GOTOOLCHAIN=local GOENV=off \
  GOCACHE="$W/cache" CGO_ENABLED=0 GOOS=kandelo GOARCH=wasm32 ./bootstrap.bash)

step "archive"
# Building Go needs none of its tests.
b=go-kandelo-wasm32-bootstrap
rm -rf $b.tbz $b/test $b/api $b/doc $b/misc
find $b/src -type d -name testdata -prune -exec rm -rf {} +
find $b/src -name '*_test.go' -delete
mv go source; mv $b go
tar --no-xattrs -czf dist/go1.28-devel.kandelo-wasm32.tar.gz go
(cd dist && shasum -a 256 ./*.tar.gz | sed 's|\./||' | tee SHA256SUMS)
step "done; the build directory holds $(du -sh "$W" | cut -f1)"
