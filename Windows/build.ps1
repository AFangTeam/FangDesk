# Maintainer build. Run on Windows with the .NET 10 SDK from a clean checkout.
[CmdletBinding()]
param([string]$OutDir = (Join-Path $PSScriptRoot 'out'))
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$version = (Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot VERSION)).Trim()
if ($version -notmatch '^\d+\.\d+\.\d+$') { throw 'Bad version.' }
$commit = (git -C $repo rev-parse HEAD).Trim()
if ($commit -notmatch '^[a-f0-9]{40}$' -or (git -C $repo status --porcelain --untracked-files=no)) { throw 'Use a clean commit.' }
$OutDir = [IO.Path]::GetFullPath($OutDir)
$work = Join-Path ([System.IO.Path]::GetTempPath()) ("FangDeskBuild-" + [guid]::NewGuid().ToString('N'))
$label = "FangDesk2027-Windows-$version"
# Parse the shipping Windows instructions without executing any code from Markdown.
$guide = Get-Content -LiteralPath (Join-Path $repo 'docs\WINDOWS.md') -Raw -Encoding UTF8
$blocks = [regex]::Matches($guide,'(?ms)^```powershell\r?\n(.*?)^```\s*$')
if ($blocks.Count -ne 2 -or !$guide.Contains("windows-v$version") -or !$guide.Contains($label)) {
    throw 'Guide must point to the matching Windows preview and both PowerShell steps.'
}
foreach ($block in $blocks) {
    $syntax = $null
    $null = [System.Management.Automation.Language.Parser]::ParseInput($block.Groups[1].Value, [ref]$null, [ref]$syntax)
    if ($syntax.Count) { throw 'Windows agent instructions contain a PowerShell syntax error.' }
}
Write-Output 'PASS Windows agent instructions and matching package names'
$dir = Join-Path $work $label
$proof = Join-Path $OutDir 'proof'
$bundle = Join-Path $OutDir 'bundle'
if ((Test-Path $proof) -or (Test-Path $bundle)) { throw 'Use a new empty output directory.' }
New-Item -ItemType Directory -Path $dir,$proof,$bundle | Out-Null
function Invoke-DotnetChecked {
    Push-Location -LiteralPath $PSScriptRoot
    try {
        & dotnet @args
        if ($LASTEXITCODE -ne 0) { throw 'A build or verification step failed.' }
    } finally { Pop-Location }
}
Invoke-DotnetChecked --version
$checks = Join-Path $PSScriptRoot 'Verify\Verify.csproj'
$logic = Join-Path $PSScriptRoot 'Tests\CoreCheck.csproj'
foreach ($project in $logic,$checks) {
    Invoke-DotnetChecked restore $project --locked-mode --source https://api.nuget.org/v3/index.json
    Invoke-DotnetChecked build $project -c Release --no-restore "-p:ContinuousIntegrationBuild=true" "-p:SourceRevisionId=$commit"
}
$bin = Join-Path $PSScriptRoot 'bin\Release\net48'
$validate = Join-Path $PSScriptRoot 'Verify\bin\Release\net48\FangDesk.Verification.exe'
& $validate $repo $proof $bin
if ($LASTEXITCODE -ne 0) { throw 'Windows checks failed. Inspect the test output.' }
Invoke-DotnetChecked (Join-Path $PSScriptRoot 'Tests\bin\Release\net10.0\CoreCheck.dll') $repo
$native = @('FangDesk.exe','FangDesk.exe.config','Microsoft.Web.WebView2.Core.dll','Microsoft.Web.WebView2.Wpf.dll','Microsoft.Web.WebView2.WinForms.dll','Newtonsoft.Json.dll',
    'Assets\Mountain.jpg','runtimes\win-x64\native\WebView2Loader.dll','runtimes\win-arm64\native\WebView2Loader.dll','runtimes\win-x86\native\WebView2Loader.dll')
