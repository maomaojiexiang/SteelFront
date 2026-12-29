# ZSU37 localized strings (Traditional Chinese -> zh-TW, fallback -> en-US)
& {
$tx=@{}
$tx['ID_ZSU37_VNAME']=@('ZSU-37','ZSU-37')
$tx['ID_ZSU37_VNAME_UP']=@('ZSU-37','ZSU-37')
$tx['ID_ZSU37_VDESC']=@('以 SU-76M 底盤製造的蘇聯防空車，此型加裝了封閉式砲塔頂蓋。單門 37 mm 61-K 機砲射速慢，但單發威力大、射程較遠。裝甲單薄，請避開敵方戰車。','Soviet anti-aircraft vehicle on the SU-76M chassis, here with a closed turret roof. Its single 37 mm 61-K gun fires slowly but hits hard and reaches far. Thin armor: keep away from enemy tanks.')
$tx['ID_ZSU37_PKG_J']=@('防空型','Anti-Aircraft')
$tx['ID_ZSU37_PKG_J_DESC']=@('對付敵方飛機。砲彈接近飛機時會自動引爆，單發傷害高，請瞄準再開火。按 2 切換穿甲彈，按 3 快速修理，按 4 施放引擎煙霧。','Suited to engaging aircraft. Shells burst when close to a plane and hit hard, so make every shot count. Press 2 for armor-piercing rounds, 3 for a quick repair, 4 for engine smoke.')
$tx['ID_ZSU37_PKG_JB']=@('防空型（預留）','Anti-Aircraft (Reserved)')
$tx['ID_ZSU37_PKG_JB_DESC']=@('與防空型相同配置，暫時佔位。','Identical loadout to the Anti-Aircraft package; placeholder slot.')
$tx['ID_ZSU37_ITEM_AP']=@('37 mm 穿甲彈','37 mm AP')
$tx['ID_ZSU37_IDESC_AP']=@('5 發 37 mm 穿甲彈，用於臨時自衛。打完後需 30 秒重新裝填，裝填期間無法使用。攻擊戰車側面效果較佳。','Five 37 mm armor-piercing rounds for self-defense. Reloading takes 30 seconds, during which they cannot be fired. Best against the sides of tanks.')
$tx['ID_ZSU37_ITEM_M61K']=@('37 mm 61-K','37 mm 61-K')
$tx['ID_ZSU37_IDESC_M61K']=@('單管 37 mm 機砲，發射近炸引信砲彈。每分鐘 80 發，連續射擊約 8 發會過熱。','Single 37 mm gun with proximity-fuzed shells. 80 rounds per minute, overheats after about 8 rounds of continuous fire.')
foreach($s in $skins){$tx['ID_ZSU37_SKIN_'+$s.Dir]=@($s.Name,$s.En);$tx['ID_ZSU37_SKIN_DESC_'+$s.Dir]=@($s.Desc,$s.EnDesc)}
Set-GameStrings $tx
}
