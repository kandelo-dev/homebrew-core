#!/bin/bash
# Run what the ldc package does last, on something small. In Kandelo's dev shell,
# from its checkout, with W the work directory and IMAGE the guest image's.
set -euo pipefail
npm ci --no-audit --no-fund
export WASM_POSIX_DEP_WORK_DIR=$W/try WASM_POSIX_DEP_KANDELO_BUILD_IMAGE_DIR=$IMAGE WASM_POSIX_DEP_KERNEL_DIR
mkdir -p "$W/try/ws"
resolve() { "$W/xtask" build-deps resolve "$1" | tail -1; }
WASM_POSIX_DEP_KERNEL_DIR=$(resolve kernel)
export WASM_POSIX_XTASK_BIN=$W/xtask
source scripts/guest-build.sh
kandelo_guest_build --workspace "$W/try/ws" -- /bin/sh -c 'uname -a; make --version; echo ran > /build/ran'
[ "$(cat "$W/try/ws/ran")" = ran ]

export KANDELO_D_REPO_ROOT=$PWD
source sdk/d/lib.sh
kandelo_d_build_dub_man_pages "$(resolve "ldc-bootstrap-${1:-linux-x86_64}")/bin/ldmd2" "$(resolve dub-source)" "$W/try/man" 2026-11-05
ls "$W/try/man" | head -3
rm -rf "$W/try"
echo "the late steps work"
