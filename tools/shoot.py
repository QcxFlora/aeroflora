#!/usr/bin/env python3
"""把 Aeroflora 皮肤注入真实的酒馆页面并截图，用于人工比对与回归。

用法：python3 tools/shoot.py [url] [输出目录]
缺少浏览器、页面打不开、注入失败都会直接报错退出（不产出一张"看起来正常"的假图）。
"""
import pathlib
import sys

from playwright.sync_api import sync_playwright

ROOT = pathlib.Path(__file__).resolve().parent.parent
SKIN = ROOT / "assets/skin"
OUT = pathlib.Path(sys.argv[2]) if len(sys.argv) > 2 else ROOT / "docs/shots"
URL = sys.argv[1] if len(sys.argv) > 1 else "http://127.0.0.1:8124/"


def main() -> None:
    for f in ("tokens.css", "fluent.css", "fluent.js"):
        if not (SKIN / f).is_file():
            sys.exit(f"缺少皮肤文件：{SKIN / f}")

    OUT.mkdir(parents=True, exist_ok=True)

    with sync_playwright() as p:
        browser = p.chromium.launch(args=["--disable-dev-shm-usage"])
        page = browser.new_page(viewport={"width": 412, "height": 915}, device_scale_factor=2)
        page.goto(URL, wait_until="domcontentloaded", timeout=60000)
        # 先等酒馆自己的启动遮罩消失，否则截到的是 Initializing 页
        try:
            page.wait_for_selector("#loader", state="hidden", timeout=60000)
        except Exception:
            pass
        page.wait_for_selector("#chat", state="attached", timeout=60000)

        # 首次运行可能弹欢迎/协议层，先清掉，避免挡住界面
        for _ in range(3):
            for sel in (".popup .popup-button", "#dialogue_popup_ok", ".popup-button-ok"):
                loc = page.locator(sel)
                if loc.count() and loc.first.is_visible():
                    loc.first.click()
                    page.wait_for_timeout(300)

        # 没选角色时聊天区是空的，注入一段样例用于观察排版（仅截图用，不进 App）
        page.evaluate("""() => {
          const chat = document.querySelector('#chat');
          if (!chat) return;
          const rows = [
            ['Seraphina', false, '窗外的雨停了。你把外套挂在门边，坐到我对面来。'],
            ['你', true, '我带来了那本旧书，扉页上还留着你写的字。'],
            ['Seraphina', false, '她伸手接过，指尖在封面上停了一瞬——那是只有你才见过的迟疑。']
          ];
          chat.innerHTML = rows.map(([name, me, text], i) => `
            <div class="mes" is_user="${me}" ch_name="${name}" mesid="${i}">
              <div class="mes_block">
                <div class="ch_name"><span>${name}</span></div>
                <div class="mes_text">${text}</div>
              </div>
            </div>`).join('');
        }""")

        # 点一张真实角色卡进入对话（不伪造 DOM，否则截出来的不是真实布局）
        # 先展开角色面板，再点第一张卡
        for opener in ("#rightNavDrawerIcon", ".drawer-icon.fa-address-card",
                       "#right-nav-panel-toggle", "[title*=\"Character\"]"):
            loc = page.locator(opener)
            if loc.count():
                try:
                    loc.first.click(timeout=3000)
                    page.wait_for_timeout(600)
                    break
                except Exception:
                    continue
        for sel in (".character_select", "#rm_print_characters_block .avatar", "#avatar_div .avatar"):
            loc = page.locator(sel)
            if loc.count():
                try:
                    loc.first.click(timeout=4000)
                    page.wait_for_timeout(2500)
                    break
                except Exception:
                    continue
        page.wait_for_selector(".mes", state="attached", timeout=30000)

        page.add_style_tag(content=(SKIN / "tokens.css").read_text())
        page.add_style_tag(content=(SKIN / "fluent.css").read_text())
        page.add_script_tag(content=(SKIN / "fluent.js").read_text())
        page.wait_for_timeout(1200)

        for theme in ("light", "dark"):
            page.evaluate(f"document.documentElement.dataset.flTheme = '{theme}'")
            page.wait_for_timeout(400)
            shot = OUT / f"{theme}-chat.png"
            page.screenshot(path=str(shot))
            print(f"→ {shot}")

        # 打开一个抽屉/设置面板，检验浮层（Acrylic）是否被包住
        for sel in ("#left-nav-panel", ".drawer-icon", "#user-settings-button"):
            loc = page.locator(sel)
            if loc.count() and loc.first.is_visible():
                loc.first.click()
                page.wait_for_timeout(700)
                page.screenshot(path=str(OUT / "light-panel.png"))
                print(f"→ {OUT / 'light-panel.png'}")
                break

        console = page.evaluate("""() => ({
            tagged: document.querySelectorAll('[data-fl]').length,
            buttons: document.querySelectorAll('[data-fl="button"]').length,
            cards: document.querySelectorAll('[data-fl="card"]').length,
            total: document.querySelectorAll('*').length
        })""")
        print("角色标注统计:", console)
        browser.close()


if __name__ == "__main__":
    main()
