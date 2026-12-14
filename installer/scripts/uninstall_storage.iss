var
  EraseBusinessData: Boolean;
  UninstallDataRoot: String;

function ManagedCacheRoot: String;
var
  TempRoot: String;
begin
#ifdef InstallerCacheTestRoot
  Result := '{#InstallerCacheTestRoot}';
#else
#ifdef InstallerUninstallTestMode
  Result := '';
#else
  TempRoot := GetEnv('TEMP');
  if TempRoot = '' then TempRoot := GetEnv('TMP');
  if TempRoot = '' then
    Result := ''
  else
    Result := AddBackslash(TempRoot) + 'Lotus ERP Cache';
#endif
#endif
end;

procedure CheckTreeForLinks(const Root: String);
var
  Entry: TFindRec;
  Child: String;
begin
  if not DirExists(Root) then Exit;
  if FindFirst(Root, Entry) then
  begin
    try
      if (Entry.Attributes and FILE_ATTRIBUTE_REPARSE_POINT) <> 0 then
        RaiseException('A linked folder needs manual review: ' + Root);
    finally
      FindClose(Entry);
    end;
  end;
  if FindFirst(AddBackslash(Root) + '*', Entry) then
  begin
    try
      repeat
        if (Entry.Name <> '.') and (Entry.Name <> '..') then
        begin
          Child := AddBackslash(Root) + Entry.Name;
          if (Entry.Attributes and FILE_ATTRIBUTE_REPARSE_POINT) <> 0 then
            RaiseException('A linked file or folder needs manual review: ' + Child);
          if (Entry.Attributes and FILE_ATTRIBUTE_DIRECTORY) <> 0 then
            CheckTreeForLinks(Child);
        end;
      until not FindNext(Entry);
    finally
      FindClose(Entry);
    end;
  end;
end;

function SafeBusinessRoot(const Root: String): Boolean;
var
  LegacyRoot, AppDataRoot: String;
  IsLegacy, IsManaged: Boolean;
