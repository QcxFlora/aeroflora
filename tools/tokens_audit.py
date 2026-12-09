#!/usr/bin/env python3
"""令牌审计：把"像不像 Windows"变成可执行断言，而不是靠眼看。

三条硬规则，任何一条不满足就退出码 1，CI 直接红：

1. 每个令牌必须有出处。tokens.json 里的每一条颜色/尺寸/字阶/材质，
   都要能在 sources 里被一条规则覆盖（支持 `color.*` 这类通配）。
   没有出处 = 我自己编的 = 构不出来。
2. 尺寸必须落在 4epx 网格上。Windows 的布局单位是 4，`
   尺寸不是 4 的倍数时，在 125%/150% 缩放下会出现半像素发虚。
   特例（caption 文字的 12/16 行高、描边 1px）走 ALLOW_OFF_GRID。
3. 样式表不许出现裸值。fluent.css 里只要还有 `#RRGGBB` 或白名单外的
   `NNpx`，就说明有值绕过了生成器，令牌不再是单一真源。

用法：python3 tools/tokens_audit.py
"""
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
TOKENS = ROOT / "design" / "tokens.json"
CSS = ROOT / "assets" / "skin" / "fluent.css"

# 允许脱离 4epx 网格的键：描边、文字行高、滚动条、开关滑块这类由系统口径决定的尺寸
ALLOW_OFF_GRID = {
    "radius.small", "radius.control", "radius.overlay", "radius.pill",
    "size.iconButton", "size.toggleKnob", "size.badgeHeight",
    "size.sliderThumbW", "size.sliderThumbH",
    "type.caption.line", "type.body.line", "type.subtitle.line",
    "type.title.line", "type.titleLarge.line", "type.display.line",
    "space.xs",
}

# CSS 里允许出现的像素值：0 无边框、1px 描边、2px 焦点环、3px 选中条、4px 线、12px 滚动条
CSS_PX_ALLOW = {0, 1, 2, 3, 4, 12}

errors: list[str] = []


def flatten(node, prefix=""):
    """把嵌套字典摊成点路径 -> 值，只保留标量叶子。"""
    out = {}
    if isinstance(node, dict):
        for k, v in node.items():
            if k.startswith("$"):
                continue
            out.update(flatten(v, f"{prefix}{k}." if prefix or True else k))
    elif isinstance(node, list):
        return out
    else:
        out[prefix.rstrip(".")] = node
    return out


def resolve_sources(sources: dict):
    """把 sources 的键展开成匹配器：`color.*.accent` 之类原样保留，交给 fnmatch。"""
    import fnmatch
    patterns = list(sources.keys())

    def covered(path: str) -> bool:
        for p in patterns:
            if fnmatch.fnmatchcase(path, p):
                return True
        return False

    return covered, patterns


def check_provenance(data):
    sources = data.get("sources") or {}
    if not sources:
        errors.append("tokens.json 没有 sources：任何值都不可追溯")
        return
    covered, patterns = resolve_sources(sources)

    leaves = flatten({k: v for k, v in data.items() if k not in ("sources", "$comment")})
    missing = []
    for path, value in leaves.items():
        if path.startswith("provenance."):
            continue  # provenance 是人读的说明段落，不是令牌
        if isinstance(value, str) and len(value) > 40:
            continue  # 说明性长文本
        if not covered(path):
            missing.append(f"{path} = {value!r}")

    # 出处必须写清是哪一类，避免"看起来有依据"的含糊话
    vague = []
    for key, note in sources.items():
        text = str(note).strip()
        if not (text.startswith("official:") or text.startswith("derived:") or text.startswith("self:")):
            vague.append(f"{key} → {text[:60]}")
    if vague:
        errors.append(
            "sources 必须以 official: / derived: / self: 开头，说明这个值到底是查来的、推的、还是我们自己定的：\n    "
            + "\n    ".join(vague)
        )

    if missing:
        errors.append(
            "以下令牌没有出处（sources 未覆盖），不允许凭空存在：\n    "
            + "\n    ".join(sorted(missing))
        )


def check_grid(data):
    """尺寸类令牌必须落在 4epx 网格上。"""
    groups = ("space", "size", "layout", "radius")
    for group in groups:
        for k, v in (data.get(group) or {}).items():
            path = f"{group}.{k}"
            if path in ALLOW_OFF_GRID:
                continue
            if not isinstance(v, (int, float)):
                continue
            if v and v % 4 != 0:
                errors.append(f"{path} = {v} 不在 4epx 网格上（WinUI 布局单位是 4）")


def check_css():
    if not CSS.exists():
        errors.append(f"缺少样式表：{CSS}")
        return
    text = re.sub(r"/\*.*?\*/", "", CSS.read_text(encoding="utf-8"), flags=re.S)
    for lineno, line in enumerate(text.splitlines(), 1):
        if re.search(r"#[0-9a-fA-F]{3,8}\b", line):
            errors.append(f"fluent.css:{lineno} 出现颜色字面量，必须走 var(--fl-*)：{line.strip()[:70]}")
        for m in re.finditer(r"(?<![\w.-])(\d+)px", line):
            v = int(m.group(1))
            if v not in CSS_PX_ALLOW:
                errors.append(
                    f"fluent.css:{lineno} 出现尺寸字面量 {v}px，必须走令牌：{line.strip()[:70]}"
                )


def main():
    data = json.loads(TOKENS.read_text(encoding="utf-8"))
    check_provenance(data)
    check_grid(data)
    check_css()

    if errors:
        print(f"[tokens-audit] 失败，{len(errors)} 处：", file=sys.stderr)
        for e in errors:
            print(f"  - {e}", file=sys.stderr)
        sys.exit(1)

    leaves = flatten({k: v for k, v in data.items() if k not in ("sources", "$comment")})
    print(f"[tokens-audit] 通过：{len(leaves)} 个令牌全部有出处，样式表无裸值")


if __name__ == "__main__":
    main()
