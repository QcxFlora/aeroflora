#!/usr/bin/env python3
"""design/tokens.json → assets/skin/tokens.css + lib/theme/tokens.g.dart

唯一真源。CSS（酒馆皮肤）与 Dart（外壳 UI）必须出自同一份 JSON，
否则 Windows 风格会劈成两张皮。缺键即报错，不填默认值。
"""
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC = ROOT / "design" / "tokens.json"
CSS_OUT = ROOT / "assets/skin/tokens.css"
DART_OUT = ROOT / "lib/theme/tokens.g.dart"

REQUIRED = [
    "mica", "micaAlt", "layer", "cardFill", "cardStroke", "flyoutFill", "flyoutStroke",
    "smoke", "textPrimary", "textSecondary", "textTertiary", "textDisabled", "textOnAccent",
    "controlFill", "controlFillHover", "controlFillPressed", "controlStroke",
    "controlStrokeStrong", "controlFillDisabled", "accent", "accentHover", "accentPressed",
    "accentText", "success", "caution", "critical", "divider", "focusOuter", "focusInner",
    "selection",
]

HEX = set("0123456789abcdefABCDEF")


def fail(msg: str) -> None:
    print(f"[gen-tokens] 错误：{msg}", file=sys.stderr)
    sys.exit(1)


def rgba(value: str) -> tuple[int, int, int, float]:
    v = value.strip()
    if v.startswith("#"):
        h = v[1:]
        if len(h) == 3:
            h = "".join(c * 2 for c in h)
        if len(h) == 6 and all(c in HEX for c in h):
            return int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 1.0
        if len(h) == 8 and all(c in HEX for c in h):
            return int(h[2:4], 16), int(h[4:6], 16), int(h[6:8], 16), int(h[0:2], 16) / 255
    m = re.fullmatch(r"rgba?\(([^)]+)\)", v)
    if m:
        p = [x.strip() for x in m.group(1).split(",")]
        a = float(p[3]) if len(p) > 3 else 1.0
        return int(p[0]), int(p[1]), int(p[2]), a
    fail(f"无法解析颜色：{value}")


def css_color(value: str) -> str:
    r, g, b, a = rgba(value)
    return f"rgb({r} {g} {b})" if a >= 0.999 else f"rgb({r} {g} {b} / {a:.3f})"


def dart_color(value: str) -> str:
    r, g, b, a = rgba(value)
    return f"Color(0x{round(a * 255):02X}{r:02X}{g:02X}{b:02X})"


