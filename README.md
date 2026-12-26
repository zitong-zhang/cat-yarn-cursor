<p align="center">
  <img src="Docs/icon.png" width="104" alt="毛球与猫图标">
</p>
<h1 align="center">毛球与猫 · YarnCat</h1>
<p align="center">移动鼠标，小猫追着毛球跑。停一会儿，它就趴在旁边睡着了。</p>

<p align="center">
  <a href="https://github.com/zitong-zhang/cat-yarn-cursor/releases/download/v1.0.0/YarnCat-1.0.0-universal.dmg"><strong>下载 Mac 安装包（DMG）</strong></a>
  &nbsp; · &nbsp;
  <a href="https://github.com/zitong-zhang/cat-yarn-cursor/releases/download/v1.0.0/YarnCat-1.0.0-universal.zip">下载 ZIP</a>
  &nbsp; · &nbsp;
  <a href="https://github.com/zitong-zhang/cat-yarn-cursor/releases/latest">版本说明与校验值</a>
</p>
<p align="center">macOS 13 及以上 · Apple Silicon 和 Intel 通用 · 本地签名，未经 Apple 公证</p>

<p align="center"><img src="Docs/demo.gif" width="680" alt="互动预览中，七只小猫依次演示追逐、拍球、翻滚、转圈冒爱心、喵喵气泡、扑球和睡觉"></p>

## 安装与首次打开

1. 双击 DMG，把 **YarnCat** 拖到右侧的「应用程序」。如果下载的是 ZIP，先解压，再把 `YarnCat.app` 拖入「应用程序」。
2. 从「应用程序」打开。这个版本带有本地 ad hoc 签名，没有 Developer ID 签名或 Apple 公证。若 macOS 拦截，请先确认下载来源和校验值。确认信任后，在「系统设置 → 隐私与安全性」找到本应用的「仍要打开」并确认。详见 [Apple 的首次打开说明](https://support.apple.com/zh-cn/102445)。请保留系统安全设置。
3. 第一次打开时，在小房间里移动鼠标、右击或滚动就能试动作。选好猫咪和毛球，**关掉设置窗口就会回到桌面**。以后点菜单栏的猫头即可重新设置。若菜单栏没有空间，可以点程序坞图标，或从「应用程序」再次打开。

## 桌面上的样子

<p align="center"><img src="Docs/desktop.png" width="292" alt="实机截图，金眼黑猫望向箭头尖端的黑色毛球"></p>

桌面只显示猫和毛球，两者都能穿透点击，不会抢走打字焦点。毛球的中心跟随实际点击点，猫咪稍晚追上。跨应用时保留系统箭头、文字插入光标和窗口缩放指针，快速移动时毛球可能短暂落后。设置里的小房间使用独立的毛球指针，顶部动图展示的是这个场景。

| 你做什么 | 猫咪做什么 |
| --- | --- |
| 移动鼠标 | 转头追逐，跑动时尾巴会摆动 |
| 左击、按住或拖动 | 伸出前爪扑球，按住时抱着毛球跑 |
| 右击或按住 Control 点按 | 先抬起带肉垫的爪子，再向毛球拍下去 |
| 滚动滚轮或双指滑动 | 顺着滚动方向蜷身翻滚，忽略触控板惯性余波 |
| 连续左右晃动 | 开心地转圈冒爱心，晃得更快会晕倒、冒星星 |
| 点击鼠标中键 | 眯起眼睛，冒出无声的「MEOW!」气泡 |
| 静止 | 约 2 秒坐下，约 4 秒趴下睡觉，移动后醒来 |

## 选一只猫，配一颗球

<p align="center">
  <img src="Docs/settings-light.png" width="335" alt="浅色设置，橘猫和晴空蓝毛球">
  &nbsp;
  <img src="Docs/settings-dark.png" width="335" alt="深色设置，三花和草莓红毛球">
</p>

- **猫咪**有小黑、雪球、橘子、蓝灰、奶牛、三花、暹罗。不同花色有各自的眼睛、脸部花纹、爪子和尾巴。
- **毛球**有黑芝麻、草莓红、蜜柑橙、蜂蜜黄、薄荷绿、晴空蓝、丁香紫。
- **随机搭配**可以同时换猫和球。共 49 种组合，另有迷你、标准、大号、特大四档。选择即时预览，退出后会保留。
- **互动彩蛋**可以关闭晃动和中键反应。所有动作都没有声音。开启 macOS「减弱动态效果」后，翻滚和旋转会减轻。
- **桌面显示**可以临时隐藏。右击菜单栏猫头也能快速显示、隐藏或退出。隐藏时停止绘制并移除鼠标监听。
- **登录时启动**默认关闭。先将应用放入「应用程序」再开启。若系统要求确认，请在系统设置的「登录项」中批准。卸载前可关闭这一项，退出后将应用移入废纸篓。

## 本地运行

应用使用 Swift、AppKit、Core Graphics 和 Core Animation。没有网络请求、广告、音频或外部运行时。只观察鼠标和滚轮事件，不监听键盘输入，不录屏，不保存鼠标轨迹。选项保存在本机。睡着后由系统循环播放呼吸动画。

## 从源码构建

在安装了 Xcode 或 Command Line Tools 的 Mac 上运行。发布版使用 Swift 6.2 工具链、Swift 5 语言模式构建。

```sh
./Scripts/test.sh
./Scripts/build.sh
open dist/YarnCat.app
```

默认构建双架构应用并用本地身份签名。若只需当前架构，可执行 `ARCHS="$(uname -m)" ./Scripts/build.sh`。构建脚本支持通过 `IDENTITY` 指定签名身份，公证需另行处理。

发布打包需要一台支持 dmgbuild 2 的 Mac 和 Python 3.11+，仅构建阶段使用。先完成默认双架构构建，再运行以下命令。

```sh
python3 -m venv .build/pack-tools
.build/pack-tools/bin/python -m pip install 'dmgbuild==2.0.0'
./Scripts/package.sh
./Scripts/verify.sh
```

验证脚本检查校验值、挂载 DMG、解压 ZIP、核对跳转到「应用程序」的链接，比较复制前后的文件并验证两种架构的签名。生成演示动图可运行 `./Scripts/demo.sh`，需安装 ffmpeg。

### 实测范围

在 Apple M4 上原生启动 arm64，并通过 Rosetta 启动 x86_64。检查了实际窗口的点击穿透、动作切换、配色保存、隐藏与退出。独立 Intel Mac、多台实体显示器和重新登录后的自动启动尚未实测。
