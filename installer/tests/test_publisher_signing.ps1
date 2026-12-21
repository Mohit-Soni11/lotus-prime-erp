$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
. (Join-Path $PSScriptRoot '..\scripts\publisher_signing.ps1')

function Assert-SigningRejected([scriptblock]$Check, [string]$Expected) {
    try { & $Check } catch {
        if ($_.Exception.Message -notlike $Expected) { throw }
        return
    }
    throw 'Invalid signing configuration was accepted.'
}

Assert-SigningRejected { Get-LotusSigningConfiguration -Thumbprint '' -RequireSigned } 'A trusted*'
Assert-SigningRejected { Get-LotusSigningConfiguration -Thumbprint 'not a certificate' } 'Invalid signing*'
Assert-SigningRejected { Get-LotusSigningConfiguration -Thumbprint ('0' * 40) -TimestampUrl 'file:///test' } 'Set LOTUS_TIMESTAMP_URL*'
Assert-SigningRejected { Get-LotusSigningConfiguration -Thumbprint ('0' * 40) -TimestampUrl 'https://example.invalid/' } 'The signing certificate*'
if ($null -ne (Get-LotusSigningConfiguration -Thumbprint '' -WarningAction SilentlyContinue)) {
    throw 'An unsigned build must not be described as signed.'
}
Write-Output 'PASS. Signing enforces the certificate, timestamp service and private key requirements.'
