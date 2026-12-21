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

procedure RemoveBackupSchedule;
var
  Profile, StorageId, Marker: String;
  Code: Integer;
  Lines: TArrayOfString;
begin
  Profile := ExpandConstant('{localappdata}\{#ProductName}');
  if not FileExists(Profile + '\storage-id.txt') then Exit;
  if HasLinkedAncestor(Profile) then Exit;
  try
    StorageId := ReadStorageIdentity(Profile);
    Marker := Profile + '\Backups\scheduled-' + StorageId + '.enabled';
    if not FileExists(Marker) or HasLinkedAncestor(Marker) then Exit;
    if not LoadStringsFromFile(Marker, Lines) or (GetArrayLength(Lines) <> 1) then Exit;
    if CompareText(Trim(Lines[0]), ExpandConstant('{app}\Application\lotus_erp.exe')) <> 0 then Exit;
    if Exec(ExpandConstant('{sys}\schtasks.exe'),
        '/Delete /TN "Lotus ERP Backup ' + StorageId + '" /F',
        '', SW_HIDE, ewWaitUntilTerminated, Code) and (Code = 0) then
      DeleteFile(Marker)
    else
      Log('Could not remove the Lotus ERP scheduled backup task.');
  except
    Log('Scheduled backup registration was not verified.');
  end;
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if EraseLocalRecords and (CurUninstallStep = usUninstall) then
    CheckConfirmedPlan(ConfirmedPlan);
  if CurUninstallStep <> usPostUninstall then Exit;
  RemoveBackupSchedule;
  if EraseLocalRecords then RemoveLocalRecords(ConfirmedPlan);
  try
    RemoveOwnedCache(ManagedCacheRoot);
  except
    Log('Cache cleanup skipped. ' + GetExceptionMessage);
  end;
end;
