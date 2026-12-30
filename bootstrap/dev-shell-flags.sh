#!/bin/bash
# Run in a Kandelo checkout. Kandelo's dev shell drops repeated compiler flags
# on aarch64 Linux, where they exceed what one environment variable may hold.
# They do on x86_64 too: "mktemp: Argument list too long" from the first link.
set -euo pipefail
sed -i 's/optionalString (system == "aarch64-linux")/optionalString pkgs.stdenv.hostPlatform.isLinux/' flake.nix
grep -q 'optionalString pkgs.stdenv.hostPlatform.isLinux' flake.nix
# Zig comes prebuilt from Nix: Kandelo's patched one takes over half an hour to
# compile, and nothing here uses it.
sed -i 's/^\( *\)kandeloZig$/\1pkgs.zig_0_17/' flake.nix
grep -q '^ *pkgs.zig_0_17$' flake.nix
