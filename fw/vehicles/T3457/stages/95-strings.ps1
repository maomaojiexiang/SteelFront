# T-34-57 names through the game's string tables: Traditional Chinese gets the Chinese text, every other language the English text
& {
$tx=@{}
$tx['ID_T3457_VNAME']=@('T-34-57','T-34-57')
$tx['ID_T3457_VNAME_UP']=@('T-34-57','T-34-57')
$tx['ID_T3457_VDESC']=@('蘇聯 T-34-57 高機動反坦克載具。以 57mm ZiS-4 長身管穿甲主砲為核心，搭配同軸 DT 機槍、車體引擎煙霧，並能直接投擲集束與輕型反坦克手雷。','The Soviet T-34-57 high-mobility anti-tank vehicle. Built around the long 57mm ZiS-4 armor-piercing main gun, with a coaxial DT machine gun, hull engine smoke, and direct throws of bundle and light anti-tank grenades.')
$tx['ID_T3457_PKG_57']=@('高機動反坦克載具','High-Mobility Anti-Tank Vehicle')
$tx['ID_T3457_PKG_57_DESC']=@('配備 57mm ZiS-4 穿甲主砲與同軸 DT 機槍的高機動反坦克載具。','High-mobility anti-tank vehicle with the long 57mm ZiS-4 armor-piercing main gun and a coaxial DT machine gun.')
$tx['ID_T3457_PKG_57B']=@('高機動反坦克載具（預留）','High-Mobility Anti-Tank Vehicle (Reserved)')
$tx['ID_T3457_PKG_57B_DESC']=@('與高機動反坦克載具相同的配置，暫時佔位。','The same loadout as the High-Mobility Anti-Tank Vehicle. A placeholder for now.')
$tx['ID_T3457_ITEM_HE57']=@('57mm 穿甲彈','57mm AP Shell')
$tx['ID_T3457_IDESC_HE57']=@('57mm ZiS-4 主砲使用的穿甲彈，4 發待發彈倉，待發射擊間隔 1 秒，每 3 秒補充一發。','Armor-piercing shell for the 57mm ZiS-4 main gun; 4-round ready rack, 1s fire interval, 3s reload per round.')
$tx['ID_T3457_ITEM_HULLMG']=@('車體機槍','Hull MG')
$tx['ID_T3457_IDESC_HULLMG']=@('裝在車體右前方球形槍座裡的 DT 機槍。','DT machine gun in the ball mount at the front right of the hull.')
$tx['ID_T3457_ITEM_AP57']=@('集束／輕型反坦克手雷','Bundle / Light AT Grenade')
$tx['ID_T3457_IDESC_AP57']=@('按 5 直接投擲：先丟出 1 枚集束反坦克手雷，隨後丟出 1 枚輕型反坦克手雷，冷卻 10 秒。','Press 5 to throw directly: one bundle anti-tank grenade followed by one light anti-tank grenade. 10 second cooldown.')
$tx['ID_T3457_ITEM_PERISCOPE']=@('戰壕潛望鏡','Trench Periscope')
$tx['ID_T3457_IDESC_PERISCOPE']=@('觀察員的潛望鏡，用來標定敵人，不能射擊。','The observer''s periscope, used to spot enemies. It cannot fire.')
foreach($s in $skins){$tx['ID_T3457_SKIN_'+$s.Dir]=@($s.Name,$s.En);$tx['ID_T3457_SKIN_DESC_'+$s.Dir]=@($s.Desc,$s.EnDesc)}
Set-GameStrings $tx
}