foreach ($name in 'CallHome','Letter','Pack','NextTrain','Reading','Rest') {$native += "Cards\$name.html"}
foreach ($item in $native) {
    $to = Join-Path $dir $item
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $to) | Out-Null
    Copy-Item -LiteralPath (Join-Path $bin $item) -Destination $to
}
Copy-Item -LiteralPath (Join-Path $repo LICENSE),(Join-Path $repo NOTICE.md),(Join-Path $PSScriptRoot START.txt) -Destination $dir
$new = Join-Path $dir 'Examples'
New-Item -ItemType Directory -Path $new | Out-Null
foreach ($name in 'Classic','Writer','Tailored','PaperPlane','Creative','Photographer','Surprise','Adaptive','CallHome') {
    Copy-Item -LiteralPath (Join-Path $repo "Example\$name.json") -Destination $new
}
Copy-Item -Path (Join-Path $PSScriptRoot 'Examples\*.json') -Destination $new
$cache = if ($env:NUGET_PACKAGES) { $env:NUGET_PACKAGES } else {Join-Path $HOME '.nuget\packages'}
$lock = (Get-Content -LiteralPath (Join-Path $PSScriptRoot 'packages.lock.json') -Raw | ConvertFrom-Json).dependencies.'.NETFramework,Version=v4.8'
$web = Join-Path $cache ('microsoft.web.webview2\' + $lock.'Microsoft.Web.WebView2'.resolved)
$json = Join-Path $cache ('newtonsoft.json\' + $lock.'Newtonsoft.Json'.resolved)
Copy-Item -LiteralPath (Join-Path $web LICENSE.txt) -Destination (Join-Path $dir LICENSE-WebView2.txt)
Copy-Item -LiteralPath (Join-Path $web NOTICE.txt) -Destination (Join-Path $dir NOTICE-WebView2.txt)
Copy-Item -LiteralPath (Join-Path $json LICENSE.md) -Destination (Join-Path $dir LICENSE-Json.NET.md)
Set-Content -LiteralPath (Join-Path $dir SOURCE.txt) -Value "$commit" -Encoding ASCII
$zip = Join-Path $bundle "$label.zip"
Add-Type -AssemblyName System.IO.Compression.FileSystem
[IO.Compression.ZipFile]::CreateFromDirectory($dir,$zip,[IO.Compression.CompressionLevel]::Optimal,$true)
$unpack = Join-Path $work 'Extracted 测试'
[IO.Compression.ZipFile]::ExtractToDirectory($zip,$unpack)
$actual = Join-Path $unpack $label
$exe = Join-Path $actual 'FangDesk.exe'
foreach ($sample in Get-ChildItem -LiteralPath (Join-Path $actual Examples) -Filter '*.json') {
    $proc = Start-Process -FilePath $exe -ArgumentList @('--validate',('"' + $sample.FullName + '"')) -PassThru
    if (!$proc.WaitForExit(30000) -or $proc.ExitCode -ne 0) { throw ('Invalid packaged recipe ' + $sample.Name) }
}
if ($env:FANGDESK_DISPOSABLE_SHELL -eq 'github-hosted' -and $env:RUNNER_ENVIRONMENT -eq 'github-hosted' -and $env:GITHUB_ACTIONS -eq 'true' -and $env:GITHUB_REPOSITORY -eq 'AFangTeam/FangDesk2027') {
    # Also run the actual zipped EXE. Close only this test window, without granting any consent.
    $state = Join-Path $env:LOCALAPPDATA 'FangDesk2027\Windows'
    if (Test-Path -LiteralPath $state) { throw 'Expected an unused, ephemeral Windows profile.' }
    $desktop = [Environment]::GetFolderPath([Environment+SpecialFolder]::DesktopDirectory)
    $names = @(Get-ChildItem -LiteralPath $desktop -Force | Sort-Object Name | ForEach-Object { $_.Name })
    $preview = Join-Path $actual 'Examples\Classic.json'
    $receipt = Join-Path $state 'status.json'
    $viewer = Start-Process -FilePath $exe -ArgumentList @('--review',('"' + $preview + '"')) -PassThru
    for ($i=0; $i -lt 100; $i++) {
        Start-Sleep -Milliseconds 245
        $viewer.Refresh()
        if ($viewer.HasExited) { throw 'The packaged application exited before review.' }
        if ($viewer.MainWindowHandle -ne [IntPtr]::Zero -and (Test-Path -LiteralPath $receipt)) {break}
    }
    $read = Get-Content -Raw -LiteralPath $receipt | ConvertFrom-Json
    if ($read.pid -ne $viewer.Id -or $read.operation -ne 'review' -or $viewer.MainWindowTitle -ne 'FangDesk2027') {throw 'No visible review.'}
    if (!$viewer.CloseMainWindow() -or !$viewer.WaitForExit(15000) -or $viewer.ExitCode -ne 0) {throw 'Could not cancel the test review.'}
    $end = Get-Content -Raw -LiteralPath $receipt | ConvertFrom-Json
    $after = @(Get-ChildItem -LiteralPath $desktop -Force | Sort-Object Name | ForEach-Object { $_.Name })
    if ($end.operation -ne 'cancelled' -or $end.moved -ne 0 -or ($names -join '|') -ne ($after -join '|') -or
        (Test-Path -LiteralPath (Join-Path $state 'recovery.json')) -or (Test-Path -LiteralPath (Join-Path $state 'active.json'))) {throw 'Cancel changed the desktop.'}
    Write-Output 'PASS packaged GUI opens the native review and cancels with no desktop edits'
}
$sha = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash.ToLowerInvariant()
Set-Content -LiteralPath "$zip.sha256" -Value "$sha  $label.zip" -Encoding ASCII
Write-Output "WINDOWS PACKAGE PASS · $version · $commit · $sha"
