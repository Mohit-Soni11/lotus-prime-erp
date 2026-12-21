function EmptyOrNew(const Folder: String): Boolean;
var
  Entry: TFindRec;
begin
  Result := False;
  if FileExists(Folder) then Exit;
  if not DirExists(Folder) then
  begin
    Result := True;
    Exit;
  end;
  if not FindFirst(Folder, Entry) then Exit;
  try
    if (Entry.Attributes and FILE_ATTRIBUTE_REPARSE_POINT) <> 0 then Exit;
  finally
    FindClose(Entry);
  end;
  if not FindFirst(AddBackslash(Folder) + '*', Entry) then Exit;
  try
    repeat
      if (Entry.Name <> '.') and (Entry.Name <> '..') then Exit;
    until not FindNext(Entry);
    Result := True;
  finally
    FindClose(Entry);
  end;
end;

function HasLinkedAncestor(const Path: String): Boolean;
var
  Folder, Parent: String;
  Entry: TFindRec;
begin
  Result := True;
  Folder := RemoveBackslashUnlessRoot(ExpandFileName(Path));
  while Length(Folder) > 3 do
  begin
    if DirExists(Folder) then
    begin
      if not FindFirst(Folder, Entry) then Exit;
      try
        if (Entry.Attributes and FILE_ATTRIBUTE_REPARSE_POINT) <> 0 then Exit;
      finally
        FindClose(Entry);
      end;
    end;
    Parent := ExtractFileDir(Folder);
    if CompareText(Folder, Parent) = 0 then Exit;
    Folder := Parent;
  end;
  Result := False;
end;

function UninstallDirectory(Param: String): String;
begin
  Result := ExpandConstant('{app}\Application');
  { Reuse the original removal log so Standard also cleans up flat program files. }
  if IsUpgrade and FileExists(ExpandConstant('{app}\unins000.dat')) and
      FileExists(ExpandConstant('{app}\unins000.exe')) then
    Result := ExpandConstant('{app}');
end;

function ValidateLocation(const AppDir: String): String;
var
  Root, ProgramDir, ExistingDir: String;
begin
  Result := '';
  ProgramDir := AddBackslash(AppDir) + 'Application';
  if HasLinkedAncestor(ProgramDir) or HasLinkedAncestor(BusinessFolder(AppDir)) or
     HasLinkedAncestor(AddBackslash(AppDir) + 'Recovery') then
  begin
    Result := 'Choose a local folder without symbolic links or junctions.';
    Exit;
  end;
  Root := BusinessFolder(AppDir);
  if (ExtractFileDrive(AppDir) = '') or (Length(AppDir) <= 3) or
     (DriveKind(AddBackslash(ExtractFileDrive(AppDir))) <> 3) or
     not DirExists(AddBackslash(ExtractFileDrive(AppDir))) then
  begin
    Result := 'Choose an available local drive.';
    Exit;
  end;
  if IsWithin(AppDir, ExpandConstant('{win}')) or
     IsWithin(AppDir, ExpandConstant('{commonpf}')) or
     IsWithin(AppDir, ExpandConstant('{commonpf32}')) or
     IsWithin(AppDir, ExpandConstant('{userappdata}')) or
     IsWithin(AppDir, ExpandConstant('{localappdata}\{#ProductName}')) or
     ((GetEnv('TEMP') <> '') and IsWithin(AppDir, GetEnv('TEMP'))) or
     ((GetEnv('TMP') <> '') and IsWithin(AppDir, GetEnv('TMP'))) then
  begin
    Result := 'Choose a location outside protected Windows, settings and temporary folders.';
    Exit;
  end;
  if IsUpgrade then
  begin
    if not RegQueryStringValue(HKCU,
      'Software\Microsoft\Windows\CurrentVersion\Uninstall\{#ProductId}_is1',
      'InstallLocation', ExistingDir) or
      (CompareText(AddBackslash(ExistingDir), AddBackslash(AppDir)) <> 0) then
      Result := 'Update must use the existing installation folder.'
    else if not EmptyOrNew(ProgramDir) and
      not (FileExists(AddBackslash(ProgramDir) + 'lotus_erp.exe') and
           FileExists(AddBackslash(UninstallDirectory('')) + 'unins000.dat')) then
      Result := 'The Application folder is occupied by unrecognized files.'
    else if not DirExists(DataRoot) and not EmptyOrNew(Root) then
      Result := 'Existing business records were found without matching storage settings.';
    Exit;
  end;
  if not RetainDataLocation and not EmptyOrNew(AppDir + ' Data') then
  begin
    Result := 'Existing records were found beside the selected folder. Recover their original settings before installing here.';
    Exit;
  end;
  if not EmptyOrNew(AppDir) and not
     (RetainDataLocation and (CompareText(Root, DataRoot) = 0) and
      ManagedStorageMatches(Root) and EmptyOrNew(AddBackslash(AppDir) + 'Application')) then
  begin
    Result := 'The application folder is already in use. Choose another folder to keep its files safe.';
    Exit;
  end;
  if RetainDataLocation then Exit;
  if not EmptyOrNew(Root) then
    Result := 'The business data folder is already in use or unavailable. Choose a different parent folder to protect existing files.';
end;
