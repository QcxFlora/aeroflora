# Aeroflora — 命名与标识（不可轻改）

## 名字

- 项目名 / 应用名：**Aeroflora**
- 中文名：**风花**（正式文档用），副标题「酒馆外壳」
- 一句话：*Aero 是不变的窗，flora 是常换的花。*
- 定位：SillyTavern（酒馆）的非官方 Android 外壳，Fluent 2 / WinUI 3 视觉

## 词义分工（这套分工决定了代码结构）

| 词 | 指代 | 可变性 |
|---|---|---|
| **Aero** | 外壳层：Kotlin + Compose、Node 运行时、启动/守护/回滚、Fluent 设计系统 | 几乎不变，随 APK 走 |
| **flora** | 内核层：SillyTavern 源码 + 依赖，位于 `core/<version>/` | 可随时整目录替换 |
| **bloom** | 控制台首页（服务状态、内核版本、日志入口） | 随外壳走 |

## 固定标识（发版后不能改）

- 仓库：`aeroflora`（或 `aeroflora/shell`）
- 包名 / applicationId：`dev.aeroflora.shell`
- 签名：密钥库生成后备份，永不重签
- 产物命名：`Aeroflora-<基线>.<流水线号>-arm64.apk`
- 稳定别名：`Aeroflora-latest-arm64.apk`
- 版本基线（VERSION 文件，三段式）：`0.1.0`；展示版本 = 基线 + 流水线号

## 合规

- 上游：SillyTavern / SillyTavern，AGPL-3.0
- 本项目分发时须随包提供对应源码与许可声明，应用内「关于」页给出入口
- README 首行注明：unofficial, not affiliated with the SillyTavern project

## 命名沿用的好处

更新通道的文案不必说「升级内核」：

- 换内核 = **换一束花**
- 回滚 = **插回旧花**
- 内核包 = **bouquet（花束）**
