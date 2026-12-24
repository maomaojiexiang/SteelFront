# 标准化构建（v0.77 起）

```
build\
  Run.ps1 -Car TigerE -Ver 0.77     一次完整构建：先把 build\ 冻结复制到 builds\TigerE-v0.77\，再从副本构建+打包
  Build.ps1 / Pack.ps1               通用，不含任何车的名字
  Launch.ps1 -Ver 0.77               启动该版本的包
  lib\Bootstrap.ps1                 Frosty SDK / BF1 配置 / 资源管理器 / 插件
  lib\Common.ps1                    New-Ref Copy-Ebx Add-NewAsset Get-Hash32
  lib\Localization.ps1              Set-GameStrings：一张表写进全部 14 种语言（繁中用第 1 列，其余用第 2 列）
  lib\Audit.ps1 + audit_additive.py  每次构建后自动审计：原版资产只许“追加”，改了原值就停下不打包；
                                     报告写到 <车>\audit\v<版本>-shared-assets.md（与其他 mod 冲突时查这个）
  lib\Check-Bundle.py               打包后检查 bundle（数值来自每车的 check.json）
  vehicles\TigerE\vehicle.ps1       这辆车的名字、母车、bundle、包名前缀、步骤顺序
  vehicles\TigerE\check.json        打包检查的期望值
  vehicles\TigerE\stages\NN-*.ps1   虎式的各个步骤（v0.76 原样搬过来）
```

新车（如 T-34）：复制 `vehicles\TigerE` 为 `vehicles\T34`，改 vehicle.ps1 / check.json，
按需改写各步骤；lib 和 Build/Pack/Run/Launch 不用动。
加步骤：把文件放进 stages\，在 vehicle.ps1 的 Stages 里按顺序登记即可（Build.ps1 按这个列表依次执行）。
每个版本运行时自动冻结一份脚本到 `builds\<车>-v<版本>\`，旧版本随时可查、可回滚。
