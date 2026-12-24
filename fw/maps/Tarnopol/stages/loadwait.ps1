# (0.8050) test: MP_Valley Breakthrough (operations) loading screen does not auto-exit when loading is done (stock: AutoExitWhenDoneLoading=True)
# so the loading movie + soldier monologue can play out. Conquest config untouched.
$ln='Xpack2/Levels/MP/MP_Valley/MP_Valley/Description';$le=$am.GetEbxEntry($ln);if(!$le){$le=@($am.EnumerateEbx()|?{$_.Name -like '*MP_Valley_Description'})[0]};if(!$le){throw "no $ln"};$ln=$le.Name;"loadwait: entry $ln $($le.Type)";$lx=$am.GetEbx($le);$k=0
foreach($o in $lx.Objects){if($o.GetType().Name -ne 'UILevelLoadData'){continue}
 foreach($c in $o.Configurations){if(@($c.GameModesList) -contains 'Breakthrough0'){$c.AutoExitWhenDoneLoading=$false;$k++;"loadwait: $($c.WidgetDataPath) modes $(@($c.GameModesList) -join ',') AutoExitWhenDoneLoading -> False, VideoCutoffTime $($c.VideoCutoffTime)"}}}
if($k -ne 1){throw "loadwait: changed $k configs, expected 1"};$am.ModifyEbx($ln,$lx)
# (0.8052) the level itself (MP_Valley LevelData) carries its own copy of the description; set it there too
$vn='Xpack2/Levels/MP/MP_Valley/MP_Valley';$vx=$am.GetEbx($vn);$k=0
foreach($o in $vx.Objects){if($o.GetType().Name -ne 'UILevelLoadData'){continue}
 foreach($c in $o.Configurations){if(@($c.GameModesList) -contains 'Breakthrough0'){$c.AutoExitWhenDoneLoading=$false;$k++}}}
if($k -lt 1){throw "loadwait: level copy changed $k"};$am.ModifyEbx($vn,$vx);"loadwait: level $vn $k config(s) AutoExitWhenDoneLoading -> False"
