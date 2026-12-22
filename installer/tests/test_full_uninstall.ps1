param([switch]$UseReleasePayload)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$project = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..\..')).Path
$id = [Guid]::NewGuid().ToString('N')
$name = "Lotus ERP Removal Test $id"
$root = Join-Path $project "tmp\removal-$id"
$profileDir = Join-Path $env:LOCALAPPDATA $name
$roaming = Join-Path $env:APPDATA $name
$settings = Join-Path $roaming $name
$install = Join-Path $root 'installed'
$business = Join-Path $install 'Business Data'
$backup = Join-Path $profileDir 'Backups'
$recovery = Join-Path $install "Recovery\Previous-$id"
$cache = Join-Path $root 'cache'
$compiler = Join-Path $env:LOCALAPPDATA 'Programs\Inno Setup 6\ISCC.exe'
$setup = Join-Path $root 'RemovalTest.exe'
$uninstaller = Join-Path $install 'Application\unins000.exe'
$testLog = Join-Path $root 'uninstall.log'

function Invoke-RemovalTestProcess([string]$Exe, [string[]]$Options) {
    $arguments = @('/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART') + $Options
    $process = Start-Process -FilePath $Exe -ArgumentList $arguments -WindowStyle Hidden -Wait -PassThru
    return $process.ExitCode
}

function Assert-RemovalStopped([string]$Scenario) {
    $exitCode = Invoke-RemovalTestProcess $uninstaller @('/LOG="' + $testLog + '"')
    if ($exitCode -eq 0 -or -not (Test-Path -LiteralPath $uninstaller) -or
        (Get-Content -LiteralPath $record -Raw).Trim() -ne 'billing fixture' -or
        -not (Test-Path -LiteralPath $settingsFile)) { throw "Data was not protected during $Scenario." }
    Write-Output "PASS. Stopped $Scenario."
}

function Write-RemovalFixture([string]$File, [string]$Value) {
    [void][IO.Directory]::CreateDirectory((Split-Path -Parent $File))
    [IO.File]::WriteAllText($File,$Value)
}

foreach ($path in @($profileDir,$roaming,$root)) {
    if (Test-Path -LiteralPath $path) { throw 'Fixture directory already exists.' }
}

