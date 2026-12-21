#include "cache_cleanup.iss"

function ManagedCacheRoot: String;
var
  TempRoot: String;
begin
#ifdef InstallerCacheTestRoot
  Result := '{#InstallerCacheTestRoot}';
#else
  TempRoot := GetEnv('TEMP');
  if TempRoot = '' then TempRoot := GetEnv('TMP');
  if TempRoot = '' then
    Result := ''
  else
    Result := AddBackslash(TempRoot) + 'Lotus ERP Cache';
#endif
end;

function InitializeUninstall: Boolean;
begin
  Result := FindWindowByWindowName('{#ProductName}') = 0;
  if not Result and not UninstallSilent then
    MsgBox('Close {#ProductName} before uninstalling. Your business records and backups will be kept.',
      mbInformation, MB_OK);
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if CurUninstallStep <> usPostUninstall then Exit;
  { Inno removes its recorded program files. Never traverse the shop or backups. }
  try
    RemoveOwnedCache(ManagedCacheRoot);
  except
    Log('Cache cleanup skipped. ' + GetExceptionMessage);
  end;
end;
