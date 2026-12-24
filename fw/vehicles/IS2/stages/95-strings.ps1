# IS2 localized strings (Traditional Chinese -> zh-TW, fallback -> en-US)
& {
$tx=@{}
$tx['ID_IS2_VNAME']=@('IS-2 1944 型','IS-2 Model 1944')
$tx['ID_IS2_VNAME_UP']=@('IS-2 1944 型','IS-2 Model 1944')
$tx['ID_IS2_VDESC']=@('蘇聯 IS-2 1944 年型重型坦克，配備 122mm 分裝藥主砲、12.7mm DShK 機砲及爆發裝填。','Soviet IS-2 Model 1944 heavy breakthrough tank armed with a 122mm variable charge cannon, a roof-mounted 12.7mm DShK and rapid loading.')
$tx['ID_IS2_PKG_122']=@('重型突破支援型','Heavy Breakthrough')
$tx['ID_IS2_PKG_122_DESC']=@('主砲每 6 秒補一包發射藥，最多三包。','The main gun loads one charge every 6 seconds, up to three.')
$tx['ID_IS2_PKG_122B']=@('重型突破支援型（預留）','Heavy Breakthrough (Reserved)')
$tx['ID_IS2_PKG_122B_DESC']=@('與重型突破支援型相同配置，暫時佔位。','Identical loadout to the Heavy Breakthrough package; placeholder slot.')
$tx['ID_IS2_ITEM_HE122']=@('122mm D-25T 分裝砲','122mm D-25T Variable Charge')
$tx['ID_IS2_IDESC_HE122']=@('一包即可開火。藥量越多，初速、直擊傷害與爆炸威力越高。每次射擊耗盡全部發射藥。','Fire with one to three charges. More charges increase velocity, impact damage and blast power. Each shot consumes all loaded charges.')
$tx['ID_IS2_ITEM_DSHK']=@('12.7mm DShK 機砲','12.7mm DShK Autocannon')
$tx['ID_IS2_IDESC_DSHK']=@('車長塔上的 DShK，隨砲塔轉動，適合對付步兵、輕型載具與飛機。','Roof-mounted DShK that turns with the turret. Effective against infantry, light vehicles and aircraft.')
$tx['ID_IS2_ITEM_AP122']=@('爆發裝填','Rapid Loading')
$tx['ID_IS2_IDESC_AP122']=@('下一包發射藥裝好時，直接補滿三包。','When the next charge is loaded, the rack fills to three at once.')
$tx['ID_IS2_LOAD_0']=@('裝填中','LOADING')
$tx['ID_IS2_LOAD_0B']=@('裝填中 · 爆發待命','LOADING · RAPID LOADING')
$tx['ID_IS2_LOAD_1']=@('1 包 · 240 m/s','1 CHARGE · 240 m/s')
$tx['ID_IS2_LOAD_1B']=@('1 包 · 240 m/s · 爆發待命','1 CHARGE · 240 m/s · RAPID LOADING')
$tx['ID_IS2_LOAD_2']=@('2 包 · 355 m/s','2 CHARGES · 355 m/s')
$tx['ID_IS2_LOAD_2B']=@('2 包 · 355 m/s · 爆發待命','2 CHARGES · 355 m/s · RAPID LOADING')
$tx['ID_IS2_LOAD_3']=@('滿裝 · 480 m/s','FULL · 480 m/s')
$tx['ID_IS2_LOAD_3B']=@('滿裝 · 480 m/s · 爆發待命','FULL · 480 m/s · RAPID LOADING')
foreach($s in $skins){$tx['ID_IS2_SKIN_'+$s.Dir]=@($s.Name,$s.En);$tx['ID_IS2_SKIN_DESC_'+$s.Dir]=@($s.Desc,$s.EnDesc)}
Set-GameStrings $tx
}