begin
  LegacyRoot := ExpandConstant('{localappdata}\{#ProductName}\Data');
  AppDataRoot := ExpandConstant('{localappdata}\{#ProductName}');
  IsLegacy := not FileExists(AddBackslash(AppDataRoot) + 'storage-layout.json') and
    (CompareText(ExpandFileName(Root), ExpandFileName(LegacyRoot)) = 0);
  IsManaged := ManagedStorageMatches(Root);
  Result := (Root <> '') and (ExtractFileDrive(Root) <> '') and
    (CompareText(AddBackslash(ExpandFileName(Root)),
      AddBackslash(ExtractFileDrive(Root) + '\')) <> 0) and
    not IsWithin(AppDataRoot, Root) and
    not IsWithin(ExpandConstant('{app}'), Root) and
    (IsLegacy or IsManaged);
end;

function IsStorageMetadata(const Name: String): Boolean;
begin
  Result := (CompareText(Name, 'storage-choice.txt') = 0) or
    (CompareText(Name, 'storage-root.txt') = 0) or
    (CompareText(Name, 'storage-id.txt') = 0) or
    (CompareText(Name, 'storage-layout.json') = 0) or
    (CompareText(Name, 'storage-layout.json.previous') = 0) or
    (CompareText(Name, 'storage-layout.json.pending') = 0) or
    (CompareText(Name, 'storage-layout.pending.json') = 0) or
    (CompareText(Name, 'storage-layout.pending.json.previous') = 0) or
    (CompareText(Name, 'storage-layout.pending.json.pending') = 0);
end;

procedure VerifyAppDataContents;
var
  Root, LegacyRoot: String;
  Entry: TFindRec;
  Allowed: Boolean;
begin
  Root := ExpandConstant('{localappdata}\{#ProductName}');
  LegacyRoot := AddBackslash(Root) + 'Data';
  if not DirExists(Root) then Exit;
  if not FindFirst(AddBackslash(Root) + '*', Entry) then Exit;
  try
    repeat
      if (Entry.Name <> '.') and (Entry.Name <> '..') then
      begin
        if (Entry.Attributes and FILE_ATTRIBUTE_DIRECTORY) <> 0 then
          Allowed := (CompareText(Entry.Name, 'Backups') = 0) or
            (CompareText(Entry.Name, 'DevelopmentBackups') = 0) or
            ((CompareText(Entry.Name, 'Data') = 0) and
             (CompareText(ExpandFileName(UninstallDataRoot),
               ExpandFileName(LegacyRoot)) = 0))
        else
          Allowed := IsStorageMetadata(Entry.Name);
        if not Allowed then
          RaiseException('Unexpected file or folder in ' + Root + ': ' + Entry.Name +
            '. Full uninstall has not erased business data.');
      end;
    until not FindNext(Entry);
  finally
    FindClose(Entry);
  end;
end;

procedure VerifyRoamingContents;
var
  Root: String;
  Entry: TFindRec;
begin
  Root := ExpandConstant('{userappdata}\{#ProductName}');
  if not DirExists(Root) then Exit;
  if not FindFirst(AddBackslash(Root) + '*', Entry) then Exit;
  try
    repeat
      if (Entry.Name <> '.') and (Entry.Name <> '..') and
         ((CompareText(Entry.Name, '{#ProductName}') <> 0) or
          ((Entry.Attributes and FILE_ATTRIBUTE_DIRECTORY) = 0)) then
        RaiseException('Unexpected settings file or folder in ' + Root + ': ' +
          Entry.Name + '. Full uninstall has not erased business data.');
    until not FindNext(Entry);
  finally
    FindClose(Entry);
  end;
end;

procedure VerifyFullUninstall;
begin
  UninstallDataRoot := DataRoot;
  if not SafeBusinessRoot(UninstallDataRoot) then
    RaiseException('The business-data folder cannot be safely identified.');
  if FileExists(UninstallDataRoot) or
     FileExists(ExpandConstant('{localappdata}\{#ProductName}\Backups')) or
     FileExists(SettingsRoot) then
    RaiseException('A managed folder has been replaced by a file. Review it manually.');
  if FileExists(ExpandConstant('{localappdata}\{#ProductName}\storage-layout.json')) and
     not DirExists(UninstallDataRoot) then
    RaiseException('Reconnect the selected business-data drive before Full uninstall.');
  CheckTreeForLinks(UninstallDataRoot);
  CheckTreeForLinks(ExpandConstant('{localappdata}\{#ProductName}'));
  CheckTreeForLinks(ExpandConstant('{userappdata}\{#ProductName}'));
  if ManagedCacheRoot <> '' then CheckTreeForLinks(ManagedCacheRoot);
  VerifyAppDataContents;
  VerifyRoamingContents;
end;

function InitializeUninstall: Boolean;
var
  Answer: Integer;
  Description: String;
  Labels: TArrayOfString;
begin
  Result := True;
  EraseBusinessData := False;
  if UninstallSilent then
  begin
#ifdef InstallerUninstallTestMode
    VerifyFullUninstall;
    EraseBusinessData := True;
#endif
    Exit;
  end;

  Description := 'Standard removes the program and keeps your business records for reinstall.' + #13#10 +
    'Full also erases Lotus ERP-managed local data, backups, settings and sign-in tokens. ' +
    'Cloud backups and PDFs you exported outside Lotus ERP data folders are kept.';
  SetArrayLength(Labels, 3);
  Labels[0] := '&Standard - keep data';
  Labels[1] := '&Full - erase local data';
  Labels[2] := '&Cancel';
  Answer := TaskDialogMsgBox('Choose uninstall type', Description,
    mbConfirmation, MB_YESNOCANCEL, Labels, 0);
  if Answer = IDCANCEL then
  begin
    Result := False;
    Exit;
  end;
  if Answer <> IDNO then Exit;

  try
    VerifyFullUninstall;
  except
    MsgBox('Full uninstall stopped: ' + GetExceptionMessage + #13#10 +
      'Choose Standard uninstall if you want to keep the data.', mbError, MB_OK);
    Result := False;
    Exit;
  end;

  SetArrayLength(Labels, 2);
  Labels[0] := '&Erase local data';
  Labels[1] := '&Keep local data';
  Answer := TaskDialogMsgBox('Erase all local Lotus ERP records?',
    'Data folder: ' + UninstallDataRoot + #13#10 +
    'Local backups: ' + ExpandConstant('{localappdata}\{#ProductName}\Backups') + #13#10 +
    'Legacy development backups: ' + ExpandConstant('{localappdata}\{#ProductName}\DevelopmentBackups') + #13#10 +
    'Temporary cache: ' + ManagedCacheRoot + #13#10 +
    'Settings: ' + SettingsRoot + #13#10 + #13#10 +
    'This cannot be undone. Create and verify any backup you need before continuing.',
    mbConfirmation, MB_YESNO, Labels, 0);
  EraseBusinessData := Answer = IDYES;
  Result := EraseBusinessData;
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  AppDataRoot, BackupRoot, LegacyDevelopmentRoot, RoamingRoot, CacheRoot: String;
begin
  if (CurUninstallStep <> usPostUninstall) or not EraseBusinessData then Exit;
  AppDataRoot := ExpandConstant('{localappdata}\{#ProductName}');
  BackupRoot := AddBackslash(AppDataRoot) + 'Backups';
  LegacyDevelopmentRoot := AddBackslash(AppDataRoot) + 'DevelopmentBackups';
  RoamingRoot := ExpandConstant('{userappdata}\{#ProductName}');
  CacheRoot := ManagedCacheRoot;

  if DirExists(UninstallDataRoot) and
     not DelTree(UninstallDataRoot, True, True, True) then
    RaiseException('Could not remove the business-data folder: ' + UninstallDataRoot);
  if DirExists(BackupRoot) and not DelTree(BackupRoot, True, True, True) then
    RaiseException('Could not remove local backups: ' + BackupRoot);
  if DirExists(LegacyDevelopmentRoot) and
     not DelTree(LegacyDevelopmentRoot, True, True, True) then
    RaiseException('Could not remove legacy development backups: ' + LegacyDevelopmentRoot);
  if DirExists(SettingsRoot) and not DelTree(SettingsRoot, True, True, True) then
    RaiseException('Could not remove local settings: ' + SettingsRoot);
  if (CacheRoot <> '') and DirExists(CacheRoot) and
     not DelTree(CacheRoot, True, True, True) then
    RaiseException('Could not remove temporary cache: ' + CacheRoot);
  DeleteFile(AddBackslash(AppDataRoot) + 'storage-choice.txt');
  DeleteFile(AddBackslash(AppDataRoot) + 'storage-root.txt');
  DeleteFile(AddBackslash(AppDataRoot) + 'storage-id.txt');
  DeleteFile(AddBackslash(AppDataRoot) + 'storage-layout.json');
  DeleteFile(AddBackslash(AppDataRoot) + 'storage-layout.json.previous');
  DeleteFile(AddBackslash(AppDataRoot) + 'storage-layout.json.pending');
  DeleteFile(AddBackslash(AppDataRoot) + 'storage-layout.pending.json');
  DeleteFile(AddBackslash(AppDataRoot) + 'storage-layout.pending.json.previous');
  DeleteFile(AddBackslash(AppDataRoot) + 'storage-layout.pending.json.pending');
  if DirExists(AppDataRoot) and not RemoveDir(AppDataRoot) then
    RaiseException('Other files remain in ' + AppDataRoot + '. Review them manually.');
  if DirExists(RoamingRoot) and not RemoveDir(RoamingRoot) then
    RaiseException('Other files remain in ' + RoamingRoot + '. Review them manually.');
end;
