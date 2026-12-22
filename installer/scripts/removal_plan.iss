{ Only names owned by this installation can enter the removal plan. }
type
  TRemovalPlan = record
    Identity, Business, Recovery, Backups, Settings, Profile, Cache: String;
  end;

function OpenForRemovalCheck(Path: String; Access, Share, Security,
  Disposition, Flags, Template: LongWord): Integer;
  external 'CreateFileW@kernel32.dll stdcall uninstallonly';

function CloseRemovalCheck(Handle: Integer): Boolean;
  external 'CloseHandle@kernel32.dll stdcall uninstallonly';

function SamePath(const A, B: String): Boolean;
begin
  Result := CompareText(RemoveBackslashUnlessRoot(A), RemoveBackslashUnlessRoot(B)) = 0;
end;

procedure RequireRemovableFile(const Path: String);
var
  Handle: Integer;
begin
  { Check for locked files and missing delete rights without changing any file. }
  Handle := OpenForRemovalCheck(Path, $10000, 0, 0, 3, $00200000, 0);
  if Handle = -1 then
    RaiseException('Close programs using this file and check its permissions:' + #13#10 + Path);
  CloseRemovalCheck(Handle);
end;

procedure CheckRemovalTree(const Root: String);
var
  Entry: TFindRec;
  Child: String;
begin
  if (Root = '') or not DirExists(Root) or HasLinkedAncestor(Root) then
    RaiseException('A folder is missing, linked or inaccessible:' + #13#10 + Root);
  if not FindFirst(AddBackslash(Root) + '*', Entry) then
    RaiseException('Cannot inspect the folder:' + #13#10 + Root);
  try
    repeat
      if (Entry.Name <> '.') and (Entry.Name <> '..') then
      begin
        Child := AddBackslash(Root) + Entry.Name;
        if (Entry.Attributes and FILE_ATTRIBUTE_REPARSE_POINT) <> 0 then
          RaiseException('Linked files or folders cannot be removed:' + #13#10 + Child);
        if (Entry.Attributes and FILE_ATTRIBUTE_DIRECTORY) <> 0 then
          CheckRemovalTree(Child)
        else
        begin
          if (Entry.Attributes and FILE_ATTRIBUTE_READONLY) <> 0 then
            RaiseException('Read-only file needs review:' + #13#10 + Child);
          RequireRemovableFile(Child);
        end;
      end;
    until not FindNext(Entry);
  finally
    FindClose(Entry);
  end;
end;

function ReadStorageIdentity(const Profile: String): String;
var
  Lines: TArrayOfString;
  I: Integer;
begin
  if not LoadStringsFromFile(AddBackslash(Profile) + 'storage-id.txt', Lines) or
     (GetArrayLength(Lines) <> 1) then
    RaiseException('The installation ID is missing.');
  Result := Trim(Lines[0]);
  if (Length(Result) < 16) or (Length(Result) > 64) then
    RaiseException('The installation ID is invalid.');
  for I := 1 to Length(Result) do
    if Pos(Result[I], '0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_-') = 0 then
      RaiseException('The installation ID is invalid.');
end;

function IsStorageHint(const Name: String): Boolean;
begin
  Result := (CompareText(Name, 'storage-root.txt') = 0) or
    (CompareText(Name, 'storage-id.txt') = 0) or
    (CompareText(Name, 'storage-layout.json') = 0) or
    (CompareText(Name, 'storage-choice.txt') = 0);
end;

procedure CheckProfile(const Profile, Business: String);
var
  Entry: TFindRec;
  Path: String;
begin
  if not DirExists(Profile) or HasLinkedAncestor(Profile) or
     not FindFirst(AddBackslash(Profile) + '*', Entry) then
    RaiseException('Cannot verify the local storage profile.');
  try
    repeat
      if (Entry.Name <> '.') and (Entry.Name <> '..') then
      begin
        Path := AddBackslash(Profile) + Entry.Name;
        if (Entry.Attributes and FILE_ATTRIBUTE_REPARSE_POINT) <> 0 then
          RaiseException('A linked storage entry needs review:' + #13#10 + Path);
        if (Entry.Attributes and FILE_ATTRIBUTE_DIRECTORY) <> 0 then
        begin
          if (CompareText(Entry.Name, 'Backups') <> 0) and
             (CompareText(Entry.Name, 'DevelopmentBackups') <> 0) and
             not SamePath(Path, Business) then
            RaiseException('Unexpected storage folder:' + #13#10 + Path);
        end
        else if IsStorageHint(Entry.Name) then RequireRemovableFile(Path)
        else RaiseException('An incomplete transfer or unrecognized file needs review:' + #13#10 + Path);
      end;
    until not FindNext(Entry);
  finally
    FindClose(Entry);
  end;
end;

function ExistingRemovalFolder(const Folder: String): String;
begin
  Result := '';
  if FileExists(Folder) or HasLinkedAncestor(Folder) then
    RaiseException('Invalid or linked folder:' + #13#10 + Folder);
  if DirExists(Folder) then Result := Folder;
end;

{ The roaming profile can also contain a development database. Never remove
  this directory recursively or infer ownership of arbitrary subfolders. }
procedure ProcessSettings(const Root: String; Erase: Boolean);
var
  Entry: TFindRec;
  FileName, Path: String;
begin
  if Root = '' then Exit;
  { Debug and release currently share a Windows vault. Deleting it would
    also remove the only local key for a separate project company's backups. }
  if (FileExists(AddBackslash(Root) + 'flutter_secure_storage.dat') or
      FileExists(AddBackslash(Root) + 'shared_preferences.json')) and
     (FileExists(AddBackslash(Root) + '{#ProductName}\Development\erp_master_db.db') or
      DirExists(ExpandConstant('{localappdata}\{#ProductName} Development\Backups\Local'))) then
    RaiseException('Full uninstall stopped. A project on this Windows profile shares backup keys or settings. Choose Standard uninstall to keep both sets of records safe.');
  if not DirExists(Root) or HasLinkedAncestor(Root) or
     not FindFirst(AddBackslash(Root) + '*', Entry) then
    RaiseException('Cannot verify the settings folder.');
  try
    repeat
      FileName := Lowercase(Entry.Name);
      if (FileName = 'shared_preferences.json') or
         (FileName = 'flutter_secure_storage.dat') or
         ((ExtractFileExt(FileName) = '.ttf') and
          ((Pos('inter_', FileName) = 1) or (Pos('manrope_', FileName) = 1) or
           (Pos('robotomono_', FileName) = 1))) then
      begin
        Path := AddBackslash(Root) + Entry.Name;
        if (Entry.Attributes and (FILE_ATTRIBUTE_REPARSE_POINT or
            FILE_ATTRIBUTE_DIRECTORY or FILE_ATTRIBUTE_READONLY)) <> 0 then
          RaiseException('Unsafe settings file:' + #13#10 + Path);
        RequireRemovableFile(Path);
        if Erase then
          if not DeleteFile(Path) then RaiseException('Cannot remove settings:' + #13#10 + Path);
      end;
    until not FindNext(Entry);
  finally
    FindClose(Entry);
  end;
  if Erase then RemoveDir(Root);
end;

function BuildRemovalPlan: TRemovalPlan;
var
  App, Legacy, Nested, Profile, Backup, Previous, Configured: String;
begin
  if FindWindowByWindowName('{#ProductName}') <> 0 then
    RaiseException('Close {#ProductName} before continuing.');
  App := ExpandConstant('{app}');
  Profile := ExpandConstant('{localappdata}\{#ProductName}');
  Backup := AddBackslash(Profile) + 'Backups';
  Legacy := AddBackslash(Profile) + 'Data';
  Nested := BusinessFolder(App);
  Result.Profile := Profile;
  Result.Cache := ManagedCacheRoot;
  Result.Identity := '';
  Result.Business := '';
  Result.Recovery := '';
  Result.Backups := ExistingRemovalFolder(Backup);
  Result.Settings := ExistingRemovalFolder(SettingsRoot);
  if HasLinkedAncestor(App) or HasLinkedAncestor(Profile) then
    RaiseException('Linked installation folders cannot be removed.');
  if FileExists(AddBackslash(Backup) + 'restore-pending.json') or
     FileExists(AddBackslash(Backup) + 'restore-journal.json') or
     FileExists(AddBackslash(Backup) + 'restore-cleanup-pending.json') then
    RaiseException('Finish the pending restore before removing local records.');

  if FileExists(AddBackslash(Profile) + 'storage-layout.json') then
  begin
    Configured := DataRoot;
    if not (SamePath(Configured, Nested) or SamePath(Configured, App + ' Data') or
            SamePath(Configured, Legacy)) then
      RaiseException('The registered data folder is outside this installation. Keep it for manual review.');
    if not DirExists(Configured) or HasLinkedAncestor(Configured) or
       not ManagedStorageMatches(Configured) then
      RaiseException('Reconnect the original data drive and check the storage ID.');
    Result.Identity := ReadStorageIdentity(Profile);
    Result.Business := Configured;
    Previous := ExpandConstant('{app}\Recovery\Previous-') + Result.Identity;
    Result.Recovery := ExistingRemovalFolder(Previous);
    if (Result.Recovery <> '') and not ManagedStorageMatches(Previous) then
      RaiseException('The migration recovery folder belongs to another installation.');
  end
  else if not FileExists(AddBackslash(Profile) + 'storage-choice.txt') or
          FileExists(AddBackslash(Profile) + 'storage-id.txt') or
          FileExists(AddBackslash(Profile) + 'storage-root.txt') or
          DirExists(Nested) or DirExists(App + ' Data') or DirExists(Legacy) or
          DirExists(ExpandConstant('{app}\Recovery')) then
    RaiseException('Storage identity is incomplete. Reopen the application to check your records.');

  CheckProfile(Profile, Result.Business);
  if Result.Business <> '' then CheckRemovalTree(Result.Business);
  if Result.Recovery <> '' then CheckRemovalTree(Result.Recovery);
  if Result.Backups <> '' then CheckRemovalTree(Result.Backups);
  ProcessSettings(Result.Settings, False);
end;
