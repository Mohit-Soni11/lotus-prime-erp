param([switch]$UseReleasePayload)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$projectRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..\..')).Path
$runId = [Guid]::NewGuid().ToString('N')
$productName = "Lotus ERP Storage Test $runId"
$productId = "LotusERP.StorageTest.$runId"
$testRoot = Join-Path $projectRoot "tmp\installer-storage-$runId"
$payload = Join-Path $testRoot 'payload'
$output = Join-Path $testRoot 'packages'
$installDir = Join-Path $testRoot 'installed'
$selectedData = "$installDir Data"
$appData = Join-Path $env:LOCALAPPDATA $productName
$roamingData = Join-Path (Join-Path $env:APPDATA $productName) $productName
$compiler = Join-Path $env:LOCALAPPDATA 'Programs\Inno Setup 6\ISCC.exe'
$script = Join-Path $projectRoot 'installer\lotus_erp.iss'

function Remove-IsolatedTree([string]$Path, [string]$Expected) {
    $resolved = [IO.Path]::GetFullPath($Path)
    if ($resolved -ne [IO.Path]::GetFullPath($Expected) -or -not $resolved.Contains($runId)) {
        throw 'Refusing to remove a path outside the isolated test namespace.'
    }
    if (Test-Path -LiteralPath $resolved) { Remove-Item -LiteralPath $resolved -Recurse -Force }
}

New-Item -ItemType Directory -Path (Join-Path $payload 'data'), $output -Force | Out-Null
Set-Content -LiteralPath (Join-Path $payload 'lotus_erp.exe') -Value 'fixture'
Set-Content -LiteralPath (Join-Path $payload 'flutter_windows.dll') -Value 'fixture'
Set-Content -LiteralPath (Join-Path $payload 'data\icudtl.dat') -Value 'fixture'

if ($UseReleasePayload) {
    $payload = Join-Path $projectRoot 'build\windows\x64\runner\Release'
    . (Join-Path $projectRoot 'installer\scripts\release_payload.ps1')
    Assert-LotusReleasePayload -Directory $payload
}

