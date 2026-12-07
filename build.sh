#!/bin/sh
set -e

if [ -z "$1" ] || [ -z "$2" ]; then
    echo "usage: ./build.sh <branch name or tag name> <arm64|x64>"
    echo "example: ./build.sh main arm64"
    echo "example: ./build.sh v26.13.1 x64"
    exit 1
fi

version=$1
arch=$2
workdir=$(pwd)
jobs=${JOBS:-$(nproc)}
PYTHON=${PYTHON:-python3}
export PYTHON

NODE_GIT_URL=${NODE_GIT_URL:-https://github.com/nodejs/node.git}
LLVM19_URL=${LLVM19_URL:-https://repo.huaweicloud.com/openharmony/compiler/clang/19.1.4-79830f/linux/clang_linux-x86_64-79830f-20260223.tar.gz}
NDK19_URL=${NDK19_URL:-https://repo.huaweicloud.com/openharmony/compiler/clang/19.1.4-79830f/linux/libcxx-ndk_linux-x86_64-79830f-20260223.tar.gz}
SDK_URL=${SDK_URL:-https://repo.huaweicloud.com/openharmony/os/7.0-Release/ohos-sdk-windows_linux-public.tar.gz}

case "$arch" in
    arm64) triple=aarch64-unknown-linux-ohos; sdk_triple=aarch64-linux-ohos; dest_cpu=arm64 ;;
    x64)   triple=x86_64-unknown-linux-ohos;  sdk_triple=x86_64-linux-ohos;  dest_cpu=x64 ;;
    *) echo "unsupported arch: $arch"; exit 1 ;;
esac

rm -rf node \
  node-${version}-openharmony-${arch} \
  node-${version}-openharmony-${arch}.tar.gz \
  node-${version}-openharmony-${arch}.tar.xz

if [ ! -d ohos-sdk/linux ]; then
    curl -fL "$SDK_URL" -o ohos-sdk-public.tar.gz
    tar -zxf ohos-sdk-public.tar.gz ohos-sdk/linux
    cd ohos-sdk/linux
    unzip -q toolchains-*.zip
    if [ ! -d "$workdir/sdk-native/native/sysroot" ]; then
        unzip -q native-*.zip -d "$workdir/sdk-native"
    fi
    rm -f *.zip
    cd ../..
fi

if [ ! -d sdk-native/native/sysroot ]; then
    echo "ERROR: sdk-native/native/sysroot is missing; remove ohos-sdk-public.tar.gz and ohos-sdk/ to re-extract" >&2
    exit 1
fi

if [ ! -x "llvm-19/llvm/bin/${triple}-clang" ]; then
    curl -fL "$LLVM19_URL" -o LLVM-19.tar.gz
    mkdir -p llvm-19/llvm
    tar -zxf LLVM-19.tar.gz -C llvm-19/llvm --strip-components=1
    rm -f LLVM-19.tar.gz
fi

# App-side libc++ headers select the __n1 ABI used by OpenHarmony addons.
if [ ! -d llvm-19/ndk/include/libcxx-ohos/include/c++/v1 ]; then
    curl -fL "$NDK19_URL" -o libcxx-ndk.tar.gz
    rm -rf llvm-19/ndk
    mkdir -p llvm-19/ndk
    tar -zxf libcxx-ndk.tar.gz -C llvm-19/ndk --strip-components=1
    rm -f libcxx-ndk.tar.gz
fi

if ! grep -q '_LIBCPP_ABI_NAMESPACE __n1' \
        llvm-19/ndk/include/libcxx-ohos/include/c++/v1/__config_site; then
    echo "ERROR: libcxx-ndk headers do not select the __n1 ABI; remove llvm-19/ndk/ and retry" >&2
    exit 1
fi

if [ -e llvm-19/sysroot ] && [ ! -L llvm-19/sysroot ]; then
    rm -rf llvm-19/sysroot
fi
ln -sfn "$workdir/sdk-native/native/sysroot" llvm-19/sysroot

if [ -n "${NODE_SRC_DIR:-}" ]; then
    # Reuse an extracted Node.js source tree without patches applied.
    cp -a "$NODE_SRC_DIR" node
else
    git clone --branch "$version" --depth 1 "$NODE_GIT_URL"
fi
cd node

# Use the NDK libc++ headers (__n1) and the app-side SDK link directory.
# The SDK's libc++.so is a linker script: INPUT(-lc++_shared).
ndk_cxx_include="$workdir/llvm-19/ndk/include/libcxx-ohos/include/c++/v1"
llvm_cxx_include="$workdir/llvm-19/llvm/include/libcxx-ohos/include/c++/v1"
sdk_cxx_lib="$workdir/sdk-native/native/llvm/lib/${sdk_triple}"
libcxx_flags="-nostdinc++ -isystem $ndk_cxx_include -isystem $llvm_cxx_include -L$sdk_cxx_lib"

export CC="$workdir/llvm-19/llvm/bin/${triple}-clang -fno-emulated-tls $libcxx_flags"
export CXX="$workdir/llvm-19/llvm/bin/${triple}-clang++ -fno-emulated-tls $libcxx_flags"

# Node.js host artifacts require GCC >= 13.
host_gcc_major=$(gcc -dumpversion 2>/dev/null | cut -d. -f1)
if command -v gcc-13 >/dev/null 2>&1; then
    export CC_host="gcc-13"
    export CXX_host="g++-13"
elif [ -n "$host_gcc_major" ] && [ "$host_gcc_major" -ge 13 ]; then
    export CC_host="gcc"
    export CXX_host="g++"
else
    echo "ERROR: GCC >= 13 is required to build the Node.js host artifacts." >&2
    exit 1
fi

# These versions ship a gyp make generator without the openharmony flavor.
# v22.20.0+ and v24.7.0+ already carry the fix upstream.
need_patch_0001_versions="v22.17.0 v22.17.1 v22.18.0 v22.19.0 v24.2.0 v24.3.0 v24.4.0 v24.4.1 v24.5.0 v24.6.0"
if echo " $need_patch_0001_versions " | grep -q " $version "; then
    patch -p1 < ../0001-fix-argument-list-too-long.patch
fi

need_patch_0002_versions="^v22\."
if echo "$version" | grep -q "$need_patch_0002_versions"; then
    patch -p1 < ../0002-use-C++20-for-Node.js-core.patch
fi

need_no_error_versions="v24.2.0 v24.3.0 v24.4.0 v24.4.1 v24.5.0 \
                        v24.6.0 v24.7.0 v24.8.0 v22.17.0 v22.17.1 \
                        v22.18.0 v22.19.0"
if echo " $need_no_error_versions " | grep -q " $version "; then
    export CC="$CC -Wno-error=implicit-function-declaration"
    export CXX="$CXX -Wno-error=implicit-function-declaration"
fi

CONFIGURE_ARGS="--dest-cpu=${dest_cpu} \
  --dest-os=openharmony \
  --cross-compiling \
  --openssl-no-asm \
  --prefix=$workdir/node-${version}-openharmony-${arch}"

# Disable Temporal when supported; it breaks OHOS cross-compilation.
if $PYTHON ./configure --help 2>&1 | grep -q -- "--v8-disable-temporal-support"; then
    CONFIGURE_ARGS="$CONFIGURE_ARGS --v8-disable-temporal-support"
fi

$PYTHON ./configure $CONFIGURE_ARGS

make -j${jobs}
make install
cd ..

# Require the system libc++_shared.so instead of a static C++ runtime.
node_bin="$workdir/node-${version}-openharmony-${arch}/bin/node"
needed=$("$workdir/llvm-19/llvm/bin/llvm-readelf" -d "$node_bin" \
  | sed -n 's/.*Shared library: \[\(.*\)\]/\1/p')
expected=$(printf 'libc++_shared.so\nlibc.so\n')
if [ "$needed" != "$expected" ]; then
    echo "ERROR: expected NEEDED exactly libc++_shared.so + libc.so, got:" >&2
    printf '%s\n' "$needed" >&2
    exit 1
fi

$workdir/ohos-sdk/linux/toolchains/lib/binary-sign-tool sign \
  -inFile node-${version}-openharmony-${arch}/bin/node \
  -outFile node-${version}-openharmony-${arch}/bin/node \
  -selfSign 1

# Node.js upstream license, including bundled third-party notices.
cp node/LICENSE node-${version}-openharmony-${arch}/LICENSE
tar -zcf node-${version}-openharmony-${arch}.tar.gz node-${version}-openharmony-${arch}
tar -Jcf node-${version}-openharmony-${arch}.tar.xz node-${version}-openharmony-${arch}
