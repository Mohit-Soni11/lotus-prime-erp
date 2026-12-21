var
  LocationPage: TWizardPage;
  DriveList, FolderList: TNewListBox;
  CurrentPath, ProgramPath, RecordsPath: TNewEdit;
  UpButton: TNewButton;
  FolderHint: TNewStaticText;
  CurrentParent: String;

function DriveKind(Path: String): Integer;
  external 'GetDriveTypeW@kernel32.dll stdcall';

function RetainDataLocation: Boolean;
begin
  Result := IsUpgrade or DirExists(DataRoot) or
    FileExists(ExpandConstant('{localappdata}\{#ProductName}\storage-layout.json')) or
    FileExists(ExpandConstant('{localappdata}\{#ProductName}\storage-root.txt'));
end;

function BusinessFolder(const ProgramFolder: String): String;
begin
  if RetainDataLocation then
    Result := DataRoot
  else if CompareText(ProgramFolder,
    ExpandConstant('{localappdata}\Programs\{#ProductName}')) = 0 then
    Result := ExpandConstant('{localappdata}\{#ProductName}\Data')
  else
    Result := RemoveBackslashUnlessRoot(ProgramFolder) + ' Data';
end;

function AppFolderFor(const Parent: String): String;
begin
  if CompareText(Parent, AddBackslash(ExpandConstant('{sd}'))) = 0 then
    Result := ExpandConstant('{localappdata}\Programs\{#ProductName}')
  else if CompareText(ExtractFileName(Parent), '{#ProductName}') = 0 then
    Result := Parent
  else
    Result := AddBackslash(Parent) + '{#ProductName}';
end;

procedure UpdateChoice(Sender: TObject);
var
  Parent: String;
begin
  Parent := CurrentParent;
  if FolderList.ItemIndex >= 0 then
    Parent := AddBackslash(Parent) + FolderList.Items[FolderList.ItemIndex];
  ProgramPath.Text := AppFolderFor(Parent);
  RecordsPath.Text := BusinessFolder(ProgramPath.Text);
  WizardForm.DirEdit.Text := ProgramPath.Text;
end;

procedure ShowFolders(const Parent: String);
var
  Entry: TFindRec;
begin
  CurrentParent := RemoveBackslashUnlessRoot(Parent);
  CurrentPath.Text := CurrentParent;
  UpButton.Enabled := Length(CurrentParent) > 3;
  FolderList.Visible := False;
  try
    FolderList.Items.Clear;
    if FindFirst(AddBackslash(CurrentParent) + '*', Entry) then
    begin
      try
        repeat
          if (Entry.Name <> '.') and (Entry.Name <> '..') and
             ((Entry.Attributes and FILE_ATTRIBUTE_DIRECTORY) <> 0) and
             ((Entry.Attributes and (FILE_ATTRIBUTE_HIDDEN or FILE_ATTRIBUTE_SYSTEM or
                FILE_ATTRIBUTE_REPARSE_POINT)) = 0) then
            FolderList.Items.Add(Entry.Name);
        until not FindNext(Entry);
      finally
        FindClose(Entry);
      end;
    end;
    FolderList.ItemIndex := -1;
  finally
    FolderList.Visible := True;
  end;
  FolderHint.Visible := False;
  UpdateChoice(nil);
end;

procedure ChooseDrive(Sender: TObject);
begin
  if DriveList.ItemIndex >= 0 then
    ShowFolders(Copy(DriveList.Items[DriveList.ItemIndex], 1, 3));
end;

procedure OpenFolder(Sender: TObject);
begin
  if FolderList.ItemIndex >= 0 then
    ShowFolders(AddBackslash(CurrentParent) + FolderList.Items[FolderList.ItemIndex]);
end;

procedure GoUp(Sender: TObject);
begin
  if Length(CurrentParent) > 3 then ShowFolders(ExtractFileDir(CurrentParent));
end;

function LocationLabel(const Caption: String; X, Y, W: Integer): TNewStaticText;
begin
  Result := TNewStaticText.Create(LocationPage);
  Result.Parent := LocationPage.Surface;
  Result.AutoSize := False;
  Result.SetBounds(X, Y, W, ScaleY(19));
  Result.Caption := Caption;
  Result.Font.Color := $00453217;
  Result.Font.Style := [fsBold];
end;

function PathDisplay(X, Y, W: Integer): TNewEdit;
begin
  Result := TNewEdit.Create(LocationPage);
  Result.Parent := LocationPage.Surface;
  Result.SetBounds(X, Y, W, ScaleY(23));
  Result.ReadOnly := True;
  Result.Color := $00FAF8F5;
  Result.TabStop := False;
end;

procedure CreateLocationPicker;
var
  W, H, Split, Bottom, I: Integer;
  Root, FreeText: String;
  FreeMB, TotalMB: Cardinal;
begin
  LocationPage := CreateCustomPage(wpWelcome, 'Choose a drive',
    'Select a drive to install here, or double-click a folder to explore it.');
  W := LocationPage.SurfaceWidth;
  H := LocationPage.SurfaceHeight;
  Split := ScaleX(143);
  Bottom := H - ScaleY(66);
  LocationLabel('Local drives', 0, ScaleY(5), Split);
  DriveList := TNewListBox.Create(LocationPage);
  DriveList.Parent := LocationPage.Surface;
  DriveList.SetBounds(0, ScaleY(30), Split - ScaleX(10), Bottom - ScaleY(40));
  DriveList.Font.Size := 10;
  DriveList.OnClick := @ChooseDrive;

  CurrentPath := PathDisplay(Split, 0, W - Split - ScaleX(61));
  UpButton := TNewButton.Create(LocationPage);
  UpButton.Parent := LocationPage.Surface;
  UpButton.SetBounds(W - ScaleX(55), 0, ScaleX(55), ScaleY(23));
  UpButton.Caption := '&Up';
  UpButton.OnClick := @GoUp;
  UpButton.Enabled := False;

  FolderList := TNewListBox.Create(LocationPage);
  FolderList.Parent := LocationPage.Surface;
  FolderList.SetBounds(Split, ScaleY(30), W - Split, Bottom - ScaleY(40));
  FolderList.Sorted := True;
  FolderList.OnClick := @UpdateChoice;
  FolderList.OnDblClick := @OpenFolder;
  FolderList.Visible := False;
  FolderHint := LocationLabel('Select a drive to see its folders.', Split, ScaleY(58), W - Split);
  LocationLabel('Application', 0, Bottom + ScaleY(4), ScaleX(101));
  ProgramPath := PathDisplay(ScaleX(105), Bottom, W - ScaleX(105));
  LocationLabel('Business data', 0, Bottom + ScaleY(34), ScaleX(101));
  RecordsPath := PathDisplay(ScaleX(105), Bottom + ScaleY(30), W - ScaleX(105));

  for I := 65 to 90 do
  begin
    Root := Chr(I) + ':\';
    if (DriveKind(Root) = 3) and DirExists(Root) then
    begin
      FreeText := '';
      if GetSpaceOnDisk(Root, True, FreeMB, TotalMB) then
        FreeText := '    ' + IntToStr(FreeMB div 1024) + ' GB free';
      DriveList.Items.Add(Root + FreeText);
    end;
  end;
end;
