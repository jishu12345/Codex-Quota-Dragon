$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$plugin = Join-Path $root 'plugins\codex-quota-dragon'
$compiler = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
$wpf = Join-Path (Split-Path -Parent $compiler) 'WPF'
$program = Join-Path $PSScriptRoot 'CodexQuota.cs'
$folder = New-Item -ItemType Directory -Path (Join-Path $plugin 'bin') -Force
$target = Join-Path $folder.FullName 'CodexQuotaWidget.exe'
$names = @(
    'character.png','exhausted.png','sticker-closed.png','sticker-dazed.png','sticker-empty.png',
    'sticker-low.png','sticker-recover.png','sticker-stop.png',
    'press.wav','release.wav','duck-down.wav','duck-up.wav','drop-down.wav','drop-up.wav'
)
$resources = @($names | ForEach-Object {
    $file = Get-Item -LiteralPath (Join-Path $plugin "assets\$_")
    "/resource:$($file.FullName),$($file.Name)"
})
& $compiler /nologo /target:winexe /optimize+ /codepage:65001 "/out:$target" /r:System.Drawing.dll /r:System.Windows.Forms.dll /r:System.Web.Extensions.dll "/r:$wpf\WindowsBase.dll" "/r:$wpf\PresentationCore.dll" @resources $program
if ($LASTEXITCODE -ne 0) { throw 'Widget compilation failed.' }
Get-Item -LiteralPath $target
