#!/usr/bin/env bash
# 打一束花：从上游 SillyTavern 指定 tag 拉源码、装依赖、压成 bouquet.zip。
# 这个脚本是「内核从哪来」的唯一实现，本地与 CI 共用。
set -euo pipefail

ST_TAG="${ST_TAG:-1.19.1}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="$ROOT/app/src/main/assets/kernel"
WORK="${BOUQUET_WORKDIR:-${TMPDIR:-/tmp}/aeroflora-bouquet}"
CACHE="${BOUQUET_CACHE:-${TMPDIR:-/tmp}/aeroflora-cache}"
TARBALL="$CACHE/SillyTavern-$ST_TAG.tar.gz"

mkdir -p "$CACHE" "$OUT"

echo "==> 拉取 SillyTavern $ST_TAG"
if [ ! -f "$TARBALL" ]; then
  curl -fSL --retry 3 --retry-delay 3 \
    -o "$TARBALL" \
    "https://github.com/SillyTavern/SillyTavern/archive/refs/tags/$ST_TAG.tar.gz" || {
      echo "拉取失败：tag $ST_TAG 可能不存在，或网络不通。" >&2
      exit 1
    }
fi

rm -rf "$WORK"
mkdir -p "$WORK"
tar xzf "$TARBALL" -C "$WORK" --strip-components=1

cd "$WORK"

# 上游要求 Node >= 20，与内置运行时（22.x）比对，不满足就别打包，免得设备上跑到一半崩
REQ="$(python3 -c "import json;print(json.load(open('server.js') and open('package.json'))['engines']['node'])" 2>/dev/null || echo ">= 20")"
echo "==> 上游要求 Node $REQ（内置 22.23.2）"
python3 - "$REQ" <<'PY'
import sys, re
req = sys.argv[1]
m = re.search(r'(\d+)', req)
need = int(m.group(1)) if m else 20
if need > 22:
    sys.exit(f"上游要求 Node >= {need}，内置运行时是 22.x：必须升级外壳，不能只换内核。")
print(f"    Node 要求满足（需要 >= {need}）")
PY

echo "==> 安装依赖"
if [ -f package-lock.json ]; then
  npm ci --no-audit --no-fund --omit=optional
else
  npm install --no-audit --no-fund --omit=optional
fi

echo "==> 校验：不得含平台相关原生模块"
NATIVE="$(find node_modules -name "*.node" -not -path "*wasm*" 2>/dev/null | head -5 || true)"
if [ -n "$NATIVE" ]; then
  echo "发现原生 .node 模块，Android 上无法加载：" >&2
  echo "$NATIVE" >&2
  echo "需要为 android-arm64 交叉编译，或从依赖里移除。" >&2
  exit 1
fi

[ -f server.js ] || { echo "缺少 server.js：源码包不完整" >&2; exit 1; }
[ -d node_modules/express ] || { echo "缺少 node_modules/express：依赖安装失败" >&2; exit 1; }

echo "==> 打包 bouquet.zip"
rm -f "$OUT/bouquet.zip"
zip -qr "$OUT/bouquet.zip" . -x "*.git*" -x "*/test/*" -x "*/tests/*"
printf '%s' "$ST_TAG" > "$OUT/VERSION"

echo "==> 完成：$(du -h "$OUT/bouquet.zip" | cut -f1) / 内核 $ST_TAG / $(unzip -l "$OUT/bouquet.zip" | tail -1 | awk '{print $2}') 个条目"
