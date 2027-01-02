#!/bin/bash
# Build LDC 1.43.0, a D compiler, to run inside Kandelo.
#
# LDC is written in D, and has no compiler for Kandelo to download. The ldc
# formula builds itself with this one, once.
#
#   build.sh <new work directory>
#
# Kandelo's own ldc package does the work, with ldmd2 added, which LDC's build
# runs in place of dmd. Leaves ldc2-1.43.0-kandelo-wasm32.tar.xz and its sha256
# in <work directory>/dist, laid out like LDC's releases.
# Needs KANDELO_TREE, a checkout of Kandelo; its dev shell runs the build.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$1/dist"; W=$(cd "$1" && pwd)
N=ldc2-1.43.0-kandelo-wasm32
cd "$KANDELO_TREE"
cat "$HERE/ldmd2.sh" >> packages/registry/ldc/build-ldc.sh
bash "$HERE/dev-shell-flags.sh"
# D's libraries are compiled inside Kandelo. Kandelo's package boots an image
# with its own tools for that, some 45 packages; boot the CI image's guest,
# which has them.
image=$W/image; mkdir -p "$image"
revision=$(git rev-parse HEAD)
curl -fsSL --retry 5 -o "$image/kandelo-build-image.kandelo-disk" \
  "https://github.com/kandelo-dev/homebrew-core/releases/download/kandelo-ci-guest-$revision/rootfs.kandelo-disk"
echo "1a93addf665cd2056867b95fe1a0e9cc0f8e51c4bd199680ed2e28852a6d470d  $image/kandelo-build-image.kandelo-disk" | sha256sum -c -
sed -i '/^  "kandelo-build-image@/d' packages/registry/ldc/package.toml
sed -i "s|^set -euo pipefail\$|&\nexport KANDELO_DEP_KANDELO_BUILD_IMAGE_DIR=$image|" packages/registry/ldc/build-ldc.sh
grep -q "^export KANDELO_DEP_KANDELO_BUILD_IMAGE_DIR=/" packages/registry/ldc/build-ldc.sh
# A build script calls the xtask that runs it by its path. Cargo replaces the
# one `cargo xtask` runs when a script builds with other flags, and Linux then
# calls the running one's path "(deleted)". Run a copy.
cp "$(bash scripts/prepare-xtask.sh | tail -1)" "$W/xtask"
# The build starts Kandelo after two hours, and makes DUB's manual pages after
# three. Try both now.
W=$W IMAGE=$image bash scripts/dev-shell.sh env W="$W" IMAGE="$image" bash "$HERE/try-late-steps.sh"
# After a failed download, another try goes on from the packages that are
# built. LDC itself takes hours and starts over, so give up on it.
for try in 1 2 3; do
  start=$SECONDS
  out=$(bash scripts/dev-shell.sh "$W/xtask" build-deps resolve ldc | tee /dev/stderr | tail -1) && break
  if [ $try = 3 ] || [ $((SECONDS - start)) -ge 2400 ]; then exit 1; fi
  sleep 60
done
[ -x "$out/bin/ldmd2" ] || { echo "no ldmd2 in $out" >&2; exit 1; }

R=$W/$N; mkdir -p "$R"/{bin,etc/ldc2.conf,import}
cp "$out/ldc2.wasm" "$R/bin/ldc2"; cp "$out/bin/ldmd2" "$R/bin/"; chmod 755 "$R"/bin/*
cp "$out/share/licenses/ldc/LICENSE" "$R/"
cp "$HERE/50-kandelo.conf" "$R/etc/ldc2.conf/"
cp -R "$out/lib/d" "$R/lib"
cp -R "$out/include/d/druntime/." "$out/include/d/phobos/std" "$out/include/d/phobos/etc" "$out/include/d/ldc/." "$R/import/"
cd "$W"
tar -cJf "dist/$N.tar.xz" --owner=0 --group=0 "$N"
(cd dist && sha256sum ./*.tar.xz | sed 's|\./||' | tee SHA256SUMS)
