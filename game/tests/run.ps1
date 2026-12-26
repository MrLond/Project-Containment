param([string]$Engine)
$ErrorActionPreference = 'Stop'
$project = Split-Path $PSScriptRoot -Parent
$workspace = Split-Path $project -Parent
$tools = Join-Path $workspace '.tools'
New-Item -ItemType Directory -Force $tools | Out-Null
if (-not $Engine) { $Engine = Join-Path $tools 'engine/Godot_v4.8-stable_win64_console.exe' }
function Invoke-GameCheck([string[]]$Flags, [string]$Expected) {
    $log = & $Engine --headless --path $project @Flags 2>&1 | Out-String
    Write-Output $log
    if ($LASTEXITCODE -ne 0 -or $log -match 'ERROR:|WARNING:' -or $log -notmatch $Expected) {
        throw "Failed Godot run $Flags"
    }
}
Invoke-GameCheck @('--quit-after','5') 'Godot Engine'
foreach ($name in 'visual_scenarios','core','core_lifecycle','core_team','core_orders','core_stress','core_ui','base','base2','work','incidents','session','surface','long','screen','touch','flow','visuals','motion','transport','tempo','alarms','evac','institution','protocols','operations_ui','gallery','stress','site','overhaul','delivery','medical_site','custody','intel','market','perimeter','site_long','operations_site','designs','choices','recall','director','section_check','interface_site','benchmark_site') {
    Invoke-GameCheck @('--quit-after','240','--script',"res://tests/$name.gd") 'PASS'
}
