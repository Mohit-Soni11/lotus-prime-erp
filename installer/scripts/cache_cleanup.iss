function CacheFileRecognized(const Category, Name: String): Boolean;
var
  Extension: String;
begin
  Extension := Lowercase(ExtractFileExt(Name));
  Result :=
    ((Category = 'Shares') and (Extension = '.pdf')) or
    ((Category = 'ImageEdits') and (Lowercase(Copy(Name, 1, 5)) = 'crop_') and
     (Extension = '.png')) or
    ((Category = 'CloudDownloads') and ((Extension = '.lotusbackup') or
      ((Extension = '.pending') and
       (Lowercase(ExtractFileExt(ChangeFileExt(Name, ''))) = '.lotusbackup'))));
end;

procedure RemoveCacheSession(const Category, Folder: String);
var
  Entry: TFindRec;
  Files: TArrayOfString;
  Count, I: Integer;
begin
  Count := 0;
  if HasLinkedAncestor(Folder) then Exit;
  if not FindFirst(AddBackslash(Folder) + '*', Entry) then Exit;
  try
    repeat
      if (Entry.Name <> '.') and (Entry.Name <> '..') then
      begin
        if ((Entry.Attributes and (FILE_ATTRIBUTE_REPARSE_POINT or
            FILE_ATTRIBUTE_DIRECTORY)) <> 0) or
           not CacheFileRecognized(Category, Entry.Name) then Exit;
        SetArrayLength(Files, Count + 1);
        Files[Count] := AddBackslash(Folder) + Entry.Name;
        Count := Count + 1;
      end;
    until not FindNext(Entry);
  finally
    FindClose(Entry);
  end;
  for I := 0 to Count - 1 do
    if not DeleteFile(Files[I]) then Log('Temporary file in use. Skipping cleanup.');
  RemoveDir(Folder);
end;

procedure RemoveCacheCategory(const Root, Category: String);
var
  Folder, Prefix: String;
  Entry: TFindRec;
begin
  Folder := AddBackslash(Root) + Category;
  Prefix := 'session_lotus_v1_';
  if not DirExists(Folder) or HasLinkedAncestor(Folder) then Exit;
  if not FindFirst(AddBackslash(Folder) + Prefix + '*', Entry) then Exit;
  try
    repeat
      if ((Entry.Attributes and FILE_ATTRIBUTE_DIRECTORY) <> 0) and
         ((Entry.Attributes and FILE_ATTRIBUTE_REPARSE_POINT) = 0) and
         (Copy(Entry.Name, 1, Length(Prefix)) = Prefix) then
        RemoveCacheSession(Category, AddBackslash(Folder) + Entry.Name);
    until not FindNext(Entry);
  finally
    FindClose(Entry);
  end;
  RemoveDir(Folder);
end;

procedure RemoveOwnedCache(const Root: String);
begin
  if (Root = '') or not DirExists(Root) or HasLinkedAncestor(Root) then Exit;
  RemoveCacheCategory(Root, 'Shares');
  RemoveCacheCategory(Root, 'ImageEdits');
  RemoveCacheCategory(Root, 'CloudDownloads');
  RemoveDir(Root);
end;
