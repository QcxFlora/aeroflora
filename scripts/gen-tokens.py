#!/usr/bin/env python3
"""design/tokens.json → tokens.css + FluentTokens.kt

一条规则：CSS 与 Kotlin 只允许引用这里生成的语义名，禁止在组件里写裸值。
需要的键缺失就报错退出，不填默认值。
"""
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC = ROOT / "design" / "tokens.json"
CSS_OUT = ROOT / "app/src/main/assets/skin/tokens.css"
KT_OUT = ROOT / "app/src/main/java/dev/aeroflora/shell/ui/FluentTokens.kt"
DART_OUT = ROOT / "lib/theme/tokens.g.dart"
FLUTTER_ASSET_CSS = ROOT / "assets/skin/tokens.css"

REQUIRED = {
    "light": ["mica", "cardFill", "cardStroke", "flyoutFill", "flyoutStroke", "textPrimary",
              "textSecondary", "textTertiary", "textDisabled", "textOnAccent", "controlFill",
              "controlFillHover", "controlFillPressed", "controlStroke", "controlStrokeStrong",
              "accent", "accentHover", "accentPressed", "accentText", "success", "caution",
              "critical", "divider", "focusOuter", "focusInner", "selection", "layer", "smoke"],
}


def rgb(v: str) -> tuple[int, int, int, float]:
    v = v.strip()
    if v.startswith("#"):
        h = v[1:]
        if len(h) == 3:
            h = "".join(c * 2 for c in h)
        if len(h) == 6:
            return int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 1.0
        if len(h) == 8:
            return int(h[2:4], 16), int(h[4:6], 16), int(h[6:8], 16), int(h[0:2], 16) / 255
    m = re.fullmatch(r"rgba?\(([^)]+)\)", v)
    if m:
        parts = [p.strip() for p in m.group(1).split(",")]
        a = float(parts[3]) if len(parts) > 3 else 1.0
        return int(parts[0]), int(parts[1]), int(parts[2]), a
    raise ValueError(f"无法解析颜色：{v}")


def css(v: str) -> str:
    r, g, b, a = rgb(v)
    return f"rgb({r} {g} {b})" if a >= 0.999 else f"rgb({r} {g} {b} / {a:.3f})"


def kt(v: str) -> str:
    r, g, b, a = rgb(v)
    return f"Color(0x{round(a * 255):02X}{r:02X}{g:02X}{b:02X})"


def dart_color(v: str) -> str:
    r, g, b, a = rgb(v)
    return f"Color(0x{round(a * 255):02X}{r:02X}{g:02X}{b:02X})"


