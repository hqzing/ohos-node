<div align="center">
<p>English | <a href="README.zh-CN.md">简体中文</a></p>
</div>

# ohos-node

This project builds Node.js for the OpenHarmony platform and releases pre-built packages.

## Get Pre-built Packages

Pre-built packages are available from two sources:

**1. [GitHub Releases](https://github.com/ohos-node/ohos-node/releases)**

**2. [Dist source](https://ohos-node.com/dist)** — a self-hosted Node.js dist source compatible with [nodejs.org/dist](https://nodejs.org/dist).

## Usage

**1. Manual install**

Extract the tarball and add the `bin` directory to `PATH`:

```sh
tar -zxf node-v26.13.1-openharmony-arm64.tar.gz
export PATH=$PATH:$(realpath node-v26.13.1-openharmony-arm64/bin)

# You can now use the 'node' command.
```

**2. Install via nvm / fnm**

Install nvm / fnm via [Harmonybrew](https://atomgit.com/Harmonybrew), then configure them to use this dist source:

```sh
# nvm
NVM_NODEJS_ORG_MIRROR=https://ohos-node.com/dist nvm install v26.13.1
# fnm
FNM_NODE_DIST_MIRROR=https://ohos-node.com/dist fnm install 26
```

## Build from Source

**1. Manual Build**

You need a Linux x64 host to cross-compile Node.js with the supplied `build.sh`.

Example on Ubuntu 24.04 x64:
```sh
sudo apt-get update && sudo apt-get install -y build-essential unzip jq

# arm64
./build.sh v26.13.1 arm64

# x64
# ./build.sh v26.13.1 x64
```

> Ubuntu 26.04 is not supported.

**2. CI Build**

If you are familiar with GitHub Actions, you can reuse the workflow in this repository to build on GitHub-hosted runners.

In that case, GitHub provides the build machines, so you do not need to prepare a local build environment.

Steps for your own builds:
1. Fork this repo.
2. Enable workflow under the “Actions” tab.
3. Run the workflow manually with a release tag (e.g. `v26.13.1`). It builds both `arm64` and `x64`, smoke-tests each artifact in DockerHarmony on the matching GitHub runner, and creates the matching GitHub Release. Manual `main` builds only produce artifacts.
4. The workflow also has a scheduled job that builds `main` every day and keeps the artifacts for a week.

## License

The build scripts in this repository are 0BSD licensed.

Each tarball includes `LICENSE`, the Node.js upstream license with the notices for its bundled third-party components (OpenSSL, ICU, V8, etc.).
