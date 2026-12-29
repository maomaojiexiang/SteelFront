# Kugel localized strings (Traditional Chinese -> zh-TW, fallback -> en-US)
& {
$tx=@{}
$tx['ID_Kugel_VNAME']=@('球狀閃電','Kugelblitz')
$tx['ID_Kugel_VNAME_UP']=@('球狀閃電','Kugelblitz')
$tx['ID_Kugel_VDESC']=@('以四號戰車底盤改裝的德國防空車。球形砲塔配備兩門 30 mm MK 103 機砲，另有砲塔煙霧彈與車體 MG 34 機槍。裝甲單薄，請避開敵方戰車。','German anti-aircraft tank on the Panzer IV hull. Its ball turret carries two 30 mm MK 103 cannons, backed by smoke launchers and a hull MG 34. Thin armor: keep away from enemy tanks.')
$tx['ID_Kugel_PKG_J']=@('防空型','Anti-Aircraft')
$tx['ID_Kugel_PKG_J_DESC']=@('對付敵方飛機。兩門機砲交替射擊，砲彈接近飛機時會自動引爆。按 2 向車身四周拋射 S 雷，按 4 發射煙霧彈。','Suited to engaging aircraft. The two cannons fire in turn and their shells burst when close to a plane. Press 2 to launch S-mines around the hull, 4 for smoke.')
$tx['ID_Kugel_PKG_JB']=@('防空型（預留）','Anti-Aircraft (Reserved)')
$tx['ID_Kugel_PKG_JB_DESC']=@('與防空型相同配置，暫時佔位。','Identical loadout to the Anti-Aircraft package; placeholder slot.')
$tx['ID_Kugel_ITEM_MK103']=@('雙聯 30 mm MK 103','Twin 30 mm MK 103')
$tx['ID_Kugel_IDESC_MK103']=@('兩門 30 mm 機砲交替射擊，發射近炸引信砲彈。連續射擊約 5 秒會過熱，對裝甲目標效果很差。','Two 30 mm cannons firing in turn with proximity-fuzed shells. Overheats after about 5 seconds of continuous fire. Poor against armor.')
$tx['ID_Kugel_ITEM_SMINE']=@('高爆 S 雷','HE S-mines')
$tx['ID_Kugel_IDESC_SMINE']=@('按 2 向車身四周同時拋射八枚高爆 S 雷。冷卻時間 30 秒。','Press 2 to launch eight explosive grenades around the hull at once. Recharges in 30 seconds.')
$tx['ID_Kugel_ITEM_HULLMG']=@('車體 MG 34 機槍','Hull MG 34')
$tx['ID_Kugel_IDESC_HULLMG']=@('裝在車體前右方球形槍座內的 7.92mm MG 34 機槍，由副駕駛操縱。','7.92mm MG 34 machine gun in the front-right hull ball mount, operated by seat 2.')
foreach($s in $skins){$tx['ID_Kugel_SKIN_'+$s.Dir]=@($s.Name,$s.En);$tx['ID_Kugel_SKIN_DESC_'+$s.Dir]=@($s.Desc,$s.EnDesc)}
Set-GameStrings $tx
}
