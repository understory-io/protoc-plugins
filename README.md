# protoc-plugins

fungus codegen runs `buf generate` with local protoc plugins only, so a Buf Schema Registry outage or rate limit can't fail a build or a drift check. Most plugins publish their own release binaries. This repo builds the ones that don't, reproducibly, and publishes them as release assets with a `SHA256SUMS`, which fungus-registry pins by sha256.

| Plugin | Version | Built with |
|---|---|---|
| protoc-gen-prost | 0.5.0 | `cargo install --locked`, static musl on Linux |
| protoc-gen-tonic | 0.5.0 | same |
| protoc-gen-prost-serde | 0.4.0 | same |
| protoc-gen-connect-go (connect v1) | 1.20.0 | `go install -trimpath`, no cgo |
| protoc-gen-es | 2.6.0 | `bun build --compile` from [`es/bun.lock`](es/bun.lock) |

Each plugin is built for linux-amd64, linux-arm64, darwin-arm64 and darwin-amd64. [`versions.env`](versions.env) pins every source version and toolchain.

## Build one platform

Prerequisite: [mise](https://mise.jdx.dev). From the checkout root:

```sh
./build.sh linux-amd64
cat dist/linux-amd64/SHA256SUMS
```

A Linux build gives the same sums on any host. A macOS build matches CI's on the same `macos-15` runner image.

## Release

A push to `main` builds every platform twice and fails if the two builds' sums differ. It then publishes a release tagged `set-<hash of the build inputs>`.

- **Releases are immutable.** If a release for the same inputs already exists, CI only checks its `SHA256SUMS` and replaces nothing.
- **Bumping a plugin or toolchain:** change `versions.env` (renovate does this), merge, then copy the new release's sums into fungus-registry's `codegen/_lib/plugins.rhai`.

This repo builds only. It takes no outside contributions, and its workflows run only on pushes by org members.

Design: fungus-registry `docs/decisions/codegen-runs-without-the-bsr.md`.
