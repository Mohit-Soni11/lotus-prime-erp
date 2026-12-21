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

function ValidateLocation(const AppDir: String): String;
var
  Root: String;
begin
  Result := '';
  if IsUpgrade then Exit;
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
  if not EmptyOrNew(AppDir) then
  begin
    Result := 'The application folder is already in use. Choose another folder to keep its files safe.';
    Exit;
  end;
  if RetainDataLocation then Exit;
  if IsWithin(Root, AppDir) or IsWithin(AppDir, Root) or not EmptyOrNew(Root) then
    Result := 'The business data folder is already in use or unavailable. Choose a different parent folder to protect existing files.';
end;
