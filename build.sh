#!/usr/bin/env bash
set -euo pipefail

platform="${1:?platform: linux-amd64, linux-arm64, darwin-arm64 or darwin-amd64}"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$here/versions.env"

case "$platform" in
  linux-amd64) rust_target=x86_64-unknown-linux-musl; bun_target=bun-linux-x64 ;;
  linux-arm64) rust_target=aarch64-unknown-linux-musl; bun_target=bun-linux-arm64 ;;
  darwin-arm64) rust_target=aarch64-apple-darwin; bun_target=bun-darwin-arm64 ;;
  darwin-amd64) rust_target=x86_64-apple-darwin; bun_target=bun-darwin-x64 ;;
  *) echo "unknown platform $platform" >&2; exit 2 ;;
esac

out="$here/dist/$platform"
work="${PROTOC_PLUGINS_WORK:-$here/.work}"
es_root=/tmp/protoc-plugins-build
rm -rf "$out" "$es_root"
mkdir -p "$out" "$work" "$es_root"

export SOURCE_DATE_EPOCH=0
export CARGO_HOME="$work/cargo-home"
export CARGO_TARGET_DIR="$work/cargo-target"
export CARGO_PROFILE_RELEASE_STRIP=symbols
export CARGO_PROFILE_RELEASE_CODEGEN_UNITS=1
export CARGO_PROFILE_RELEASE_LTO=thin
export CARGO_INCREMENTAL=0
rustflags="--remap-path-prefix=$CARGO_HOME=/cargo --remap-path-prefix=$work=/work"
case "$platform" in
  linux-*) rustflags="$rustflags -C target-feature=+crt-static -C linker=rust-lld -C link-self-contained=yes" ;;
esac
export RUSTFLAGS="$rustflags"

mise exec "rust@$RUST_VERSION" -- rustup target add "$rust_target"

rust() {
  local crate="$1" version="$2"
  mise exec "rust@$RUST_VERSION" -- cargo install --locked --force \
    --target "$rust_target" --root "$work/cargo-root" "$crate@$version"
  cp "$work/cargo-root/bin/$crate" "$out/$crate-v$version-$platform"
}

rust protoc-gen-prost "$PROTOC_GEN_PROST_VERSION"
rust protoc-gen-tonic "$PROTOC_GEN_TONIC_VERSION"
rust protoc-gen-prost-serde "$PROTOC_GEN_PROST_SERDE_VERSION"

GOFLAGS=-trimpath CGO_ENABLED=0 GOBIN="$work/gobin" GOPATH="$work/gopath" GOMODCACHE="$work/gopath/pkg/mod" \
  mise exec "go@$GO_VERSION" -- go install -ldflags="-s -w -buildid=" \
  "connectrpc.com/connect/cmd/protoc-gen-connect-go@v$PROTOC_GEN_CONNECT_GO_V1_VERSION"
cp "$work/gobin/protoc-gen-connect-go" "$out/protoc-gen-connect-go-v$PROTOC_GEN_CONNECT_GO_V1_VERSION-$platform"

cp "$here/es/package.json" "$here/es/bun.lock" "$here/es/main.ts" "$es_root/"
(
  cd "$es_root"
  mise exec "bun@$BUN_VERSION" -- bun install --frozen-lockfile
  mise exec "bun@$BUN_VERSION" -- bun build --compile --minify --target="$bun_target" \
    main.ts --outfile "$out/protoc-gen-es-v$PROTOC_GEN_ES_VERSION-$platform"
)
rm -rf "$es_root"

(cd "$out" && for f in protoc-gen-*; do
  if command -v sha256sum >/dev/null; then sha256sum "$f"; else shasum -a 256 "$f"; fi
done) > "$work/SHA256SUMS"
mv "$work/SHA256SUMS" "$out/SHA256SUMS"
cat "$out/SHA256SUMS"
