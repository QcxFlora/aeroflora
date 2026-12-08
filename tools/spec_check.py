#!/usr/bin/env python3
"""数值审计：把 Win10 规范写成断言，读渲染后的 getComputedStyle 逐项比对。

不用截图做证——截图只能"看个大概"，这里要的是可复核的数字：
高度、圆角、字号、边框、颜色，对不上就退出码非 0。

用法：python3 tools/spec_check.py [url]
"""
import pathlib
import sys

from playwright.sync_api import sync_playwright

ROOT = pathlib.Path(__file__).resolve().parent.parent
SKIN = ROOT / "assets/skin"
URL = sys.argv[1] if len(sys.argv) > 1 else "http://127.0.0.1:8124/"

# (选择器, CSS 属性, 期望值, 说明)  期望值按官方规范/令牌填写
SPEC = [
    ("body", "font-size", "14px", "Win10 Body 14/20"),
    ("body", "line-height", "20px", "Win10 Body 14/20"),
    ("#send_textarea", "min-height", "32px", "控件高 32"),
    ("#send_textarea", "border-top-left-radius", "2px", "控件圆角 2"),
    ("#send_textarea", "border-top-width", "1px", "1px 描边"),
    ("#send_but", "width", "32px", "按钮 32×32"),
    ("#send_but", "height", "32px", "按钮 32×32"),
    ("#top-settings-holder .drawer-icon", "font-size", "15px", "顶栏图标 15px"),
    ("#top-settings-holder .drawer-icon", "width", "32px", "顶栏图标 32 宽"),
]


def main() -> None:
    for f in ("tokens.css", "fluent.css"):
        if not (SKIN / f).is_file():
            sys.exit(f"缺少 {SKIN / f}")

    with sync_playwright() as p:
        browser = p.chromium.launch()
        page = browser.new_page(viewport={"width": 412, "height": 915})
        page.goto(URL, wait_until="domcontentloaded", timeout=60000)
        page.wait_for_selector("#chat", timeout=60000)

        page.add_style_tag(content=(SKIN / "tokens.css").read_text())
        page.add_style_tag(content=(SKIN / "fluent.css").read_text())
        page.add_script_tag(content=(SKIN / "fluent.js").read_text())
        page.wait_for_timeout(600)

        results = []
        for sel, prop, want, note in SPEC:
            got = page.evaluate(
                """([sel, prop]) => {
                    const el = document.querySelector(sel);
                    return el ? getComputedStyle(el).getPropertyValue(prop) : null;
                }""",
                [sel, prop],
            )
            results.append((sel, prop, want, got, note))

        # 材质检查：Acrylic 必须在 chrome 上真实生效（不是只写了个色值）
        MATERIAL = [
            ("#top-bar", "blur(30px)", "顶栏 Acrylic 模糊"),
            ("#send_form", "blur(30px)", "输入栏 Acrylic 模糊"),
            ("#top-bar", "saturate(1.25)", "Acrylic 饱和度 125%"),
        ]
        mat_results = []
        for sel, token, note in MATERIAL:
            got = page.evaluate(
                """([sel]) => {
                    const el = document.querySelector(sel);
                    if (!el) return null;
                    const cs = getComputedStyle(el);
                    return (cs.backdropFilter || cs.webkitBackdropFilter || '');
                }""",
                [sel],
            )
            mat_results.append((sel, token, note, got or ""))

        # 额外检查：消息是平面列表（无圆角、无卡片底色）
        extra = page.evaluate(
            """() => {
                const m = document.querySelector('#chat .mes');
                if (!m) return null;
                const cs = getComputedStyle(m);
                return {
                    radius: cs.borderTopLeftRadius,
                    bg: cs.backgroundColor,
                    border: cs.borderBottomWidth,
                    mesCount: document.querySelectorAll('#chat .mes').length,
                    tagged: document.querySelectorAll('[data-fl]').length,
                };
            }"""
        )

        browser.close()

    print(f"{'选择器':44s} {'属性':26s} {'期望':10s} {'实际':10s}")
    print("-" * 96)
    failed = 0
    for sel, prop, want, got, note in results:
        ok = got == want
        failed += 0 if ok else 1
        print(f"{sel[:43]:44s} {prop:26s} {want:10s} {str(got):10s} {'✓' if ok else '✗ ' + note}")

    if extra:
        print("\n结构检查：")
        print(f"  消息条数 {extra['mesCount']} / 已打标元素 {extra['tagged']}")
        print(f"  .mes 圆角 {extra['radius']}（应为 0px，Win10 不做气泡）")
        print(f"  .mes 底色 {extra['bg']}（应为透明，平面列表）")
        print(f"  .mes 下边框 {extra['border']}（应为 1px 分隔线）")
        if extra["radius"] != "0px" or extra["bg"] != "rgba(0, 0, 0, 0)":
            failed += 1
            print("  ✗ 消息仍是卡片样式")

    print("\n材质（Acrylic）检查：")
    for sel, token, note, got in mat_results:
        ok = token in got
        failed += 0 if ok else 1
        print(f"  {sel:20s} {note:22s} {'✓' if ok else '✗'}  ({got or '无 backdrop-filter'})")

    print(f"\n结论：{'全部通过' if failed == 0 else f'{failed} 项不符'}")
    sys.exit(0 if failed == 0 else 1)


if __name__ == "__main__":
    main()
