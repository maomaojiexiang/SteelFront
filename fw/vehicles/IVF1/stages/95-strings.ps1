# IVF1 localized strings (Traditional Chinese -> zh-TW, fallback -> en-US)
& {
$tx=@{}
$tx['ID_IVF1_VNAME']=@('四號戰車 F1 型','Panzer IV Ausf. F1')
$tx['ID_IVF1_VNAME_UP']=@('四號戰車 F1 型','Panzer IV Ausf. F1')
$tx['ID_IVF1_VDESC']=@('德國四號 F1 型短管步兵支援戰車。主砲為 75mm KwK 37 L/24 短管高爆榴彈砲，搭配雙重機槍火網、快速修理、近距補給箱，以及車頂砲塔探照燈（可致盲並標記敵人）。','German Panzer IV Ausf. F1 close-support tank armed with a 75mm KwK 37 L/24 HE howitzer, dual Heavy MGs, Quick Repair, Supplies, and cupola Searchlight.')
$tx['ID_IVF1_PKG_F1']=@('短管反步兵支援型','Short-Barrel Infantry Support')
$tx['ID_IVF1_PKG_F1_DESC']=@('75mm KwK 37 高爆榴彈（6 發待發）、同軸與車體重機槍、快速修理、補給箱，按 5 開啟探照燈致盲並標記敵人。','75mm KwK 37 HE (6-round magazine), Coax & Hull Heavy MGs, Quick Repair, Supplies, and Key 5 Searchlight for blinding & spotting.')
$tx['ID_IVF1_PKG_F1B']=@('短管反步兵支援型（預留）','Short-Barrel Infantry Support (Reserved)')
$tx['ID_IVF1_PKG_F1B_DESC']=@('與短管反步兵支援型相同配置，暫時佔位。','Identical loadout to the Short-Barrel Infantry Support package; placeholder slot.')
$tx['ID_IVF1_ITEM_HE88']=@('75mm KwK 37 高爆榴彈','75mm KwK 37 HE')
$tx['ID_IVF1_IDESC_HE88']=@('6 發待發、1 秒連射、4 秒單發補充；大曲率榴彈砲彈道，具備 150 破片傷害（3m/7m）與穩定對裝甲直擊傷害。','6-round ready rack, 1 s burst, 4 s replenish; arched howitzer ballistics with 150 blast damage (3m/7m) and Tiger-grade direct armor damage.')
$tx['ID_IVF1_ITEM_COAXHMG']=@('同軸 7.92mm 重機槍','Coaxial Heavy MG')
$tx['ID_IVF1_IDESC_COAXHMG']=@('高殺傷重型同軸機槍（聖沙蒙重機槍彈道與傷害數據），適合壓制步兵與輕裝目標。','High-damage coaxial heavy machine gun tuned to St. Chamond HMG ballistics.')
$tx['ID_IVF1_ITEM_SPOTLIGHT']=@('砲塔探照燈','Cupola Searchlight')
$tx['ID_IVF1_IDESC_SPOTLIGHT']=@('車頂指揮塔探照燈，開啟時可發出強光致盲正面敵人並大範圍自動標記目標。','Cupola-mounted searchlight that emits a blinding glare cone and actively spots enemy targets.')
$tx['ID_IVF1_ITEM_HULLMG']=@('車體 7.92mm 重機槍','Hull Heavy MG')
$tx['ID_IVF1_IDESC_HULLMG']=@('裝在車體前右方球形槍座內的重機槍，由副駕駛操縱，採用聖沙蒙重機槍數據。','Front-right hull ball-mount heavy machine gun operated by seat 2 (St. Chamond HMG stats).')
foreach($s in $skins){$tx['ID_IVF1_SKIN_'+$s.Dir]=@($s.Name,$s.En);$tx['ID_IVF1_SKIN_DESC_'+$s.Dir]=@($s.Desc,$s.EnDesc)}
Set-GameStrings $tx
}
