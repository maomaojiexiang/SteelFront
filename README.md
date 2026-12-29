# 钢铁前线 Steel Front · Battlefield 1 载具与行动模组

给《战地 1》离线版加入二战坦克、飞机和防空车的模组，这里是它的**构建源码**：独立新载具、自制受击模型和碰撞箱、多车合并、车辆数量限制、鼠标飞行、机器人用车。

作者：maomaojiexiang　·　模组下载：[Releases 页](https://github.com/maomaojiexiang/SteelFront/releases)

*Build source of Steel Front, a WWII vehicle and operation mod for the offline version of Battlefield 1 (Frostbite, Frosty Toolsuite). [English summary](#english-summary)*

![IS-2 受击模型](docs/images/hit-is2.png)

*IS-2 的受击模型：按真车外形重做，不同颜色是不同的受击部位，白线是外观模型的轮廓。*

## 模组内容

- **六辆坦克**：虎式 E、四号 J、四号 F1、T-34-85、T-34-57、IS-2，车体按 1:1 真实大小制作
- **四架攻击机**：Ju 87 G-2、Ju 87 D-5、伊尔-2（火箭弹）、伊尔-2（NS-37），用鼠标圆圈控制方向
- **两辆防空车**：球状闪电、ZSU-37
- **一场新行动**：捷尔诺波尔解围战 1944，在加利西亚地图上进行
- 原版有坦克、攻击机的多人地图也能部署这些载具，全部合成一个模组

## 技术亮点

截至 2026 年 12 月，我们没有搜到公开做过下面这些的《战地 1》开源项目。如果有遗漏，欢迎提 issue 补充。

### 1. 重做载具的受击模型和碰撞箱

已有的开源工具能查看碰撞，也能修改地图上的碰撞体。这里做的是**载具**：直接解析并改写车辆的 Havok 物理文件（`hknp`），不需要 Havok 官方工具。

- **受击模型**：按真车外形重做，分成正面、侧面、尾部、炮塔、履带、裙板、防护网等部位
- **碰撞箱**：车体、炮塔、履带的外壳按新车尺寸重做，斜装甲是真的斜面
- **核对图**：跟外观模型对比，画出漏打和空撞的位置

做法、限制和踩过的坑见 [受击模型与碰撞箱](docs/collision.md)，代码在 `tools/hkscale.py`、`tools/hkmap*.py`、`tools/hitcook*.py` 和 `fw/pack/hitsheet.py`。

### 2. 独立的新载具，不顶替原版

新车有自己的模型、武器、座位、部署图标和统计，跟原版坦克同时存在。只追加、不改原值，构建时自动检查原版资产有没有被改动。代码在 `fw/lib`、`fw/vehicles`。

### 3. 多辆车合成一个模组

分开做的车会改到同一批共用表格，直接叠加会互相覆盖。`fw/pack` 逐项合并，再读回成品，跟每辆车的原文件逐字节比对。

### 4. 全场车辆上限和实时剩余数

跨战区统计场上的坦克，部署界面显示真实剩余数。重坦按场上真实数量单独限量：进攻方虎式最多 4 辆，防守方 IS-2 最多 2 辆。代码在 `fw/maps/Tarnopol/stages` 的 `livecount.ps1`、`spawncap.ps1`、`heavycap.ps1`。

### 5. 鼠标飞行

飞机跟着鼠标圆圈飞，A/D 翻滚，按住中键自由环视。全部用游戏自带的逻辑节点搭成，不需要外挂程序。思路和部分数值借鉴了开源项目 [MouseFlight](https://github.com/brihernandez/MouseFlight)。代码在每架飞机的 `stages/35-fly.ps1`。

### 6. 炮塔慢慢追上鼠标

原版的限速方式是限制瞄准本身，镜头会被拖慢。这里让镜头保持灵活，炮塔按自己的转速追，圆圈标出炮管实际指向，炮弹也从炮管方向射出。代码在 `updates/1.1.0/06-turret-speed`、`07-turret-is2-maus`。

### 7. 让机器人部署新载具

一个 `dsound.dll`，做两件事，代码在 `fw/bot-dll`：

- **提高声音内存上限**：载具多了以后原版的上限不够用，会丢图标和音效，所以每个玩家都要装。它只改模组文件夹里的设置副本，不碰原版文件
- **机器人用车**：自动识别 BF1BOT v0.4 和 v0.5.1，让机器人部署六辆坦克和四架飞机，对所有地图生效。机器人的选车表格数有限，所以它们不再主动部署原来那几种车，玩家不受影响。不改机器人的文件，删掉即恢复

### 8. 几个容易踩的坑

- **模型突然变成低精度**：关卡的模型预算 `MeshStreamingPoolSize` 用满后，排在后面的模型只剩最低一级。改 `Description` 里的那一份才有效，见 `fw/maps/Tarnopol/stages/meshpool.ps1`
- **Frosty 写 ebx 时会打乱某些类型的字段顺序**：用 Frosty 读回来看不出来，游戏里却会闪退。`fw/pack/Layout.cs` 会在写完后检查并重写
- **没有 bundle 列表的条目，名字必须全小写**：否则 Frosty 打包时会静默跳过，不报错也不生效。`Merge110/aud.py` 会查出漏掉的条目

## 目录

| 位置 | 内容 |
|---|---|
| `fw/lib` | 构建框架和检查工具 |
| `fw/vehicles` | 每辆车的构建步骤 |
| `fw/pack` | 多车合并，`newc` 是飞机和防空车的合并 |
| `fw/maps/Tarnopol` | 捷尔诺波尔行动 |
| `fw/bot-dll` | `dsound.dll` 源码：声音内存上限、机器人用车 |
| `updates/1.1.0` | 从 1.0.1 到 1.1.0 的坦克改动，按编号顺序执行 |
| `Merge110` | 坦克、飞机和防空车合成 1.1.0，以及之后的修正 |
| `tools` | 模型、贴图、受击和碰撞的转换工具 |

## 构建

**仓库里没有模型、贴图、声音和任何原版游戏文件**，只有源码不能直接打出完整模组。`updates` 和 `Merge110` 是在上一版成品上逐步修改的脚本，保留了开发时的样子，路径和版本号要按自己的情况改。需要自备的文件见 [ASSETS.md](ASSETS.md)，每辆车的占位图在 [placeholders/](placeholders/)。六辆车的受击模型（.obj，可直接用 Blender 打开）在 [hitmodels/](hitmodels/)。

1. 准备《战地 1》、Frosty Toolsuite 和 Python 3.12
2. 复制 `config.example.cmd` 为 `config.cmd`，填上自己电脑的路径
3. 先运行 `config.cmd`，再运行构建脚本

## 使用提醒

- 仅供离线版使用，不要带进官方服务器
- 本模组提高了模型和声音的内存上限，显存和内存占用会比原版高，显存较小的电脑请适当降低画质。
- 旁白和军官语音由 AI 语音合成（TTS）生成
- **机器人的行为不归本模组管**：机器人来自离线版补丁 BF1BOT，它没有开源，所以开车、飞行、寻路、瞄准用的都是它原本的逻辑。本模组只让它能选用新载具，机器人表现笨拙请不要在这里提 issue

遇到问题请提 issue，写清楚怎么重现；提交修改前请看 [CONTRIBUTING.md](CONTRIBUTING.md)。

## 鸣谢

- [MouseFlight](https://github.com/brihernandez/MouseFlight)（作者 Brian Hernandez，MIT 许可）：战雷式鼠标飞行的开源项目。我们的鼠标飞行借鉴了它的思路和部分数值，并在《战地 1》里重新实现。
- [bf1_bot-Optimize](https://github.com/moom1zzziii-glitch/bf1_bot-Optimize)：它公开的研究让我们弄清了机器人如何识别载具，机器人用车的思路由此而来。本项目没有使用它的代码。
- [Frosty Toolsuite](https://github.com/CadeEvs/FrostyToolsuite)：整个构建流程的基础。

## 许可证

源码采用 [GPL-3.0](LICENSE)，构建依赖同为 GPL-3.0 的 [Frosty Toolsuite](https://github.com/CadeEvs/FrostyToolsuite)，`fw/maps/Tarnopol/packer` 是在它 1.0.6.4 版的打包程序上修改的。

许可证只覆盖源码，不包括模组成品里的模型、贴图、声音和音乐。

这是非官方、非商业的爱好者作品，与 EA、DICE 无关。《战地 1》及相关商标和素材归其权利人所有。

## English summary

Steel Front adds WWII tanks, attack aircraft, anti-air vehicles and one new operation to the offline version of Battlefield 1. This repository holds the build source only: no models, textures, sounds or game files.

As of December 2026 we found no public Battlefield 1 project covering these:

1. **Custom vehicle hitboxes and collision**: rewrites the vehicle's Havok `hknp` physics resource (convex hulls, compressed meshes, compound shapes) without Havok's own tools. Existing open-source tools view collision or edit level collision; this one rebuilds it for vehicles. See [docs/collision.md](docs/collision.md) (Chinese).
2. **Standalone new vehicles**: added next to the stock tanks instead of replacing them, with an automatic check that stock assets are unchanged.
3. **Multi-vehicle merge**: combines separately built vehicles into one `.fbmod` and verifies the result byte by byte.
4. **Global vehicle cap**: counts living tanks across sectors, limits heavy tanks separately (4 Tigers for the attackers, 2 IS-2 for the defenders) and shows the real number left on the deploy screen.
5. **Mouse flight**: the plane follows a circle moved with the mouse, built only from the game's own logic nodes. Ideas and some values come from [MouseFlight](https://github.com/brihernandez/MouseFlight) by Brian Hernandez (MIT License).
6. **Turrets that follow the aim at their own speed**: the camera stays free, a circle shows where the gun points, and shells leave along the barrel.
7. **`dsound.dll`**: raises the sound memory limit in the mod folder (needed by every player, otherwise icons and sounds go missing) and lets BF1BOT v0.4 and v0.5.1 deploy the six tanks and four aircraft. Bot behaviour itself comes from BF1BOT, which is closed source and unchanged here, so please do not report it in this repository.
8. **Pitfalls documented**: models stuck at the lowest LOD (`MeshStreamingPoolSize`), Frosty shuffling ebx field order on write, and Frosty silently skipping entries without a bundle list when their name is not all lower case.

`updates/1.1.0` and `Merge110` are step-by-step patches on the previous release, kept as they were during development; paths and version numbers need adjusting.

*Keywords: Battlefield 1 mod, BF1 custom vehicle, tank mod, aircraft mod, mouse flight, vehicle hitbox, vehicle collision, Frostbite, Frosty Editor, Havok, hknp, fbmod, 战地1 模组, 战地1 载具, 自制坦克, 受击模型, 碰撞箱*
