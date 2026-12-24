# 钢铁前线 Steel Front · Battlefield 1 载具与行动模组

给《战地 1》离线版加入二战坦克的模组，这里是它的**构建源码**：独立新载具、自制受击模型和碰撞箱、多车合并、车辆数量限制、机器人用车。

作者：maomaojiexiang　·　模组下载：[Releases 页](https://github.com/maomaojiexiang/SteelFront/releases)

*Build source of Steel Front, a WWII tank and operation mod for the offline version of Battlefield 1 (Frostbite, Frosty Toolsuite). [English summary](#english-summary)*

![IS-2 受击模型](docs/images/hit-is2.png)

*IS-2 的受击模型：按真车外形重做，不同颜色是不同的受击部位，白线是外观模型的轮廓。*

## 模组内容

- **六辆坦克**：虎式 E、四号 J、四号 F1、T-34-85、T-34-57、IS-2，车体按 1:1 真实大小制作，已经合成一个模组
- **一场新行动**：捷尔诺波尔解围战 1944，在加利西亚地图上进行
- 原版所有带坦克的多人地图也能部署这些车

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

### 5. 让机器人部署新载具

一个 `dsound.dll`，让 BF1BOT v0.5.1 的机器人会部署这六辆车，对所有地图生效。机器人的选车表只有 6 格，所以装上后它们不再主动部署原版的那 6 种车，玩家不受影响。不改机器人的文件，删掉即恢复。代码在 `fw/bot-dll`。

### 6. 两个容易踩的坑

- **模型突然变成低精度**：关卡的模型预算 `MeshStreamingPoolSize` 用满后，排在后面的模型只剩最低一级。改 `Description` 里的那一份才有效，见 `fw/maps/Tarnopol/stages/meshpool.ps1`
- **Frosty 写 ebx 时会打乱某些类型的字段顺序**：用 Frosty 读回来看不出来，游戏里却会闪退。`fw/pack/Layout.cs` 会在写完后检查并重写

## 目录

| 位置 | 内容 |
|---|---|
| `fw/lib` | 构建框架和检查工具 |
| `fw/vehicles` | 每辆车的构建步骤 |
| `fw/pack` | 多车合并 |
| `fw/maps/Tarnopol` | 捷尔诺波尔行动 |
| `fw/bot-dll` | 机器人用车的 DLL 源码 |
| `tools` | 模型、贴图、受击和碰撞的转换工具 |

## 构建

**仓库里没有模型、贴图、声音和任何原版游戏文件**，只有源码不能直接打出完整模组。需要自备的文件见 [ASSETS.md](ASSETS.md)，每辆车的占位图在 [placeholders/](placeholders/)。六辆车的受击模型（.obj，可直接用 Blender 打开）在 [hitmodels/](hitmodels/)。

1. 准备《战地 1》、Frosty Toolsuite 和 Python 3.12
2. 复制 `config.example.cmd` 为 `config.cmd`，填上自己电脑的路径
3. 先运行 `config.cmd`，再运行构建脚本

## 使用提醒

- 仅供离线版使用，不要带进官方服务器
- 本模组提高了所有多人地图的模型加载上限，显存占用会比原版高，显存较小的电脑请适当降低画质。
- 旁白和军官语音由 AI 语音合成（TTS）生成
- **机器人的行为不归本模组管**：机器人来自离线版补丁 BF1BOT，它没有开源，所以开车、寻路、瞄准用的都是它原本的逻辑。本模组只让它能选用新坦克，机器人表现笨拙请不要在这里提 issue

遇到问题请提 issue，写清楚怎么重现；提交修改前请看 [CONTRIBUTING.md](CONTRIBUTING.md)。

## 鸣谢

- [bf1_bot-Optimize](https://github.com/moom1zzziii-glitch/bf1_bot-Optimize)：它公开的研究让我们弄清了机器人如何识别载具，机器人用车的思路由此而来。本项目没有使用它的代码。
- [Frosty Toolsuite](https://github.com/CadeEvs/FrostyToolsuite)：整个构建流程的基础。

## 许可证

源码采用 [GPL-3.0](LICENSE)，构建依赖同为 GPL-3.0 的 [Frosty Toolsuite](https://github.com/CadeEvs/FrostyToolsuite)，`fw/maps/Tarnopol/packer` 是在它 1.0.6.4 版的打包程序上修改的。

许可证只覆盖源码，不包括模组成品里的模型、贴图、声音和音乐。

这是非官方、非商业的爱好者作品，与 EA、DICE 无关。《战地 1》及相关商标和素材归其权利人所有。

## English summary

Steel Front adds WWII tanks and one new operation to the offline version of Battlefield 1. This repository holds the build source only: no models, textures, sounds or game files.

As of December 2026 we found no public Battlefield 1 project covering these:

1. **Custom vehicle hitboxes and collision**: rewrites the vehicle's Havok `hknp` physics resource (convex hulls, compressed meshes, compound shapes) without Havok's own tools. Existing open-source tools view collision or edit level collision; this one rebuilds it for vehicles. See [docs/collision.md](docs/collision.md) (Chinese).
2. **Standalone new vehicles**: added next to the stock tanks instead of replacing them, with an automatic check that stock assets are unchanged.
3. **Multi-vehicle merge**: combines separately built vehicles into one `.fbmod` and verifies the result byte by byte.
4. **Global vehicle cap**: counts living tanks across sectors, limits heavy tanks separately (4 Tigers for the attackers, 2 IS-2 for the defenders) and shows the real number left on the deploy screen.
5. **Bots deploy custom vehicles**: a `dsound.dll` for BF1BOT v0.5.1, active on every map. The bot table has six slots, so bots stop picking the six stock vehicles in it; players are not affected. Bot behaviour itself (driving, pathfinding, aiming) comes from BF1BOT, which is closed source and unchanged here, so please do not report it in this repository.
6. **Two pitfalls documented**: models stuck at the lowest LOD (`MeshStreamingPoolSize`), and Frosty shuffling ebx field order on write.

*Keywords: Battlefield 1 mod, BF1 custom vehicle, tank mod, vehicle hitbox, vehicle collision, Frostbite, Frosty Editor, Havok, hknp, fbmod, 战地1 模组, 战地1 载具, 自制坦克, 受击模型, 碰撞箱*
