# IVJ localized strings (Traditional Chinese -> zh-TW, fallback -> en-US)
& {
$tx=@{}
$tx['ID_IVJ_VNAME']=@('四號戰車 J 型','Panzer IV Ausf. J')
$tx['ID_IVJ_VNAME_UP']=@('四號戰車 J 型','Panzer IV Ausf. J')
$tx['ID_IVJ_VDESC']=@('德國四號 J 型中型戰車，配備 75 mm KwK 40 L/48 主砲、同軸與車體 MG 34 機槍、砲塔煙霧彈及近防 S 雷。','German Panzer IV Ausf. J with a 75 mm KwK 40 L/48, coaxial and hull MG 34s, turret smoke launchers and S-mines.')
$tx['ID_IVJ_PKG_J']=@('長管反坦克殲擊型','Long-Barrel Anti-Tank')
$tx['ID_IVJ_PKG_J_DESC']=@('以長管穿甲砲對付裝甲目標。按 5 向車身四周拋射八枚高爆 S 雷，打擊近身步兵與載具。','Engage armor with the long-barreled KwK 40. Press 5 to launch eight S-mines around the hull against nearby infantry and vehicles.')
$tx['ID_IVJ_PKG_JB']=@('長管反坦克殲擊型（預留）','Long-Barrel Anti-Tank (Reserved)')
$tx['ID_IVJ_PKG_JB_DESC']=@('與長管反坦克殲擊型相同配置，暫時佔位。','Identical loadout to the Long-Barrel Anti-Tank package; placeholder slot.')
$tx['ID_IVJ_ITEM_HE88']=@('75mm KwK 40 穿甲彈','75mm KwK 40 AP')
$tx['ID_IVJ_IDESC_HE88']=@('長管 L/48 主砲發射的 PzGr.39 穿甲彈，初速高、彈道平直，對重裝甲目標具備高貫穿傷害。','High-velocity PzGr.39 armor-piercing shell from the L/48 long barrel with flat trajectory and high direct armor damage.')
$tx['ID_IVJ_ITEM_SMINE']=@('高爆 S 雷','HE S-mines')
$tx['ID_IVJ_IDESC_SMINE']=@('按 5 向車身四周同時拋射八枚高爆 S 雷。冷卻時間 30 秒。','Press 5 to launch eight explosive grenades around the hull at once. Recharges in 30 seconds.')
$tx['ID_IVJ_ITEM_HULLMG']=@('車體 MG 34 機槍','Hull MG 34')
$tx['ID_IVJ_IDESC_HULLMG']=@('裝在車體前右方球形槍座內的 7.92mm MG 34 機槍，由副駕駛操縱。','7.92mm MG 34 machine gun in the front-right hull ball mount, operated by seat 2.')
foreach($s in $skins){$tx['ID_IVJ_SKIN_'+$s.Dir]=@($s.Name,$s.En);$tx['ID_IVJ_SKIN_DESC_'+$s.Dir]=@($s.Desc,$s.EnDesc)}
Set-GameStrings $tx
}
