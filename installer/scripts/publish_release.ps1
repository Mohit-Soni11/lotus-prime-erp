function Publish-LotusInstaller {
    param(
        [Parameter(Mandatory)][string]$ProjectRoot,
        [Parameter(Mandatory)][string]$StagedFile,
        [Parameter(Mandatory)][string]$Digest
    )
    $dist = Join-Path $ProjectRoot 'dist'
    $name = Split-Path -Leaf $StagedFile
    if ($name -ne 'Lotus Installation.exe' -or
        (Get-FileHash -LiteralPath $StagedFile -Algorithm SHA256).Hash -ne $Digest) {
        throw 'Unexpected installer name or checksum.'
    }
    [void][IO.Directory]::CreateDirectory($dist)
    $destination = Join-Path $dist $name
    $archive = Join-Path (Split-Path -Parent $StagedFile) 'previous'
    [void][IO.Directory]::CreateDirectory($archive)
    foreach ($path in @($dist, $archive, $destination)) {
        if ((Test-Path -LiteralPath $path) -and
            ((Get-Item -LiteralPath $path -Force).Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw "Cannot publish to a linked path. $path"
        }
    }
    # Keep older build metadata out of the single-file distribution.
    foreach ($sidecar in @('Lotus Installation instructions.txt', "$name.sha256")) {
        $path = Join-Path $dist $sidecar
        if (Test-Path -LiteralPath $path -PathType Leaf) {
            Move-Item -LiteralPath $path -Destination (Join-Path $archive $sidecar)
        }
    }
    if (Test-Path -LiteralPath $destination) {
        [IO.File]::Replace($StagedFile, $destination, (Join-Path $archive 'previous-setup.bin'))
    } else {
        [IO.File]::Move($StagedFile, $destination)
    }
    if ((Get-FileHash -LiteralPath $destination -Algorithm SHA256).Hash -ne $Digest) {
        throw 'The published installer checksum differs from the verified build.'
    }
    Write-Output "Installer: $destination"
    Write-Output "SHA256: $Digest"
}