try {
    & $compiler '/Q' "/DProductName=$productName" "/DProductId=$productId" "/DReleaseDir=$payload" "/DInstallerOutputDir=$output" '/DInstallerBaseName=Lotus-Storage-Choice-Test' $script
    if ($LASTEXITCODE -ne 0) { throw 'Storage test installer compilation failed.' }

    $setup = Join-Path $output 'Lotus-Storage-Choice-Test.exe'
    $arguments = @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/NOICONS', '/MERGETASKS=!desktopicon', "/DIR=`"$installDir`"")
    [void][IO.Directory]::CreateDirectory($selectedData)
    $sentinel = Join-Path $selectedData 'existing-record.txt'
    Set-Content -LiteralPath $sentinel -Value 'keep'
    $blocked = Start-Process -FilePath $setup -ArgumentList $arguments -WindowStyle Hidden -Wait -PassThru
    if ($blocked.ExitCode -eq 0 -or (Test-Path -LiteralPath $installDir) -or
        (Get-Content -LiteralPath $sentinel -Raw).Trim() -ne 'keep') {
        throw 'Setup did not protect an occupied data folder.'
    }
    Remove-Item -LiteralPath $sentinel
    [IO.Directory]::Delete($selectedData)

    $result = Start-Process -FilePath $setup -ArgumentList $arguments -WindowStyle Hidden -Wait -PassThru
    if ($result.ExitCode -ne 0) { throw 'Fresh storage test installation failed.' }

    $choice = Join-Path $appData 'storage-choice.txt'
    if (-not (Test-Path -LiteralPath $choice)) { throw 'Installer did not save the selected data folder.' }
    if ((Get-Content -LiteralPath $choice -Raw).Trim() -ne $selectedData) { throw 'Installer saved the wrong data folder.' }
    if (Test-Path -LiteralPath $selectedData) { throw 'Installer created business data before the app starts.' }

    $files = @(Get-ChildItem -LiteralPath $payload -Recurse -File | Where-Object {
        $_.DirectoryName -ne $payload -or $_.Extension -eq '.dll' -or $_.Name -eq 'lotus_erp.exe'
    })
    foreach ($file in $files) {
        $installed = Join-Path $installDir $file.FullName.Substring($payload.Length + 1)
        if ((Get-FileHash -LiteralPath $file.FullName).Hash -ne (Get-FileHash -LiteralPath $installed).Hash) {
            throw "Installed file differs from release: $installed"
        }
    }
    Write-Output "PASS. Occupied data folder protected. Verified $($files.Count) installed files by SHA-256."
    $uninstaller = Join-Path $installDir 'unins000.exe'
    $result = Start-Process -FilePath $uninstaller -ArgumentList @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART') -WindowStyle Hidden -Wait -PassThru
    if ($result.ExitCode -ne 0) { throw 'Standard uninstall failed.' }
    if (-not (Test-Path -LiteralPath $choice)) { throw 'Standard uninstall removed the saved data location.' }

    New-Item -ItemType Directory -Path $selectedData, $roamingData -Force | Out-Null
    Set-Content -LiteralPath (Join-Path $selectedData '.lotus-storage-id') -Value 'test-installation-id'
    Set-Content -LiteralPath (Join-Path $selectedData 'record.sqlite') -Value 'synthetic business record'
    Set-Content -LiteralPath (Join-Path $appData 'storage-layout.json') -Value '{"formatVersion":1}'
    Set-Content -LiteralPath (Join-Path $appData 'storage-root.txt') -Value $selectedData
    Set-Content -LiteralPath (Join-Path $appData 'storage-id.txt') -Value 'test-installation-id'
    Set-Content -LiteralPath (Join-Path $roamingData 'preferences.json') -Value '{"fixture":true}'
    $developmentBackups = Join-Path $appData 'DevelopmentBackups'
    New-Item -ItemType Directory -Path $developmentBackups -Force | Out-Null
    New-Item -ItemType File -Path (Join-Path $developmentBackups 'application.lock') -Force | Out-Null
    Set-Content -LiteralPath (Join-Path $developmentBackups 'old-development-backup.lotusbackup') -Value 'legacy test data'
    $unrelated = Join-Path $testRoot 'unrelated-user-file.txt'
    Set-Content -LiteralPath $unrelated -Value 'keep this'

    $cacheRoot = Join-Path $testRoot 'isolated-cache'
    New-Item -ItemType Directory -Path $cacheRoot -Force | Out-Null
    Set-Content -LiteralPath (Join-Path $cacheRoot 'share.pdf') -Value 'temporary fixture'

    $payload = Join-Path $testRoot 'payload'
    & $compiler '/Q' '/DInstallerUninstallTestMode=1' "/DInstallerCacheTestRoot=$cacheRoot" "/DProductName=$productName" "/DProductId=$productId" "/DReleaseDir=$payload" "/DInstallerOutputDir=$output" '/DInstallerBaseName=Lotus-Storage-Full-Test' $script
    if ($LASTEXITCODE -ne 0) { throw 'Full-uninstall test installer compilation failed.' }
    $fullSetup = Join-Path $output 'Lotus-Storage-Full-Test.exe'
    $result = Start-Process -FilePath $fullSetup -ArgumentList $arguments -WindowStyle Hidden -Wait -PassThru
    if ($result.ExitCode -ne 0) { throw 'Full-uninstall fixture installation failed.' }
    $fullUninstaller = Join-Path $installDir 'unins000.exe'
    $unexpected = Join-Path $appData 'unexpected.txt'
    Set-Content -LiteralPath $unexpected -Value 'must survive rejected uninstall'
    $blocked = Start-Process -FilePath $fullUninstaller -ArgumentList @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART') -WindowStyle Hidden -Wait -PassThru
    if ($blocked.ExitCode -eq 0) { throw 'Full uninstall accepted an unexpected app-data file.' }
    if (-not (Test-Path -LiteralPath (Join-Path $selectedData 'record.sqlite'))) { throw 'Rejected uninstall erased business records.' }
    Remove-Item -LiteralPath $unexpected -Force
    Set-Content -LiteralPath (Join-Path $selectedData '.lotus-storage-id') -Value 'different-installation-id'
    $blocked = Start-Process -FilePath $fullUninstaller -ArgumentList @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART') -WindowStyle Hidden -Wait -PassThru
    if ($blocked.ExitCode -eq 0) { throw 'Full uninstall accepted a different storage ID.' }
    if (-not (Test-Path -LiteralPath (Join-Path $installDir 'lotus_erp.exe'))) { throw 'Mismatched-ID check removed the program.' }
    Set-Content -LiteralPath (Join-Path $selectedData '.lotus-storage-id') -Value 'test-installation-id'
    $disconnected = Join-Path $testRoot 'disconnected-business-data'
    Move-Item -LiteralPath $selectedData -Destination $disconnected
    $blocked = Start-Process -FilePath $fullUninstaller -ArgumentList @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART') -WindowStyle Hidden -Wait -PassThru
    if ($blocked.ExitCode -eq 0) { throw 'Full uninstall continued with the selected drive missing.' }
    if (-not (Test-Path -LiteralPath (Join-Path $installDir 'lotus_erp.exe'))) { throw 'Blocked Full uninstall removed the program.' }
    Move-Item -LiteralPath $disconnected -Destination $selectedData
    $result = Start-Process -FilePath $fullUninstaller -ArgumentList @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART') -WindowStyle Hidden -Wait -PassThru
    if ($result.ExitCode -ne 0) { throw 'Full uninstall failed.' }
    if (Test-Path -LiteralPath $selectedData) { throw 'Full uninstall left selected-drive data.' }
    if (Test-Path -LiteralPath $developmentBackups) { throw 'Full uninstall left legacy development backups.' }
    if (Test-Path -LiteralPath $cacheRoot) { throw 'Full uninstall left the temporary cache.' }
    if (Test-Path -LiteralPath $roamingData) { throw 'Full uninstall left local settings.' }
    if (-not (Test-Path -LiteralPath $unrelated)) { throw 'Full uninstall removed unrelated files.' }
    Write-Output 'PASS: fresh data choice, Standard retention, Full blocked for wrong ID or missing drive, selected-drive Full removal, unrelated-file preservation.'
} finally {
    Remove-IsolatedTree $testRoot (Join-Path $projectRoot "tmp\installer-storage-$runId")
    Remove-IsolatedTree $appData (Join-Path $env:LOCALAPPDATA $productName)
    Remove-IsolatedTree (Join-Path $env:APPDATA $productName) (Join-Path $env:APPDATA $productName)
}
