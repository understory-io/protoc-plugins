# protoc-plugins

Prebuilt binaries of protoc plugins that ship no release binary of their own. Each one is pinned by sha256, so code generation can install them without building from source and without a registry at generate time.

| Plugin | Version |
|---|---|
| protoc-gen-prost | 0.5.0 |
| protoc-gen-tonic | 0.5.0 |
| protoc-gen-prost-serde | 0.4.0 |
| protoc-gen-connect-go (connect v1) | 1.20.0 |
| protoc-gen-es | 2.6.0 |

Each release carries the binaries for linux-amd64, linux-arm64 and darwin-arm64, plus a `SHA256SUMS`. The Linux binaries are static.

## Use a binary

Download it from a release and check it against that release's `SHA256SUMS`:

```sh
tag=set-<id>
gh release download "$tag" -R understory-io/protoc-plugins -p 'protoc-gen-prost-*-linux-amd64' -p SHA256SUMS
sha256sum --ignore-missing -c SHA256SUMS
```

Expected result: `protoc-gen-prost-v0.5.0-linux-amd64: OK`.

Releases are immutable. A new plugin version gets a new release, and published assets never change.

This repository only publishes releases. The binaries are built and released by a private Understory pipeline. It accepts no outside contributions, and it runs no workflows.