def main() -> None:
    data = json.loads(SRC.read_text(encoding="utf-8"))
    colors = data["color"]

    for theme, keys in REQUIRED.items():
        missing = [k for k in keys if k not in colors[theme]]
        if missing:
            sys.exit(f"tokens.json 的 color.{theme} 缺少：{', '.join(missing)}")

    def block(theme: str, indent: str) -> str:
        return "\n".join(f"{indent}--fl-{k}: {css(v)};" for k, v in colors[theme].items())

    def css_text() -> str:
        lines = [
            "/* 由 design/tokens.json 生成，勿手改。生成器：scripts/gen-tokens.py */",
            ":root {",
            block("light", "  "),
        ]
        for k, v in data["radius"].items():
            lines.append(f"  --fl-radius-{k}: {v}px;")
        for k, v in data["space"].items():
            lines.append(f"  --fl-space-{k}: {v}px;")
        for k, v in data["size"].items():
            lines.append(f"  --fl-size-{k}: {v}px;")
        for k, v in data["type"].items():
            lines.append(f"  --fl-type-{k}: {v['weight']} {v['size']}px/{v['line']}px;")
        for k, v in data["motion"].items():
            lines.append(f"  --fl-motion-{k}: {v};")
        for k, v in data["elevation"].items():
            lines.append(f"  --fl-elevation-{k}: {v};")
        lines += [
            "}",
            "",
            'html[data-fl-theme="dark"] {',
            block("dark", "  "),
            "}",
            "",
            "/* 跟随系统：外壳未显式指定主题时生效 */",
            "@media (prefers-color-scheme: dark) {",
            '  html:not([data-fl-theme="light"]) {',
            block("dark", "    "),
            "  }",
            "}",
            "",
        ]
        return "\n".join(lines)

    text = css_text()
    CSS_OUT.parent.mkdir(parents=True, exist_ok=True)
    CSS_OUT.write_text(text, encoding="utf-8")
    FLUTTER_ASSET_CSS.parent.mkdir(parents=True, exist_ok=True)
    FLUTTER_ASSET_CSS.write_text(text, encoding="utf-8")

    def palette(theme: str) -> str:
        return ",\n".join(f"    {k} = {kt(v)}" for k, v in colors[theme].items())

    out = [
        "// 由 design/tokens.json 生成，勿手改。生成器：scripts/gen-tokens.py",
        "package dev.aeroflora.shell.ui",
        "",
        "import androidx.compose.ui.graphics.Color",
        "import androidx.compose.ui.text.TextStyle",
        "import androidx.compose.ui.text.font.FontWeight",
        "import androidx.compose.ui.unit.dp",
        "import androidx.compose.ui.unit.sp",
        "",
        f"val LightPalette = FluentPalette(\n{palette('light')}\n)",
        "",
        f"val DarkPalette = FluentPalette(\n{palette('dark')}\n)",
        "",
        "object FluentType {",
    ]
    for k, v in data["type"].items():
        out.append(
            f"    val {k} = TextStyle(fontSize = {v['size']}.sp, lineHeight = {v['line']}.sp,"
            f" fontWeight = FontWeight({v['weight']}))"
        )
    out += ["}", "", "object FluentDim {"]
    for k, v in data["radius"].items():
        out.append(f"    val radius{k.capitalize()} = {v}.dp")
    for k, v in data["space"].items():
        out.append(f"    val space{k.capitalize()} = {v}.dp")
    for k, v in data["size"].items():
        out.append(f"    val {k} = {v}.dp")
    out += ["}", ""]
    KT_OUT.write_text("\n".join(out), encoding="utf-8")

    # ---------- Dart ----------
    def dartist(theme: str) -> str:
        return ",\n".join(f"    {k}: {dart_color(v)}" for k, v in colors[theme].items())

    dart = [
        "// 由 design/tokens.json 生成，勿手改。生成器：scripts/gen-tokens.py",
        "import 'dart:ui';",
        "",
        "const lightTokens = FluentTokens(",
        dartist("light"),
        ");",
        "",
        "const darkTokens = FluentTokens(",
        dartist("dark"),
        ");",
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

    # 字阶与尺寸：同样从 tokens.json 生成，Dart 侧不手抄数字
    dart += ["class FluentTypo {",
             "  const FluentTypo(this.size, this.line, this.weight);",
             "  final double size; final double line; final double weight;",
             "}", ""]
    for k, v in data["type"].items():
        dart.append(f"const typo{k[0].upper() + k[1:]} = FluentTypo({v['size']}.0, {v['line']}.0, {v['weight']}.0);")
    dart += ["", "class FluentDim {"]
    for k, v in data["radius"].items():
        dart.append(f"  static const double radius{k[0].upper() + k[1:]} = {v}.0;")
    for k, v in data["space"].items():
        dart.append(f"  static const double space{k[0].upper() + k[1:]} = {v}.0;")
    for k, v in data["size"].items():
        dart.append(f"  static const double {k} = {v}.0;")
    dart += ["}", ""]

    DART_OUT.parent.mkdir(parents=True, exist_ok=True)
    DART_OUT.write_text("\n".join(dart), encoding="utf-8")

    print(f"[gen-tokens] color {len(colors['light'])} × 2 主题 → {CSS_OUT.name}, {KT_OUT.name}, {DART_OUT.name}")


if __name__ == "__main__":
    main()
