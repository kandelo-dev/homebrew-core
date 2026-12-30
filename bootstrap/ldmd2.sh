
# Added by homebrew-core's bootstrap/build.sh: ldmd2, which takes dmd's options.
cmake --build "$guest/ldc-build" --target ldmd2 --parallel "$(kandelo_d_jobs)"
mkdir -p "$guest/ldmd2/bin"
cp "$guest/ldc-build/bin/ldmd2.wasm" "$guest/ldmd2/bin/ldc2.wasm"
kandelo_d_prepare_guest_ldc "$guest/ldmd2" "$out/bin/ldmd2" "$guest" optimize
