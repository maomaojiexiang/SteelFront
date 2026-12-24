
# German 40 s (1200 frames), Soviet 45 s (1350 frames); the movie data chunk is replaced and ChunkSize updated, bundles filled like the subtitle chunks
foreach($s in 'Attacker','Defender'){$movie=$mvd+$s+'_01';$mv=$am.GetEbx($movie);if(!$mv){throw "movie $movie"};$ro=$mv.RootObject
 $b=[IO.File]::ReadAllBytes("$aud\Valley_$s.vp6");if([Text.Encoding]::ASCII.GetString($b,0,4) -ne 'MVhd'){throw "not EA VP6: $s"}
 if(-not $am.ModifyChunk($ro.ChunkGuid,$b)){throw "movie chunk $movie"}
 $c=$am.GetChunkEntry($ro.ChunkGuid);if($null -eq $c.Bundles){$c.Bundles=[Collections.Generic.List[int]]::new()};if($null -eq $c.AddedBundles){$c.AddedBundles=[Collections.Generic.List[int]]::new()}
 if($c.Bundles.Count -eq 0){foreach($bid in $am.GetEbxEntry($movie).Bundles){if(-not $c.AddedBundles.Contains($bid)){$c.AddedBundles.Add($bid)}}}
 $c.LogicalOffset=0;$c.LogicalSize=[uint32]$b.Length;if($c.ModifiedEntry){try{$c.ModifiedEntry.LogicalSize=[uint32]$b.Length}catch{}}
 $ro.ChunkSize=[uint32]$b.Length;$am.ModifyEbx($movie,$mv)
 "movie: $($movie.Split('/')[-1]) <- Valley_$s.vp6 ($([math]::Round($b.Length/1MB,1)) MB, stock bundles $($c.Bundles.Count), added $($c.AddedBundles.Count))"}