try {
    # Only this throwaway copy simulates the choices. No CLI erase option is compiled into production.
    $source = Join-Path $project 'installer'
    [void][IO.Directory]::CreateDirectory($root)
    Copy-Item -LiteralPath (Join-Path $source 'scripts') -Destination $root -Recurse
    $script = (Get-Content -LiteralPath (Join-Path $source 'lotus_erp.iss') -Raw).
        Replace('artwork\', "$source\artwork\").Replace('..\windows\runner\', "$project\windows\runner\")
    $scriptPath = Join-Path $root 'setup.iss'
    Write-RemovalFixture $scriptPath $script
    $flow = Join-Path $root 'scripts\uninstall_storage.iss'
    $code = Get-Content -LiteralPath $flow -Raw
    $code = $code.Replace('if UninstallSilent then','if False then').
        Replace('Choice := SelectUninstallMode;', "if CompareText(ExpandConstant('{app}'), '$install') <> 0 then Exit; Choice := IDNO;").
        Replace("MsgBox('Full uninstall stopped.", "Log(GetExceptionMessage); Exit; MsgBox('Full uninstall stopped.")
    Write-RemovalFixture $flow $code
    $dialog = Join-Path $root 'scripts\removal_dialog.iss'
    $mock = @'
    if ConfirmEraseButton.Enabled then RaiseException('Erase enabled at startup.');
    Confirmation.Text := 'delete';
    if ConfirmEraseButton.Enabled then RaiseException('Wrong confirmation accepted.');
    Confirmation.Text := 'DELETE';
    if not ConfirmEraseButton.Enabled then RaiseException('Correct confirmation was rejected.');
    Result := not FileExists(ExpandConstant('{app}\simulate-cancel'));
'@
    $code = (Get-Content -LiteralPath $dialog -Raw).Replace("Result := (Dialog.ShowModal() = mrOk) and (Confirmation.Text = 'DELETE');", $mock)
    if ($code.Contains('Dialog.ShowModal')) { throw 'Unrecognized confirmation form.' }
    Write-RemovalFixture $dialog $code

    $payload = Join-Path $root 'payload'
    if ($UseReleasePayload) {
        $payload = Join-Path $project 'build\windows\x64\runner\Release'
        . (Join-Path $source 'scripts\release_payload.ps1')
        Assert-LotusReleasePayload -Directory $payload
    } else {
        foreach ($item in 'lotus_erp.exe','flutter_windows.dll','data\icudtl.dat') {
            Write-RemovalFixture (Join-Path $payload $item) 'synthetic application'
        }
    }
    & $compiler '/Q' "/DInstallerCacheTestRoot=$cache" "/DProductName=$name" "/DProductId=LotusERP.RemovalTest.$id" "/DReleaseDir=$payload" "/DInstallerOutputDir=$root" '/DInstallerBaseName=RemovalTest' $scriptPath
    if ($LASTEXITCODE -ne 0) { throw 'Failed to compile the test package.' }
    $options = @('/NOICONS','/MERGETASKS=!desktopicon',('/DIR="' + $install + '"'))
    if ((Invoke-RemovalTestProcess $setup $options) -ne 0) { throw 'Synthetic setup failed.' }
    $marker = Join-Path $business '.lotus-storage-id'
    $record = Join-Path $business 'billing.sqlite'
    $settingsFile = Join-Path $settings 'shared_preferences.json'
    $developer = Join-Path $settings 'Lotus ERP\Development\shop.db'
    $keyFile = Join-Path $settings 'flutter_secure_storage.dat'
    $pending = Join-Path $profileDir 'storage-transfer.json'
    $cancel = Join-Path $install 'simulate-cancel'
    $outside = Join-Path $root 'external\separate.lotusbackup'
    $rootFile = Join-Path $profileDir 'storage-root.txt'
    $copyMarker = Join-Path $recovery '.lotus-storage-id'
    $saved = Join-Path $backup 'Local\saved.lotusbackup'
    Write-RemovalFixture $rootFile $business
    Write-RemovalFixture (Join-Path $profileDir 'storage-id.txt') $id
    Write-RemovalFixture (Join-Path $profileDir 'storage-layout.json') (@{formatVersion=1;installationId=$id;defaultDataRoot=$business;moduleRoots=@{}} | ConvertTo-Json -Compress)
    Write-RemovalFixture $marker $id
    Write-RemovalFixture $record 'billing fixture'
    Write-RemovalFixture $settingsFile '{}'
    Write-RemovalFixture $developer 'developer copy'
    Write-RemovalFixture $keyFile 'dummy'
    Write-RemovalFixture $saved 'local copy'
    Write-RemovalFixture $outside 'must survive'
    Write-RemovalFixture $copyMarker $id
    Write-RemovalFixture (Join-Path $recovery 'old.sqlite') 'old record'
    Write-RemovalFixture $cancel 'cancel'
    Assert-RemovalStopped 'cancelled confirmation'
    Remove-Item -LiteralPath $cancel
    $projectDb = Join-Path $settings "$name\Development\erp_master_db.db"
    Write-RemovalFixture $projectDb 'other company'
    Assert-RemovalStopped 'a shared Windows backup key store'
    if ((Get-Content -LiteralPath $keyFile -Raw) -ne 'dummy' -or
        (Get-Content -LiteralPath $projectDb -Raw) -ne 'other company') { throw 'Project storage changed.' }
    Remove-Item -LiteralPath $projectDb
    Write-RemovalFixture $marker 'different-installation'
    Assert-RemovalStopped 'mismatched identity'
    Write-RemovalFixture $marker $id
    Write-RemovalFixture $copyMarker 'different-installation'
    Assert-RemovalStopped 'mismatched recovery copy'
    Write-RemovalFixture $copyMarker $id
    Write-RemovalFixture $pending '{}'
    Assert-RemovalStopped 'unfinished transfer'
    Remove-Item -LiteralPath $pending
    Write-RemovalFixture $rootFile (Join-Path $root 'external')
    Assert-RemovalStopped 'unrecognized storage path'
    Write-RemovalFixture $rootFile $business
    $restore = Join-Path $backup 'restore-pending.json'
    Write-RemovalFixture $restore '{}'
    Assert-RemovalStopped 'pending restore'
    Remove-Item -LiteralPath $restore
    $unknown = Join-Path $profileDir 'personal-note.txt'
    Write-RemovalFixture $unknown 'keep'
    Assert-RemovalStopped 'unrecognized profile file'
    Remove-Item -LiteralPath $unknown
    $lock = [IO.File]::Open($record, [IO.FileMode]::Open, [IO.FileAccess]::ReadWrite, [IO.FileShare]::Read)
    try { Assert-RemovalStopped 'locked billing file' } finally { $lock.Dispose() }
    $exitCode = Invoke-RemovalTestProcess $uninstaller @('/LOG="' + $testLog + '"')
    if ($exitCode -ne 0) {
        Get-Content -LiteralPath $testLog -Tail 15
        throw "Full removal failed with exit code $exitCode."
    }
    foreach ($target in @($uninstaller,$business,$recovery,$profileDir,$settingsFile,$keyFile,$saved)) {
        if (Test-Path -LiteralPath $target) { throw "Removal left $target." }
    }
    if ((Get-Content -LiteralPath $developer -Raw) -ne 'developer copy') { throw 'Development database changed.' }
    if ((Get-Content -LiteralPath $outside -Raw) -ne 'must survive') { throw 'External file changed.' }
    Write-Output 'PASS. Full uninstall removed managed data, recovery, backups and settings. External copy survived.'
    if ((Invoke-RemovalTestProcess $setup $options) -ne 0 -or (Test-Path -LiteralPath $record)) {
        throw 'Reinstall was not fresh.'
    }
    if ((Invoke-RemovalTestProcess $uninstaller @('/LOG="' + $testLog + '"')) -ne 0) {
        throw 'Uninstall before first launch failed.'
    }
    Write-Output 'PASS. Clean reinstall and uninstall before first launch.'
} finally {
    foreach ($path in @($profileDir,$roaming,$root)) {
        if (-not (Test-Path -LiteralPath $path)) { continue }
        $actual = (Resolve-Path -LiteralPath $path).Path
        if ($actual -ne [IO.Path]::GetFullPath($path) -or -not $actual.EndsWith($id) -or
            (Get-Item -LiteralPath $actual -Force).LinkType) { throw 'Unexpected fixture directory.' }
        Remove-Item -LiteralPath $actual -Recurse -Force
    }
}
