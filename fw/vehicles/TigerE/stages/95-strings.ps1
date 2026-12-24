# v0.72 names through the game's string tables: Traditional Chinese gets the Chinese text, every other language the English text
& {
$tx=@{}
$tx['ID_TIGERE_VNAME']=@('虎E','TIGER E')
$tx['ID_TIGERE_VNAME_UP']=@('虎E','Tiger E')
$tx['ID_TIGERE_VDESC']=@('德國六號戰車 E 型「虎式」。正面裝甲厚重，88mm 主砲能在遠距離擊毀敵方坦克，但車身笨重。','The German Panzer VI Ausf. E "Tiger". Thick frontal armor and an 88mm gun that kills tanks at long range, at the cost of a heavy hull.')
$tx['ID_TIGERE_PKG_88']=@('88mm 重型坦克','88mm Heavy Tank')
$tx['ID_TIGERE_PKG_88_DESC']=@('配備 88mm KwK 36 主砲與同軸機槍的重型坦克。','Heavy tank with the 88mm KwK 36 main gun and a coaxial machine gun.')
$tx['ID_TIGERE_PKG_88B']=@('88mm 重型坦克（預留）','88mm Heavy Tank (Reserved)')
$tx['ID_TIGERE_PKG_88B_DESC']=@('與 88mm 重型坦克相同的配置，暫時佔位，之後會換成虎式的改型。','Same loadout as the 88mm Heavy Tank. A placeholder for a later Tiger variant.')
$tx['ID_TIGERE_ITEM_HE88']=@('88mm 高爆彈','88mm HE Shell')
$tx['ID_TIGERE_IDESC_HE88']=@('88mm 高爆彈，適合對付步兵與輕型目標。','88mm high-explosive shell for infantry and light targets.')
$tx['ID_TIGERE_ITEM_HULLMG']=@('車體機槍','Hull MG')
$tx['ID_TIGERE_IDESC_HULLMG']=@('裝在車體右前方球形槍座裡的 MG34 機槍。','MG34 machine gun in the ball mount at the front right of the hull.')
$tx['ID_TIGERE_ITEM_AP88']=@('88mm 穿甲彈','88mm AP Shell')
$tx['ID_TIGERE_IDESC_AP88']=@('單發穿甲彈，只有選用時才會裝填。','A single armor-piercing shell, loaded only when selected.')
$tx['ID_TIGERE_ITEM_PERISCOPE']=@('戰壕潛望鏡','Trench Periscope')
$tx['ID_TIGERE_IDESC_PERISCOPE']=@('觀察員的潛望鏡，用來標定敵人，不能射擊。','The observer''s periscope, used to spot enemies. It cannot fire.')
foreach($s in $skins){$tx['ID_TIGERE_SKIN_'+$s.Dir]=@($s.Name,$s.En);$tx['ID_TIGERE_SKIN_DESC_'+$s.Dir]=@($s.Desc,$s.EnDesc)}
Set-GameStrings $tx
}