def main() -> None:
    data = json.loads(SRC.read_text(encoding="utf-8"))
    colors = data["color"]

    for theme in ("light", "dark"):
        if theme not in colors:
            fail(f"tokens.json 缺少 color.{theme}")
        missing = [k for k in REQUIRED if k not in colors[theme]]
        if missing:
            fail(f"color.{theme} 缺少令牌：{', '.join(missing)}")

    for key in ("layout", "bridge", "radius", "space", "size", "type", "motion", "elevation"):
        if key not in data:
            fail(f"tokens.json 缺少 {key}")

    bridge = {k: v for k, v in data["bridge"].items() if not k.startswith("$")}

    # ---------------- CSS ----------------
    def block(theme: str, indent: str) -> str:
        rows = [f"{indent}--fl-{k}: {css_color(v)};" for k, v in colors[theme].items()]
        # 酒馆自带的 --SmartTheme* 接到本令牌上，让上游自有 CSS 也走我们的配色
        for name, spec in bridge.items():
            if "color" in spec:
                ref = spec["color"]
                if ref not in colors[theme]:
                    fail(f"bridge.{name} 引用了不存在的颜色 color.{ref}")
                val = css_color(colors[theme][ref])
            elif "value" in spec:
                val = spec["value"]
            else:
                fail(f"bridge.{name} 必须写 color 或 value")
            rows.append(f"{indent}--SmartTheme{name}: {val} !important;")
        return "\n".join(rows)

    lines = [
        "/* 由 design/tokens.json 生成，勿手改。生成器：scripts/gen-tokens.py */",
        ":root, body {",
        block("light", "  "),
    ]
    for k, v in data["radius"].items():
        lines.append(f"  --fl-radius-{k}: {v}px;")
    for k, v in data["space"].items():
        lines.append(f"  --fl-space-{k}: {v}px;")
    for k, v in data["size"].items():
        lines.append(f"  --fl-size-{k}: {v}px;")
    for k, v in data["layout"].items():
        lines.append(f"  --fl-layout-{k}: {v}px;")
    for k, v in data["type"].items():
        lines.append(
            f"  --fl-type-{k}-size: {v['size']}px;\n"
            f"  --fl-type-{k}-line: {v['line']}px;\n"
            f"  --fl-type-{k}-weight: {v['weight']};\n"
            # 复合简写：CSS 的 font 简写不能拆成三个变量拼，必须先拼成一个值
            f'  --fl-type-{k}: {v["weight"]} {v["size"]}px/{v["line"]}px '
            f'"Segoe UI", "Selawik", system-ui, sans-serif;'
        )
    for k, v in data["motion"].items():
        lines.append(f"  --fl-motion-{k}: {v};")
    for k, v in data.get("material", {}).items():
        if k == "note":
            continue
        lines.append(f"  --fl-material-{k}: {v};")
    for k, v in data["elevation"].items():
        lines.append(f"  --fl-elevation-{k}: {v};")
    lines += [
        "}",
        "",
        'html[data-fl-theme="dark"], html[data-fl-theme="dark"] body {',
        block("dark", "  "),
        "}",
        "",
        "/* 外壳未显式指定主题时跟随系统 */",
        "@media (prefers-color-scheme: dark) {",
        '  html:not([data-fl-theme="light"]),',
        '  html:not([data-fl-theme="light"]) body {',
        block("dark", "    "),
        "  }",
        "}",
        "",
    ]
    CSS_OUT.parent.mkdir(parents=True, exist_ok=True)
    CSS_OUT.write_text("\n".join(lines), encoding="utf-8")

    # ---------------- Dart ----------------
    dart = [
        "// 由 design/tokens.json 生成，勿手改。生成器：scripts/gen-tokens.py",
        "import 'dart:ui';",
        "",
        "class FluentTokens {",
        "  const FluentTokens({",
    ]
    for k in colors["light"]:
        dart.append(f"    required this.{k},")
    dart += ["  });", ""]
    for k in colors["light"]:
        dart.append(f"  final Color {k};")
    dart += ["}", ""]

    for theme, name in (("light", "lightTokens"), ("dark", "darkTokens")):
        dart.append(f"const {name} = FluentTokens(")
        for k, v in colors[theme].items():
            dart.append(f"  {k}: {dart_color(v)},")
        dart += [");", ""]

    dart += [
        "class FluentTypo {",
        "  const FluentTypo(this.size, this.line, this.weight);",
        "  final double size;",
        "  final double line;",
        "  final double weight;",
        "}",
        "",
    ]
    for k, v in data["type"].items():
        dart.append(
            f"const typo{k[0].upper() + k[1:]} = FluentTypo({v['size']}.0, {v['line']}.0, {v['weight']}.0);"
        )
    dart += ["", "class FluentDim {"]
    for k, v in data["radius"].items():
        dart.append(f"  static const double radius{k[0].upper() + k[1:]} = {v}.0;")
    for k, v in data["space"].items():
        dart.append(f"  static const double space{k[0].upper() + k[1:]} = {v}.0;")
    for k, v in data["size"].items():
        dart.append(f"  static const double {k} = {v}.0;")
    for k, v in data["layout"].items():
        dart.append(f"  static const double layout{k[0].upper() + k[1:]} = {v}.0;")
    dart += ["}", ""]

    DART_OUT.parent.mkdir(parents=True, exist_ok=True)
    DART_OUT.write_text("\n".join(dart), encoding="utf-8")

    print(
        f"[gen-tokens] {len(colors['light'])} 个颜色 × 2 主题 → "
        f"{CSS_OUT.relative_to(ROOT)} / {DART_OUT.relative_to(ROOT)}"
    )


if __name__ == "__main__":
    main()
