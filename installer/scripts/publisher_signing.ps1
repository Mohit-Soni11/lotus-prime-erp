function Get-LotusSigningConfiguration {
    param(
        [string]$Thumbprint = $env:LOTUS_SIGNING_THUMBPRINT,
        [string]$TimestampUrl = $env:LOTUS_TIMESTAMP_URL,
        [switch]$RequireSigned
    )
    if ([string]::IsNullOrWhiteSpace($Thumbprint)) {
        if ($RequireSigned) { throw 'A trusted Lotus ERP code-signing certificate is required.' }
        Write-Warning 'Unsigned build. Windows may show Unknown Publisher.'
        return
    }
    $Thumbprint = $Thumbprint.Replace(' ', '').ToUpperInvariant()
    if ($Thumbprint -notmatch '^[A-F0-9]{40}$') { throw 'Invalid signing certificate thumbprint.' }
    if ($TimestampUrl -notmatch '^https?://[a-zA-Z0-9.-]+(:[0-9]+)?(/[a-zA-Z0-9._/-]*)?$') {
        throw 'Set LOTUS_TIMESTAMP_URL to the RFC 3161 timestamp URL from your certificate provider.'
    }
    $store = 'CurrentUser'
    $certificate = $null
    foreach ($location in 'CurrentUser', 'LocalMachine') {
        $certificate = Get-ChildItem -Path "Cert:\$location\My" -CodeSigningCert |
            Where-Object { $_.Thumbprint -eq $Thumbprint -and $_.HasPrivateKey } |
            Select-Object -First 1
        if ($certificate) { $store = $location; break }
    }
    if (-not $certificate) { throw 'The signing certificate and private key are unavailable.' }
    $name = $certificate.GetNameInfo([System.Security.Cryptography.X509Certificates.X509NameType]::SimpleName, $false)
    if ($name -cne 'Lotus ERP' -or -not $certificate.Verify()) {
        throw 'The certificate must be trusted, current and issued to Lotus ERP.'
    }
    $kits = Join-Path ${env:ProgramFiles(x86)} 'Windows Kits\10\bin'
    $tool = Get-ChildItem -Path "$kits\*\x64\signtool.exe" -File |
        Sort-Object FullName -Descending | Select-Object -First 1
    if (-not $tool) { throw 'Install the Windows SDK signing tools.' }
    $arguments = @('sign', '/fd', 'SHA256', '/sha1', $Thumbprint, '/tr', $TimestampUrl, '/td', 'SHA256')
    if ($store -eq 'LocalMachine') { $arguments += '/sm' }
    [pscustomobject]@{ Tool = $tool.FullName; Arguments = $arguments; Thumbprint = $Thumbprint }
}

function Assert-LotusSignature {
    param([string]$Path, $Signing)
    $signature = Get-AuthenticodeSignature -LiteralPath $Path
    if ($signature.Status -ne 'Valid' -or
        $signature.SignerCertificate.Thumbprint -ne $Signing.Thumbprint -or
        -not $signature.TimeStamperCertificate) {
        throw "The signed file did not pass publisher and timestamp verification. $Path"
    }
}

function Set-LotusApplicationSignature {
    param([string]$Path, $Signing)
    $arguments = $Signing.Arguments
    & $Signing.Tool @arguments $Path
    if ($LASTEXITCODE -ne 0) { throw 'Signing the Windows application failed.' }
    Assert-LotusSignature -Path $Path -Signing $Signing
}
