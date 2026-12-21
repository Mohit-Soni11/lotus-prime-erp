param(
    [string]$GoogleDriveConfig,
    [switch]$AllowLocalBackupOnly,
    [switch]$RequireSigned
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$projectRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$pubspecPath = Join-Path $projectRoot 'pubspec.yaml'
$pubspec = Get-Content -LiteralPath $pubspecPath -Raw
$versionMatch = [regex]::Match($pubspec, '(?m)^version:\s*(\d+\.\d+\.\d+)\+(\d+)\s*$')
if (-not $versionMatch.Success) {
    throw 'pubspec.yaml must contain version: major.minor.patch+build.'
}
$appVersion = $versionMatch.Groups[1].Value
$appBuild = $versionMatch.Groups[2].Value
# Reject stale metadata before changing any previous build output.
$appConfig = Get-Content -LiteralPath (Join-Path $projectRoot 'lib\config\app_config.dart') -Raw
if (-not $appConfig.Contains(('appVersion = "{0}"' -f $appVersion)) -or
    -not $appConfig.Contains(('buildNumber = "{0}"' -f $appBuild))) {
    throw 'AppConfig and backup metadata must match the pubspec release.'
}
$installerBaseName = 'Lotus Installation'
. (Join-Path $PSScriptRoot 'scripts\publisher_signing.ps1')
$signing = Get-LotusSigningConfiguration -RequireSigned:$RequireSigned
. (Join-Path $PSScriptRoot 'scripts\release_payload.ps1')
. (Join-Path $PSScriptRoot 'scripts\publish_release.ps1')

. (Join-Path $PSScriptRoot 'google_drive_build_config.ps1')
$flutterBuildArguments = @('build', 'windows', '--release', '--no-pub')
$flutterBuildArguments += @(Get-GoogleDriveBuildArguments -ProjectRoot $projectRoot -ConfigurationPath $GoogleDriveConfig -AllowLocalBackupOnly:$AllowLocalBackupOnly)
$emailRecoveryConfigPath = Join-Path $projectRoot 'config\email-recovery.json'
if (-not (Test-Path -LiteralPath $emailRecoveryConfigPath)) {
    throw 'Email recovery build configuration is missing.'
}
$emailRecoveryConfig = Get-Content -LiteralPath $emailRecoveryConfigPath -Raw | ConvertFrom-Json
if ($emailRecoveryConfig.LOTUS_RECOVERY_API_KEY -isnot [string] -or
    [string]::IsNullOrWhiteSpace($emailRecoveryConfig.LOTUS_RECOVERY_API_KEY) -or
    $emailRecoveryConfig.LOTUS_RECOVERY_CONTINUE_URL -isnot [string] -or
    -not $emailRecoveryConfig.LOTUS_RECOVERY_CONTINUE_URL.StartsWith('https://', [StringComparison]::OrdinalIgnoreCase)) {
    throw 'Email recovery build configuration requires a Firebase API key and HTTPS continuation URL.'
}
$flutterBuildArguments += "--dart-define-from-file=$emailRecoveryConfigPath"

$compilerCandidates = @(
    (Join-Path $env:LOCALAPPDATA 'Programs\Inno Setup 6\ISCC.exe'),
    (Join-Path ${env:ProgramFiles(x86)} 'Inno Setup 6\ISCC.exe'),
    (Join-Path $env:ProgramFiles 'Inno Setup 6\ISCC.exe')
)
$compiler = $compilerCandidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if (-not $compiler) {
    throw 'Inno Setup 6 is required. Install JRSoftware.InnoSetup with winget.'
}

Push-Location -LiteralPath $projectRoot
try {
    $releaseDir = Join-Path $projectRoot 'build\windows\x64\runner\Release'
    $expectedReleaseDir = [IO.Path]::GetFullPath((Join-Path $projectRoot 'build\windows\x64\runner\Release'))
    $actualReleaseDir = [IO.Path]::GetFullPath($releaseDir)
    if ($actualReleaseDir -ne $expectedReleaseDir -or
        -not $actualReleaseDir.StartsWith([IO.Path]::GetFullPath($projectRoot) + [IO.Path]::DirectorySeparatorChar,
            [StringComparison]::OrdinalIgnoreCase)) {
        throw 'Release directory is outside the project build folder.'
    }
    if (Test-Path -LiteralPath $releaseDir) {
        Assert-LotusReleasePayload -Directory $releaseDir
        Remove-Item -LiteralPath $releaseDir -Recurse -Force
    }

    & flutter pub get --enforce-lockfile
    if ($LASTEXITCODE -ne 0) { throw 'flutter pub get failed.' }

    & flutter @flutterBuildArguments
    if ($LASTEXITCODE -ne 0) { throw 'Windows release build failed.' }

    foreach ($required in @('lotus_erp.exe', 'flutter_windows.dll', 'printing_plugin.dll', 'pdfium.dll',
        'sqlite3.dll', 'data\app.so', 'data\icudtl.dat', 'data\flutter_assets\AssetManifest.bin')) {
        if (-not (Test-Path -LiteralPath (Join-Path $releaseDir $required))) {
            throw "Release package is missing $required."
        }
    }
    $compiledVersion = (Get-Item -LiteralPath (Join-Path $releaseDir 'lotus_erp.exe')).VersionInfo.FileVersion
    if ($compiledVersion -ne "$appVersion+$appBuild") {
        throw "Release version mismatch: expected $appVersion+$appBuild, found $compiledVersion."
    }
    if (-not [Environment]::Is64BitProcess) {
        throw 'Use 64-bit PowerShell to bundle the x64 Visual C++ runtime.'
    }
    $runtimeDir = Get-ChildItem -Path (Join-Path $env:ProgramFiles 'Microsoft Visual Studio\*\*\VC\Redist\MSVC\*\x64\Microsoft.VC*.CRT') -Directory -ErrorAction SilentlyContinue |
        Sort-Object { [version]$_.Parent.Parent.Name } -Descending | Select-Object -First 1
    if (-not $runtimeDir) { throw 'Install the x64 Visual C++ Redistributable files in Visual Studio.' }
    foreach ($runtimeName in @('msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll')) {
        $source = Join-Path $runtimeDir.FullName $runtimeName
        if (-not (Test-Path -LiteralPath $source)) {
            throw "Visual C++ runtime file is missing: $runtimeName"
        }
        Copy-Item -LiteralPath $source -Destination (Join-Path $releaseDir $runtimeName) -Force
    }
    Assert-LotusReleasePayload -Directory $releaseDir

    $scriptPath = Join-Path $PSScriptRoot 'lotus_erp.iss'
    $stage = Join-Path $projectRoot ("build\installer\$appVersion-" + [Guid]::NewGuid().ToString('N'))
    [void][IO.Directory]::CreateDirectory($stage)
    $innoOptions = @("/DAppVersion=$appVersion", "/DInstallerBaseName=$installerBaseName", "/DInstallerOutputDir=$stage")
    if ($signing) {
        Set-LotusApplicationSignature -Path (Join-Path $releaseDir 'lotus_erp.exe') -Signing $signing
        $signCommand = '$q' + $signing.Tool + '$q ' + ($signing.Arguments -join ' ') + ' $f'
        $innoOptions += @('/DLotusSign=1', "/SLotusPublisher=$signCommand")
    }
    & $compiler @innoOptions $scriptPath
    if ($LASTEXITCODE -ne 0) { throw 'Inno Setup compilation failed.' }

    $installer = Join-Path $stage "$installerBaseName.exe"
    if (-not (Test-Path -LiteralPath $installer)) {
        throw 'Installer output was not created.'
    }
    if ($signing) { Assert-LotusSignature -Path $installer -Signing $signing }
    $digest = (Get-FileHash -LiteralPath $installer -Algorithm SHA256).Hash
    $checksumFile = "$installer.sha256"
    Set-Content -LiteralPath $checksumFile -Value "$digest *$(Split-Path -Leaf $installer)" -Encoding Ascii
    $instructions = (Get-Content -LiteralPath (Join-Path $PSScriptRoot 'UPDATE-INSTRUCTIONS.txt') -Raw).Replace('{{VERSION}}', $appVersion)
    Set-Content -LiteralPath (Join-Path $stage "Lotus Installation instructions.txt") -Value $instructions -Encoding UTF8
    Publish-LotusInstaller -ProjectRoot $projectRoot -StagedFile $installer -Digest $digest
} finally {
    Pop-Location
}
