# Apply the same checks before cleaning generated output and before packaging.
function Assert-LotusReleasePayload {
    param([Parameter(Mandatory)][string]$Directory)

    $blockedExtensions = @(
        '.db', '.db3', '.sqlite', '.sqlite3', '.lotusbackup', '.bak',
        '.pdf', '.csv', '.xls', '.xlsx', '.ods', '.zip', '.7z', '.log',
        '.lock', '.env', '.pfx', '.pem'
    )
    $blockedNames = @(
        'google-drive.local.json', 'email-recovery.json', 'storage-choice.txt',
        'storage-layout.json', 'storage-root.txt', '.lotus-storage-id',
        'storage-migration.txt', 'storage-transfer.json', 'storage-id.txt',
        'storage-layout.pending.json', 'backup-complete.txt'
    )
    $unexpected = Get-ChildItem -LiteralPath $Directory -File -Recurse -Force -ErrorAction Stop |
        Where-Object {
            $_.Extension -in $blockedExtensions -or $_.Name -in $blockedNames -or
            $_.Name -match '\.(?:db3?|sqlite3?)-(?:wal|shm|journal)$' -or
            $_.FullName.Substring($Directory.Length) -match '[\\/](?:tests?|DevelopmentBackups|Lotus ERP Development|Debug|Backups|IssuedInvoices|Business Data|Lotus ERP Data|Recovery|Lotus ERP Cache|\.transfer-[^\\/]+)[\\/]'
        } | Select-Object -First 1
    if ($unexpected) {
        throw "Release stopped to protect business or development files. Review $($unexpected.FullName)."
    }
}
