# the T-34-57 mod is loaded after the tiger mod: no asset it adds may carry a name the tiger mod already adds
& {
$bm=@{};foreach($p in @($StdCfg.BaseMods)){$st=[IO.File]::OpenRead($p)
 try{$rd=[Frosty.Core.IO.FrostyModReader]::new($st);$null=$rd.ReadModDetails();foreach($x in $rd.ReadResources()){if($x.IsAdded -and "$($x.Type)" -in 'Ebx','Res'){$bm["$($x.Type)|$($x.Name)".ToLowerInvariant()]=1}}}finally{$st.Close()}}
$hit=@();$ne=0;$nr=0
foreach($e in @($am.EnumerateEbx('',$true))){if($e.IsAdded){$ne++;if($bm["ebx|$($e.Name)".ToLowerInvariant()]){$hit+=$e.Name}}}
foreach($e in @($am.EnumerateRes())){if($e.IsAdded){$nr++;if($bm["res|$($e.Name)".ToLowerInvariant()]){$hit+=$e.Name}}}
"unique names: base mod added $($bm.Count), T-34 added ebx $ne res $nr, same names $($hit.Count)";if($hit.Count){$hit|select -First 20;throw 'names shared with the tiger mod'}
if($bm.Count -lt 100){throw 'base mod list looks empty'}
}
