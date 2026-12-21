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
$selectedData = Join-Path $installDir 'Business Data'
$cacheRoot = Join-Path $testRoot 'isolated-cache'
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

try {
    New-Item -ItemType Directory -Path (Join-Path $payload 'data'), $output -Force | Out-Null
    Set-Content -LiteralPath (Join-Path $payload 'lotus_erp.exe') -Value 'fixture'
    Set-Content -LiteralPath (Join-Path $payload 'flutter_windows.dll') -Value 'fixture'
    Set-Content -LiteralPath (Join-Path $payload 'data\icudtl.dat') -Value 'fixture'

    if ($UseReleasePayload) {
        $payload = Join-Path $projectRoot 'build\windows\x64\runner\Release'
        . (Join-Path $projectRoot 'installer\scripts\release_payload.ps1')
        Assert-LotusReleasePayload -Directory $payload
    }

    & $compiler '/Q' "/DInstallerCacheTestRoot=$cacheRoot" "/DProductName=$productName" "/DProductId=$productId" "/DReleaseDir=$payload" "/DInstallerOutputDir=$output" '/DInstallerBaseName=Lotus-Storage-Choice-Test' $script
    if ($LASTEXITCODE -ne 0) { throw 'Storage test installer compilation failed.' }

    $setup = Join-Path $output 'Lotus-Storage-Choice-Test.exe'
    $arguments = @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/NOICONS', '/MERGETASKS=!desktopicon', "/DIR=`"$installDir`"")
    [void][IO.Directory]::CreateDirectory($selectedData)
    $sentinel = Join-Path $selectedData 'existing-record.txt'
    Set-Content -LiteralPath $sentinel -Value 'keep'
    $blocked = Start-Process -FilePath $setup -ArgumentList $arguments -WindowStyle Hidden -Wait -PassThru
    if ($blocked.ExitCode -eq 0 -or (Test-Path -LiteralPath (Join-Path $installDir 'Application')) -or
        (Get-Content -LiteralPath $sentinel -Raw).Trim() -ne 'keep') {
        throw 'Setup did not protect an occupied data folder.'
    }
    Remove-Item -LiteralPath $sentinel
    [IO.Directory]::Delete($selectedData)
    [IO.Directory]::Delete($installDir)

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
        $installed = Join-Path (Join-Path $installDir 'Application') $file.FullName.Substring($payload.Length + 1)
        if ((Get-FileHash -LiteralPath $file.FullName).Hash -ne (Get-FileHash -LiteralPath $installed).Hash) {
            throw "Installed file differs from release: $installed"
        }
    }
    Write-Output "PASS. Occupied data folder protected. Verified $($files.Count) installed files by SHA-256."
    $uninstaller = Join-Path $installDir 'Application\unins000.exe'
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
    $record = Join-Path $selectedData 'record.sqlite'
    $expectedHash = (Get-FileHash -LiteralPath $record).Hash
    $result = Start-Process -FilePath $setup -ArgumentList $arguments -WindowStyle Hidden -Wait -PassThru
    if ($result.ExitCode -ne 0) { throw 'Reinstall over managed storage failed.' }
    $result = Start-Process -FilePath $uninstaller -ArgumentList @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART') -WindowStyle Hidden -Wait -PassThru
    if ($result.ExitCode -ne 0 -or (Get-FileHash -LiteralPath $record).Hash -ne $expectedHash) {
        throw 'Standard uninstall did not preserve the database.'
    }
    $legacy = "$installDir Data"
    if (-not $legacy.StartsWith($testRoot + '\') -or -not $legacy.Contains($runId)) { throw 'Invalid test path.' }
    Move-Item -LiteralPath $selectedData -Destination $legacy
    Set-Content -LiteralPath (Join-Path $appData 'storage-root.txt') -Value $legacy
    if ($UseReleasePayload) {
        Copy-Item -LiteralPath (Join-Path $payload 'lotus_erp.exe') -Destination (Join-Path $testRoot 'payload\lotus_erp.exe') -Force
    }
    $flatFixture = Join-Path $PSScriptRoot 'legacy_flat_fixture.iss'
    $dummy = Join-Path $testRoot 'payload'
    & $compiler '/Q' "/DIsolatedRunId=$runId" "/DReleaseDir=$dummy" "/DInstallerOutputDir=$output" $flatFixture
    if ($LASTEXITCODE -ne 0) { throw 'Flat test setup compilation failed.' }
    $result = Start-Process -FilePath (Join-Path $output 'Flat-Storage-Test.exe') -ArgumentList $arguments -WindowStyle Hidden -Wait -PassThru
    if ($result.ExitCode -ne 0 -or -not (Test-Path -LiteralPath (Join-Path $installDir 'unins000.exe'))) {
        throw 'Flat installer fixture failed.'
    }
    $result = Start-Process -FilePath $setup -ArgumentList $arguments -WindowStyle Hidden -Wait -PassThru
    if ($result.ExitCode -ne 0) { throw 'Reinstall with the old data folder failed.' }
    $request = Join-Path $appData 'storage-migration.txt'
    $transfer = Get-Content -LiteralPath $request -Encoding UTF8
    if ($transfer.Count -ne 2 -or $transfer[0] -ne $selectedData -or
        (Get-FileHash -LiteralPath (Join-Path $transfer[1] 'Data\record.sqlite')).Hash -ne $expectedHash -or
        (Get-FileHash -LiteralPath (Join-Path $legacy 'record.sqlite')).Hash -ne $expectedHash -or
        (Test-Path -LiteralPath $selectedData)) { throw 'Migration request was unsafe.' }
    if ($UseReleasePayload -and ((Test-Path -LiteralPath (Join-Path $installDir 'lotus_erp.exe')) -or
        (Get-FileHash -LiteralPath (Join-Path $transfer[1] 'previous-launcher.disabled')).Hash -ne
        (Get-FileHash -LiteralPath (Join-Path $payload 'lotus_erp.exe')).Hash)) { throw 'Retired launcher verification failed.' }
    if (Test-Path -LiteralPath $uninstaller) { throw 'Update registered a second uninstaller.' }
    $uninstaller = Join-Path $installDir 'unins000.exe'
    Write-Output 'PASS. Standard uninstall retained records. Sibling migration scheduled with an intact original and verified backup.'
    $result = Start-Process -FilePath $uninstaller -ArgumentList @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART') -WindowStyle Hidden -Wait -PassThru
    if ($result.ExitCode -ne 0) { throw 'Standard uninstall with a pending transfer failed.' }
    if (Test-Path -LiteralPath (Join-Path $installDir 'unins000.exe')) { throw 'A stale uninstaller remains after the flat upgrade.' }
    if (Test-Path -LiteralPath (Join-Path $installDir 'Application\lotus_erp.exe')) { throw 'Upgraded program files survived Standard uninstall.' }
    if ((Get-FileHash -LiteralPath (Join-Path $legacy 'record.sqlite')).Hash -ne $expectedHash) { throw 'Standard removed legacy records.' }
    Move-Item -LiteralPath $legacy -Destination $selectedData
    Set-Content -LiteralPath (Join-Path $appData 'storage-root.txt') -Value $selectedData
    Remove-Item -LiteralPath $request
    $developmentBackups = Join-Path $appData 'DevelopmentBackups'
    New-Item -ItemType Directory -Path $developmentBackups -Force | Out-Null
    New-Item -ItemType File -Path (Join-Path $developmentBackups 'application.lock') -Force | Out-Null
    Set-Content -LiteralPath (Join-Path $developmentBackups 'old-development-backup.lotusbackup') -Value 'legacy test data'
    $unrelated = Join-Path $testRoot 'unrelated-user-file.txt'
    Set-Content -LiteralPath $unrelated -Value 'keep this'

    $ownedSession = Join-Path $cacheRoot 'Shares\session_lotus_v1_test'
    $mixedSession = Join-Path $cacheRoot 'Shares\session_lotus_v1_mixed'
    New-Item -ItemType Directory -Path $ownedSession, $mixedSession -Force | Out-Null
    Set-Content -LiteralPath (Join-Path $ownedSession 'share.pdf') -Value 'temporary fixture'
    Set-Content -LiteralPath (Join-Path $mixedSession 'save.pdf') -Value 'keep'
    Set-Content -LiteralPath (Join-Path $mixedSession 'unrelated.txt') -Value 'keep'

    $result = Start-Process -FilePath $setup -ArgumentList $arguments -WindowStyle Hidden -Wait -PassThru
    if ($result.ExitCode -ne 0) { throw 'Managed reinstall failed.' }
    $uninstaller = Join-Path $installDir 'Application\unins000.exe'
    $marker = Join-Path $selectedData '.lotus-storage-id'
    Set-Content -LiteralPath $marker -Value 'wrong-identifier'
    $blocked = Start-Process -FilePath $setup -ArgumentList $arguments -WindowStyle Hidden -Wait -PassThru
    if ($blocked.ExitCode -eq 0) { throw 'Setup accepted the wrong storage ID.' }
    Set-Content -LiteralPath $marker -Value 'test-installation-id'
    Set-Content -LiteralPath (Join-Path $appData 'storage-root.txt') -Value (Join-Path $testRoot 'missing-drive')
    $blocked = Start-Process -FilePath $setup -ArgumentList $arguments -WindowStyle Hidden -Wait -PassThru
    if ($blocked.ExitCode -eq 0) { throw 'Setup accepted a missing data drive.' }
    Set-Content -LiteralPath (Join-Path $appData 'storage-root.txt') -Value $selectedData
    $unknown = Join-Path $selectedData 'personal-notes.txt'
    Set-Content -LiteralPath $unknown -Value 'keep'
    $savedBackup = Join-Path $transfer[1] 'Data\record.sqlite'
    $savedSettings = Join-Path $roamingData 'preferences.json'
    $settingsHash = (Get-FileHash -LiteralPath $savedSettings).Hash
    $result = Start-Process -FilePath $uninstaller -ArgumentList @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART') -WindowStyle Hidden -Wait -PassThru
    if ($result.ExitCode -ne 0) { throw 'Data-preserving uninstall failed.' }
    if ((Get-FileHash -LiteralPath $record).Hash -ne $expectedHash -or
        (Get-FileHash -LiteralPath $savedBackup).Hash -ne $expectedHash -or
        (Get-FileHash -LiteralPath $savedSettings).Hash -ne $settingsHash -or
        -not (Test-Path -LiteralPath $developmentBackups) -or
        -not (Test-Path -LiteralPath $unknown)) { throw 'Uninstall affected retained data.' }
    if (Test-Path -LiteralPath $ownedSession) { throw 'Uninstall left the owned cache session.' }
    foreach ($keep in @($unrelated, (Join-Path $mixedSession 'save.pdf'), (Join-Path $mixedSession 'unrelated.txt'))) {
        if (-not (Test-Path -LiteralPath $keep)) { throw 'Uninstall removed an unrelated file.' }
    }
    if (Test-Path -LiteralPath (Join-Path $installDir 'Application\lotus_erp.exe')) { throw 'Uninstall left the program.' }
    Write-Output 'PASS. Verified records, settings and backups survived. Only managed temporary copies were cleaned.'
} finally {
    Remove-IsolatedTree $testRoot (Join-Path $projectRoot "tmp\installer-storage-$runId")
    Remove-IsolatedTree $appData (Join-Path $env:LOCALAPPDATA $productName)
    Remove-IsolatedTree (Join-Path $env:APPDATA $productName) (Join-Path $env:APPDATA $productName)
}
