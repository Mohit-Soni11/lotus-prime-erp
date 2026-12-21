$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..\..')).Path
. (Join-Path $root 'installer\scripts\release_payload.ps1')

$runId = [Guid]::NewGuid().ToString('N')
$testRoot = Join-Path $root "tmp\payload-$runId"
$assets = Join-Path $testRoot 'data\flutter_assets'
[void][IO.Directory]::CreateDirectory($assets)
try {
    [IO.File]::WriteAllText((Join-Path $assets 'FontManifest.json'), '[]')
    Assert-LotusReleasePayload -Directory $testRoot
    $fixtures = @('shop.sqlite', 'erp.db-wal', 'shop.sqlite3-shm', 'copy.lotusbackup',
        'invoice.PDF', 'orders.csv', 'rates.xlsx', 'email-recovery.json',
        'google-drive.local.json', 'logs.zip', 'storage-root.txt', 'storage-transfer.json',
        'storage-migration.txt', 'storage-id.txt', 'company.pfx')
    foreach ($name in $fixtures) {
        $file = Join-Path $assets $name
        [IO.File]::WriteAllText($file, 'fixture')
        $blocked = $false
        try { Assert-LotusReleasePayload -Directory $testRoot }
        catch {
            if (-not $_.Exception.Message.Contains($file)) { throw }
            $blocked = $true
        }
        if (-not $blocked) { throw "Release validation allowed $name." }
        Remove-Item -LiteralPath $file -Force
    }
    $icon = [IO.File]::ReadAllBytes((Join-Path $root 'windows\runner\resources\app_icon.ico'))
    $sizes = @(16, 20, 24, 32, 40, 48, 64, 128, 256)
    if ([BitConverter]::ToUInt16($icon, 4) -ne $sizes.Count) { throw 'Missing icon frames.' }
    for ($i = 0; $i -lt $sizes.Count; $i++) {
        $entry = 6 + 16 * $i
        $offset = [BitConverter]::ToUInt32($icon, $entry + 12)
        $length = [BitConverter]::ToUInt32($icon, $entry + 8)
        if ($icon[$entry] -ne ($sizes[$i] % 256) -or $icon[$entry + 1] -ne $icon[$entry] -or
            $offset + $length -gt $icon.Length -or $icon[$offset] -ne 137) {
            throw "Invalid Windows icon at size $($sizes[$i])."
        }
    }
    Write-Output "PASS. Clean payload accepted, $($fixtures.Count) prohibited files blocked and $($sizes.Count) Windows icon frames verified."
} finally {
    $expected = [IO.Path]::GetFullPath((Join-Path $root "tmp\payload-$runId"))
    if ((Resolve-Path -LiteralPath $testRoot).Path -ne $expected) { throw 'Unexpected fixture location.' }
    Remove-Item -LiteralPath $testRoot -Recurse -Force
}
