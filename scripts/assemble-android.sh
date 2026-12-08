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
