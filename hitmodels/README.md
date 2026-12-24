# 受击模型 / Hit models

六辆车的受击模型，导出自正式版载具包，普通 `.obj` 格式，Blender 等软件可以直接打开。
单位是米，Y 轴朝上，车头朝 +Z。每个受击部位是一个组，组名里的编号就是构建脚本里的部位编号。

| 组名 | 部位 |
|---|---|
| `part37_front` | 车体正面 |
| `part38_side` | 车体侧面 |
| `part39_engine` | 发动机区 |
| `part55_rear` | 尾板 |
| `part29_turret`、`part31_turret_extra` | 炮塔 |
| `part57_track_left`、`part58_track_right` | 左右履带 |
| `part00_barrel` | 炮管 |
| 其他编号 | 附加装甲、观察口、机枪、裙板、防护网等，具体含义见各车 `fw/vehicles/<车>/stages/` |

这里只有我们自己做的受击形状，不含外观模型和原版游戏文件。生成方法见 `tools/hitcook_*.py`、`tools/hkmap_*.py`。

Hit models of the six tanks, exported from the release vehicle pack as plain `.obj` (metres, Y up, front towards +Z).
Each damage part is one group; the number matches the part number in the build scripts.
Only our own hit shapes are included, no visual models and no original game files.
