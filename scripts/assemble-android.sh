#!/usr/bin/env bash
# 组装 Flutter Android 宿主：
# 1) 让 flutter 自己生成 android/（版本兼容由 SDK 保证，不手写易碎模板）
# 2) 覆盖成我们的宿主（MainActivity / JNI / 清单 / 签名配置）
# 3) 放入 libnode 与内核包
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

command -v flutter >/dev/null || { echo "缺少 flutter：本机无 SDK 时请在 CI 里跑" >&2; exit 1; }

if [ ! -d android ]; then
  echo "==> flutter create 生成 android 宿主"
  flutter create --platforms=android --org dev.aeroflora --project-name aeroflora .
fi

# flutter create 会塞一个引用 MyApp 的模板测试，与我们的入口不符，直接删掉
rm -f test/widget_test.dart

echo "==> pin-agp：固定 AGP 8.x（插件 flutter_inappwebview 6.1.5 仍用 proguard-android.txt，AGP 9 已移除）"
python3 - <<'PIN'
import re, pathlib, sys
p = pathlib.Path('android/settings.gradle.kts')
s = p.read_text()
new, n = re.subn(
    r'id\("com\.android\.application"\)\s+version\s+"[^"]+"',
    'id("com.android.application") version "9.1.1"', s)
if n != 1:
    sys.exit(f"settings.gradle.kts 里没找到唯一的 AGP 版本行（匹配 {n} 处），无法固定")
p.write_text(new)
print("AGP 已固定为 8.9.2")
PIN

echo "==> patch-inappwebview：AGP 9 移除了 proguard-android.txt，改用 proguard-android-optimize.txt"
PLUGIN_GRADLE=$(ls -d "$HOME"/.pub-cache/hosted/pub.dev/flutter_inappwebview_android-*/android/build.gradle 2>/dev/null | head -1)
if [ -z "$PLUGIN_GRADLE" ]; then
  echo "找不到 flutter_inappwebview_android 的 build.gradle，无法打补丁" >&2
  exit 1
fi
if grep -q "proguard-android.txt" "$PLUGIN_GRADLE"; then
  sed -i "s/proguard-android\.txt/proguard-android-optimize.txt/g" "$PLUGIN_GRADLE"
  echo "  已修补：$PLUGIN_GRADLE"
elif ! grep -q "proguard-android-optimize.txt" "$PLUGIN_GRADLE"; then
  echo "插件里既没有 proguard-android.txt 也没有 optimize 版本，脚本假设已过期，需人工确认" >&2
  exit 1
else
  echo "  无需修补（已是 optimize 版本）"
fi

echo "==> 覆盖宿主文件"
cp platform/android/app/build.gradle.kts android/app/build.gradle.kts
cp platform/android/app/src/main/AndroidManifest.xml android/app/src/main/AndroidManifest.xml
mkdir -p android/app/src/main/res/xml android/app/src/main/cpp
cp platform/android/app/src/main/res/xml/network_security_config.xml android/app/src/main/res/xml/
cp platform/android/app/src/main/cpp/* android/app/src/main/cpp/
rm -rf android/app/src/main/kotlin
cp -r platform/android/app/src/main/kotlin android/app/src/main/

echo "==> 取运行时与内核"
bash scripts/fetch-libnode.sh
bash scripts/make-bouquet.sh

echo "==> 完成"
