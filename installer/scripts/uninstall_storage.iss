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

#include "removal_plan.iss"
#include "removal_dialog.iss"
#include "remove_local_records.iss"

var
  EraseLocalRecords: Boolean;
  ConfirmedPlan: TRemovalPlan;

function InitializeUninstall: Boolean;
var
  Choice: Integer;
begin
  EraseLocalRecords := False;
  Result := False;
  if FindWindowByWindowName('{#ProductName}') <> 0 then
  begin
    if not UninstallSilent then
      MsgBox('Close {#ProductName} before uninstalling.', mbInformation, MB_OK);
    Exit;
  end;
  if UninstallSilent then
  begin
    Result := True;
    Exit;
  end;
  Choice := SelectUninstallMode;
  if Choice = IDYES then
  begin
    Result := True;
    Exit;
  end;
  if Choice <> IDNO then Exit;
  try
    ConfirmedPlan := BuildRemovalPlan;
    if not ConfirmFullRemoval(ConfirmedPlan) then Exit;
    CheckConfirmedPlan(ConfirmedPlan);
    EraseLocalRecords := True;
    Result := True;
  except
    MsgBox('Full uninstall stopped. No files have been removed.' + #13#10 + #13#10 +
      GetExceptionMessage + #13#10 + #13#10 +
      'Choose Standard to remove only the application.', mbError, MB_OK);
  end;
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if EraseLocalRecords and (CurUninstallStep = usUninstall) then
    CheckConfirmedPlan(ConfirmedPlan);
  if CurUninstallStep <> usPostUninstall then Exit;
  if EraseLocalRecords then RemoveLocalRecords(ConfirmedPlan);
  try
    RemoveOwnedCache(ManagedCacheRoot);
  except
    Log('Cache cleanup skipped. ' + GetExceptionMessage);
  end;
end;
