# 占位素材 / Placeholders

仓库里不带真正的模型、贴图和声音。这里的图片只是占位，下面写的是素材该放在哪里。

## 放在哪里

所有素材都放在项目根目录（环境变量 `STEEL_ROOT`，见 `config.example.cmd`）下，按车分文件夹：

```
STEEL_ROOT\
├─ IS2\  IVF1\  IVJ\  T3457\      每辆车一个文件夹，里面结构相同：
│   ├─ source\      原始模型（.glb）
│   ├─ converted\   转换后的模型、贴图、受击和碰撞文件（用 tools\ 里的 conv_*、hitcook_* 生成）
│   ├─ sound\       声音（.wav 转成 .chunk，附 meta.json）
│   ├─ ui\          装备栏、小地图图标
│   └─ Sight\       瞄准镜图
├─ TigerE\   T3485\       这两辆车先用自己打好的单车 .fbmod 作底
├─ Maus\converted\        鼠式的模型和受击文件
└─ Tarnopol\              地图：audio\（语音 .pcm）、poster-v10\（海报）、icons-v2\（图标）
```

每个文件的名字和原版大小见 [ASSETS.md](../ASSETS.md)。名字对上就能构建，内容换成你自己的即可。

| 占位图 | 对应 |
|---|---|
| `TigerE.png` | 虎式 E 型 |
| `IVJ.png` | 四号坦克 J 型 |
| `IVF1.png` | 四号坦克 F1 型 |
| `IS2.png` | IS-2 1944 型 |
| `T3485.png` | T-34-85 |
| `T3457.png` | T-34-57 |
| `Maus.png` | 鼠式 |
| `map-art.png` | 地图海报、载入图 |

The real models, textures and sounds are not in this repository. Put your own files under `STEEL_ROOT` in the layout above;
file names and sizes are listed in [ASSETS.md](../ASSETS.md).
