# Aeroflora · 风花

> **非官方项目。** 与 SillyTavern 项目无隶属关系，也未获其背书。
> 上游：<https://github.com/SillyTavern/SillyTavern>（AGPL-3.0）

一个把 [SillyTavern（酒馆）](https://github.com/SillyTavern/SillyTavern) 装进 Android APK 的外壳，
界面按 Windows 11 / Fluent 2 的规范实现，并且**不更新 APK 也能换内核**。

*窗是玻璃的，花是活的。*

## 它解决什么

酒馆本身是 Node.js 服务端 + 网页前端，装它要 Node、要 npm、要命令行。这个外壳把这些收进 APK：

- 内置 Node 22 运行时（`libnode.so` + JNI，跑在独立进程）
- 内置一束酒馆内核（`assets/kernel/bouquet.zip`）
- 首次启动解压到 `core/<版本>/`，随后 `node server.js` 起在 `127.0.0.1`
- 界面用全屏 WebView 打开，外壳自身是 Compose + Fluent 令牌

## 两层，永不互相污染

| 层 | 位置 | 谁在动 |
|---|---|---|
| **Aero** | APK 本体：Compose、Fluent 令牌、Node 运行时、启动守护回滚 | 随版本更新，很少 |
| **flora** | `files/core/<版本>/`：酒馆源码 + 依赖 | 可整目录替换，随时 |
| 数据 | `files/data/`（`--dataRoot`） | 永不参与更新 |

升级只换 `core/` 目录；角色卡、聊天记录、预设、API 配置都在 `data/`，不受影响。

## 构建

本机是 aarch64 时**无法**本地打包（Google 的 aapt2 与 NDK clang 只有 x86_64），走 CI：

```bash
scripts/make-bouquet.sh      # 拉上游 tag + 装依赖 + 压成 assets/kernel/bouquet.zip
scripts/fetch-libnode.sh     # 取 libnode.so 与 libc++_shared.so 到 jniLibs
./gradlew :app:assembleRelease
```

推送 `main` 会自动跑 `.github/workflows/android.yml` 产出 arm64 APK。

签名密钥**不入库**，通过 `AEROFLORA_KEYSTORE` / `AEROFLORA_STORE_PASSWORD` /
`AEROFLORA_KEY_ALIAS` / `AEROFLORA_KEY_PASSWORD` 注入。换签名 = 用户必须卸载重装、数据全丢。

## 已知限制（不是待办，是现状）

- 只出 `arm64-v8a`。
- `nodejs-mobile` 没有 `child_process`/`cluster`：依赖子进程的功能（部分扩展安装、git 操作）不可用。
- WebView 的 `blob:` 下载不会被下载管理器接管，导出类操作暂不支持（P3 接 JS 桥）。
- 前端在**启动时**用 webpack 现编译，首次启动慢（实测约 12 秒，机型不同有差异）。
- Mica/Acrylic 在 Android 上没有合成器材质，按 WinUI「关闭透明效果」时的实色回退实现。

## 许可

外壳代码：AGPL-3.0（与上游一致，分发时须提供对应源码）。
SillyTavern 内核：AGPL-3.0，版权归其作者。
