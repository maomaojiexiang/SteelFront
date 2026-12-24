# T-34-85 names through the game's string tables: Traditional Chinese gets the Chinese text, every other language the English text
& {
$tx=@{}
$tx['ID_T3485_VNAME']=@('T-34-85','T-34-85')
$tx['ID_T3485_VNAME_UP']=@('T-34-85','T-34-85')
$tx['ID_T3485_VDESC']=@('蘇聯 T-34-85 中型戰車。傾斜裝甲、寬履帶與 85mm 主砲，比虎式輕快，裝甲較薄。','The Soviet T-34-85 medium tank. Sloped armor, wide tracks and an 85mm gun; quicker than the Tiger, with thinner armor.')
$tx['ID_T3485_PKG_88']=@('85mm 中型戰車','85mm Medium Tank')
$tx['ID_T3485_PKG_88_DESC']=@('配備 85mm ZiS-S-53 主砲與同軸 DT 機槍的中型戰車。','Medium tank with the 85mm ZiS-S-53 main gun and a coaxial DT machine gun.')
$tx['ID_T3485_PKG_88B']=@('85mm 中型戰車（預留）','85mm Medium Tank (Reserved)')
$tx['ID_T3485_PKG_88B_DESC']=@('與 85mm 中型戰車相同的配置，暫時佔位。','Same loadout as the 85mm Medium Tank. A placeholder for now.')
$tx['ID_T3485_ITEM_HE88']=@('85mm 高爆彈','85mm HE Shell')
$tx['ID_T3485_IDESC_HE88']=@('85mm 高爆彈，適合對付步兵與輕型目標。','85mm high-explosive shell for infantry and light targets.')
$tx['ID_T3485_ITEM_HULLMG']=@('車體機槍','Hull MG')
$tx['ID_T3485_IDESC_HULLMG']=@('裝在車體右前方球形槍座裡的 DT 機槍。','DT machine gun in the ball mount at the front right of the hull.')
$tx['ID_T3485_ITEM_AP88']=@('85mm 穿甲彈','85mm AP Shell')
$tx['ID_T3485_IDESC_AP88']=@('單發穿甲彈，只有選用時才會裝填。','A single armor-piercing shell, loaded only when selected.')
$tx['ID_T3485_ITEM_PERISCOPE']=@('戰壕潛望鏡','Trench Periscope')
$tx['ID_T3485_IDESC_PERISCOPE']=@('觀察員的潛望鏡，用來標定敵人，不能射擊。','The observer''s periscope, used to spot enemies. It cannot fire.')
foreach($s in $skins){$tx['ID_T3485_SKIN_'+$s.Dir]=@($s.Name,$s.En);$tx['ID_T3485_SKIN_DESC_'+$s.Dir]=@($s.Desc,$s.EnDesc)}
Set-GameStrings $tx
}
