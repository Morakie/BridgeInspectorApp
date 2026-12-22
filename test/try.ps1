$ErrorActionPreference = 'Continue'
$out = "$env:RUNNER_TEMP\out"; New-Item -ItemType Directory -Force $out | Out-Null
$log = "$out\result.txt"; "commit $env:GITHUB_SHA" | Set-Content $log
$script:bad = 0
function Check($name, $ok, $more = '') { if (-not $ok) { $script:bad++ }; "$(if($ok){'PASS'}else{'FAIL'})  $name  $more" | Tee-Object -Append $log }
function Shot($n) { Add-Type -AssemblyName System.Windows.Forms, System.Drawing; $b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds; $i=New-Object Drawing.Bitmap $b.Width,$b.Height; [Drawing.Graphics]::FromImage($i).CopyFromScreen(0,0,0,0,$i.Size); $i.Save("$out\$n.png") }
function Api($p, $body) { if ($body) { Invoke-RestMethod "http://127.0.0.1:8766$p" -Method Post -ContentType 'application/json' -Body $body -TimeoutSec 60 } else { Invoke-RestMethod "http://127.0.0.1:8766$p" -TimeoutSec 60 } }
function WaitApp { for ($i=0; $i -lt 60; $i++) { try { return Api '/api/config' } catch { Start-Sleep 1 } }; $null }

# this branch's own update page, so a beta isn't "updated" back to the released version
$env:BRIDGE_UPDATE_URL = "https://raw.githubusercontent.com/$env:GITHUB_REPOSITORY/$env:GITHUB_REF_NAME/update"
# hide the test machine's own Python and Git: inspectors have neither
$env:PATH = "$env:SystemRoot\system32;$env:SystemRoot;$env:SystemRoot\System32\WindowsPowerShell\v1.0"
# a made-up HomeGauge in an odd place, known only from HomeGauge's own registry entry
$hg = 'C:\Jobs and More\HomeGauge'; New-Item -ItemType Directory -Force "$hg\Reports","$hg\Templates\Residential" | Out-Null
Copy-Item test\sample.ht5 "$hg\Templates\Residential\Sample Template.ht5"
New-Item -ItemType Directory -Force "$hg\Reports\20261221-Sample-1" | Out-Null; Copy-Item test\sample.hr5 "$hg\Reports\20261221-Sample-1\report.hr5"
New-Item -Force 'HKCU:\Software\SHGI Corp\HomeGauge 5\Settings' | Out-Null; Set-ItemProperty 'HKCU:\Software\SHGI Corp\HomeGauge 5\Settings' PATH $hg

