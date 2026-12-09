#!/usr/bin/env bash
# 取 Android arm64 的 libnode.so（nodejs-mobile 社区 fork，Node 22.23.2）。
# 失败必须报错退出，不允许留下半成品让后续 dlopen 在设备上炸。
set -euo pipefail

NODE_MOBILE_TAG="${NODE_MOBILE_TAG:-v22.23.2}"
URL="${LIBNODE_URL:-https://github.com/OpenFlun/nodejs-mobile/releases/download/${NODE_MOBILE_TAG}/android-libnode.zip}"

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEST="$ROOT/android/app/src/main/jniLibs/arm64-v8a"
ZIP="${TMPDIR:-/tmp}/android-libnode-${NODE_MOBILE_TAG}.zip"

echo "==> 下载 libnode：$URL"
if [ ! -f "$ZIP" ]; then
  curl -fSL --retry 3 --retry-delay 3 -o "$ZIP" "$URL" || {
    echo "下载失败：$URL" >&2
    echo "可设置 LIBNODE_URL 指向镜像，或把 android-libnode.zip 放到 ${TMPDIR:-/tmp} 后重试。" >&2
    exit 1
  }
fi

mkdir -p "$DEST"
unzip -o -j "$ZIP" "libnode/bin/arm64-v8a/libnode.so" -d "$DEST" > /dev/null || {
  echo "解压失败：压缩包内没有 libnode/bin/arm64-v8a/libnode.so" >&2
  exit 1
}

[ -f "$DEST/libnode.so" ] || { echo "libnode.so 未落地：$DEST" >&2; exit 1; }

# libnode.so 自身 NEEDED libc++_shared.so；缺了它设备上一 dlopen 就崩
SDK="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-}}"
NDK_VER="${NDK_VERSION:-27.0.12077973}"
CXX_SHARED="$SDK/ndk/$NDK_VER/toolchains/llvm/prebuilt/linux-x86_64/sysroot/usr/lib/aarch64-linux-android/libc++_shared.so"
if [ ! -f "$CXX_SHARED" ]; then
  echo "找不到 libc++_shared.so：$CXX_SHARED" >&2
  echo "请确认 ANDROID_SDK_ROOT 已设置，且已安装 ndk;$NDK_VER" >&2
  exit 1
fi
cp -f "$CXX_SHARED" "$DEST/libc++_shared.so"
# 某些 nodejs-mobile 构建的 libnode.so 的 DT_NEEDED 是 "liblibc++_shared.so"（多一个 lib）。
# 两种名字都给一份：SONAME 相同，动态链接器按 soname 去重，不会重复加载。
cp -f "$CXX_SHARED" "$DEST/liblibc++_shared.so"

echo "==> libnode.so $(du -h "$DEST/libnode.so" | cut -f1) / libc++_shared.so $(du -h "$DEST/libc++_shared.so" | cut -f1)"
echo "==> sha256 $(sha256sum "$DEST/libnode.so" | cut -c1-32)…"
