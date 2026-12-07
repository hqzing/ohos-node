<div align="center">
<p><a href="README.md">English</a> | 简体中文 </p>
</div>

# ohos-node

本项目为 OpenHarmony 平台构建 Node.js，并发布预构建包。

## 获取预构建包

预构建包可以从以下两个来源获取：

**1. [GitHub Releases](https://github.com/ohos-node/ohos-node/releases)**

**2. [分发源](https://ohos-node.com/dist)** — 自托管的 Node.js 分发源，与 [nodejs.org/dist](https://nodejs.org/dist) 兼容。

## 用法

**1. 手动安装**

解压压缩包，将解压出的 `bin` 目录加入 `PATH` 即可：

```sh
tar -zxf node-v26.13.1-openharmony-arm64.tar.gz
export PATH=$PATH:$(realpath node-v26.13.1-openharmony-arm64/bin)

# 现在可以使用 node 命令了
```

**2. 使用 nvm / fnm 安装**

通过 [Harmonybrew](https://atomgit.com/Harmonybrew) 安装 nvm / fnm，然后指定使用这个分发源：

```sh
# nvm
NVM_NODEJS_ORG_MIRROR=https://ohos-node.com/dist nvm install v26.13.1
# fnm
FNM_NODE_DIST_MIRROR=https://ohos-node.com/dist fnm install 26
```

## 从源码构建

**1. 手动构建**

需要用一台 Linux x64 服务器来运行项目里的 build.sh，以实现 Node.js 的交叉编译。

这里以 Ubuntu 24.04 x64 作为示例：
```sh
sudo apt-get update && sudo apt-get install -y build-essential unzip jq

# arm64
./build.sh v26.13.1 arm64

# x64
# ./build.sh v26.13.1 x64
```

> 不支持 Ubuntu 26.04。

**2. CI 构建**

如果你熟悉 GitHub Actions，你可以直接复用项目内的工作流配置，使用 GitHub 的流水线来完成构建。

这种情况下，你使用的是 GitHub 提供的构建机，不需要自己准备构建环境。

进行个人构建的步骤：
1. Fork 本项目，生成个人仓库
2. 在个人仓库的“Actions”菜单中启用工作流
3. 手动运行工作流，输入要发布的版本 tag（例如 `v26.13.1`）。流水线会构建 `arm64` 和 `x64`，在对应架构的 runner 上用 DockerHarmony 做冒烟测试，并创建对应的 GitHub Release。手动构建 `main` 只生成 artifact。
4. 工作流还配置了定时任务，每天构建 `main` 分支，产物保留一周。

## 许可证

本仓库的构建脚本采用 0BSD 许可证。

每个压缩包包含 `LICENSE`，即 Node.js 上游许可证及其内置三方组件（OpenSSL、ICU、V8 等）的声明。