# download mark on the zip, then unzip like Explorer does (every file gets the mark)
Set-Content BridgeInspectorAssistant.zip -Stream Zone.Identifier -Value "[ZoneTransfer]`r`nZoneId=3"
Expand-Archive BridgeInspectorAssistant.zip "$env:RUNNER_TEMP\dl"
$dl = "$env:RUNNER_TEMP\dl\Bridge Inspector Assistant"
Get-ChildItem $dl -Recurse -File | ForEach-Object { Set-Content -LiteralPath $_.FullName -Stream Zone.Identifier -Value "[ZoneTransfer]`r`nZoneId=3" }
$t = Get-Date; cmd /c "`"$dl\Install.bat`" --quiet --no-start" 2>&1 | Tee-Object -Append $log
Check 'Install finishes' ($LASTEXITCODE -eq 0) "$([int]((Get-Date)-$t).TotalSeconds)s"
$home_ = "$env:LOCALAPPDATA\Bridge Inspector Assistant"
$marked = Get-ChildItem $home_ -Recurse -File | Where-Object { Get-Item -LiteralPath $_.FullName -Stream Zone.Identifier -ErrorAction SilentlyContinue }
Check 'Installed files are not marked as downloaded' (-not $marked)
$lnk = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Bridge Inspector Assistant.lnk'
Check 'Desktop icon' (Test-Path $lnk)
Remove-Item -Recurse -Force $dl
Start-Process $lnk; $c = WaitApp
Check 'App starts from the icon' ($null -ne $c) "version $($c.version)"
Check 'Inspector edition' ($c.role -eq 'inspector')
Check 'Finds the HomeGauge folder' ($c.reports_count -eq 1 -and $c.reports_dir -eq "$hg\Reports") $c.reports_dir
$st = Get-Content "$home_\app\update-status.json" -Raw; Check 'Update check reaches the public page' ($st -match '"ok": true') $st
Start-Sleep 12; Shot 'wizard'
Api '/api/config' '{"reviewer_name":"Test","use_claude":false}' | Out-Null
$f = Api '/api/find_reports' '{"dir":""}'; Api '/api/config' (@{reports_dir=$f.dir}|ConvertTo-Json) | Out-Null
$l = Api '/api/look' '{"x":1}'; Check 'Lay of the land' ($l.templates.Count -eq 1 -and $l.issues.Count -ge 1) "$($l.templates[0].name), $($l.issues.Count) to fix"
$sp = $l.issues | Where-Object { $_.tags -contains 'Spelling' }; Check 'Spelling check is built in' ($null -ne $sp)
$fx = Api '/api/fix_library' (@{ids=@($l.issues | Where-Object { $_.fixes.Count } | ForEach-Object { $_.id })}|ConvertTo-Json); Check 'Fixes the template and keeps a backup' ($fx.fixed -ge 1 -and (Test-Path $fx.backups[0])) "$($fx.fixed) fixed"
$r = Api '/api/recheck' '{"folder":"20261221-Sample-1"}'; Check 'Checks a report' ($r.changes.Count -ge 1) "$($r.changes.Count) suggestions"
$ids = @($r.changes | Where-Object { $_.kind -ne 'note' } | ForEach-Object { $_.id })
$a = Api '/api/apply' (@{folder='20261221-Sample-1';accepted=$ids;edits=@{};checked_at=$r.checked_at}|ConvertTo-Json); Check 'Applies changes' ($a.applied -eq $ids.Count -and -not $a.warnings) "$($a.applied) applied"
# a program running from a HomeGauge folder must block template changes
New-Item -ItemType Directory -Force 'C:\HomeGaugeTest' | Out-Null; Copy-Item "$env:SystemRoot\System32\ping.exe" 'C:\HomeGaugeTest\hg.exe'
$p = Start-Process 'C:\HomeGaugeTest\hg.exe' '-n 60 127.0.0.1' -PassThru -WindowStyle Hidden; Start-Sleep 1
$blocked = $false; try { Api '/api/fix_library' '{"ids":[]}' | Out-Null } catch { $blocked = $_.ErrorDetails.Message -match 'Close HomeGauge' }; Check 'Waits for HomeGauge to be closed' $blocked; Stop-Process $p -ErrorAction SilentlyContinue
# install again over a running copy: settings stay
Expand-Archive BridgeInspectorAssistant.zip "$env:RUNNER_TEMP\dl2"; cmd /c "`"$env:RUNNER_TEMP\dl2\Bridge Inspector Assistant\Install.bat`" --quiet" 2>&1 | Tee-Object -Append $log
Start-Sleep 3; $c = WaitApp; Check 'Installing again keeps the settings' ($c.reviewer_name -eq 'Test')
# an older copy brings itself up to date
Api '/api/quit' | Out-Null; Start-Sleep 3; Set-Content "$home_\app\hgreview\VERSION" '0.0.1'; Start-Process $lnk; Start-Sleep 4; $c = WaitApp
$want = (Get-Content update\version.json -Raw | ConvertFrom-Json).version; Check 'Old copy updates itself' ($c.version -eq $want) "$($c.version)"
Shot 'app'; Copy-Item "$home_\app\app.log" $out -ErrorAction SilentlyContinue
"$script:bad problem(s)" | Tee-Object -Append $log; exit $script:bad
