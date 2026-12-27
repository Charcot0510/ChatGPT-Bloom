# ChatGPT Bloom

A native macOS launcher that draws a six-petal constellation before opening ChatGPT.

六颗星从屏幕各处出发，沿途吸收附近的星点。停在六瓣外缘后，它们向中心画出星链。星点合成实线，中央亮起，画面淡出，露出 ChatGPT 窗口。启动器会立即在后台启动 ChatGPT。如果它已在运行，启动器会在屏幕变黑后唤起窗口。整段约 9.6 秒。

![六颗星由外向内绘制六瓣图案](Preview.gif)

## 安装

需要 macOS、已安装的 ChatGPT 和带 Swift 编译器的 Xcode 或 Command Line Tools。首次安装开发工具可以运行 `xcode-select --install`。

```bash
git clone https://github.com/Charcot0510/ChatGPT-Bloom.git
cd ChatGPT-Bloom
bash Install.command
```

将个人应用程序目录里的 `ChatGPT Bloom.app` 拖入 Dock。点击 Bloom 播放动画，点击 ChatGPT 原图标可直接打开。动画覆盖鼠标所在的显示器，结尾会短暂全屏变白。

安装脚本在本机编译、临时签名并复制启动器到 `~/Applications`。ChatGPT.app 可位于 `/Applications` 或 `~/Applications`。如果本机有兼容的 ChatGPT 图标，构建脚本会在本地使用它。仓库不包含官方客户端或图标文件。

## 预览与调整

在项目根目录运行以下命令，仅播放动画。

```bash
bash build.sh
"build/ChatGPT Bloom.app/Contents/MacOS/Bloom" --preview
```

修改 [Launch.swift](Launch.swift) 顶部的 `playbackRate` 可以调速，数值越大播放越快。修改后重新运行 `bash Install.command`。生成 README 动图时，在项目根目录运行以下命令。

```bash
"build/ChatGPT Bloom.app/Contents/MacOS/Bloom" --gif
```

## 卸载

将 Bloom 从 Dock 移除，再把 `~/Applications/ChatGPT Bloom.app` 移到废纸篓。启动器不修改 ChatGPT 应用包，也不设置后台常驻服务。

This is an independent, unofficial project. It is not affiliated with or endorsed by OpenAI. ChatGPT and its logo belong to their respective owner.
