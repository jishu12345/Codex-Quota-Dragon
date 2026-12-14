# Run with Windows PowerShell 5.1 -STA against the actual packaged executable.
param([string]$Exe = "$PSScriptRoot\..\plugins\codex-quota-dragon\bin\CodexQuotaWidget.exe")
$ErrorActionPreference = 'Stop'
$assembly = [Reflection.Assembly]::LoadFile((Resolve-Path -LiteralPath $Exe).Path)
$names = $assembly.GetManifestResourceNames()
if (($names -match '\.mp3$') -or ($names -match '\.wav$').Count -ne 6) { throw 'Unexpected audio assets' }
foreach ($clip in 'press','release','duck-down','duck-up','drop-down','drop-up') {
    $stream = $assembly.GetManifestResourceStream("$clip.wav")
    $player = [System.Media.SoundPlayer]::new($stream)
    try {
        $player.Load()
        if (!$player.IsLoadCompleted -or $stream.Length -le 44) { throw "Invalid clip $clip" }
    } finally { $player.Dispose(); $stream.Dispose() }
}
$widget = $assembly.GetType('Widget', $true)
$flags = [Reflection.BindingFlags]'Instance, NonPublic'
$active = $widget.GetMethod('ActiveSoundSet', $flags)
$next = $widget.GetMethod('NextSoundSet', $flags)
$save = $widget.GetMethod('SavePreferences', $flags)
$preset = $widget.GetField('soundSet', $flags)
$temp = [IO.Directory]::CreateDirectory([IO.Path]::Combine([IO.Path]::GetTempPath(), [guid]::NewGuid().ToString())).FullName
$pref = [IO.Path]::Combine($temp, 'test.json')
$reader = [Activator]::CreateInstance($assembly.GetType('QuotaReader'), [object[]]@($temp))
try {
    foreach ($id in 0,1,2,3,4) {
        $w = [Activator]::CreateInstance($widget, [object[]]@($reader.PSObject.BaseObject, $false, [string]$pref, [string]$temp))
        try {
            if ($id -eq 0 -and $active.Invoke($w, $null) -ne 3) { throw 'Wrong clean install default' }
            $preset.SetValue($w, $id)
            $save.Invoke($w, $null)
        } finally { $w.Dispose() }
        $w = [Activator]::CreateInstance($widget, [object[]]@($reader.PSObject.BaseObject, $false, [string]$pref, [string]$temp))
        try {
            if ($preset.GetValue($w) -ne $id) { throw "Lost selection $id" }
            $expected = @(3,4,2,3,4)[$id]
            for ($n=0; $n -lt 4; $n++) {
                if ($active.Invoke($w, $null) -ne $expected) { throw "Broken offline selection $id at step $n" }
                $preset.SetValue($w, $next.Invoke($w, $null))
                $expected = 2 + (($expected - 1) % 3)
            }
        } finally { $w.Dispose() }
    }
    'PASS: 6 embedded WAV clips, clean install, 5 saved IDs, offline cycling and fallback.'
} finally {
    if ([IO.File]::Exists($pref)) { [IO.File]::Delete($pref) }
    [IO.Directory]::Delete($temp)
}
