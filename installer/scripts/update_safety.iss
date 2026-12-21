var
  IsUpgrade: Boolean;
  VerifiedBackupPath: String;
  NewBusinessRoot: String;

function DataRoot: String;
var
  RootFile: String;
  RootLines: TArrayOfString;
begin
  RootFile := ExpandConstant('{localappdata}\{#ProductName}\storage-root.txt');
  if FileExists(RootFile) then
  begin
    if not LoadStringsFromFile(RootFile, RootLines) or
       (GetArrayLength(RootLines) <> 1) then
      RaiseException('Cannot read the configured business-data location.');
    Result := Trim(RootLines[0]);
    Exit;
  end;
  if FileExists(ExpandConstant('{localappdata}\{#ProductName}\storage-layout.json')) then
  begin
    Result := '';
    Exit;
  end;
  Result := ExpandConstant('{localappdata}\{#ProductName}\Data');
end;

function ManagedStorageMatches(const Root: String): Boolean;
var
  AppDataRoot: String;
  ExpectedId, MarkerId: TArrayOfString;
begin
  Result := False;
  AppDataRoot := ExpandConstant('{localappdata}\{#ProductName}');
  if not FileExists(AddBackslash(AppDataRoot) + 'storage-layout.json') or
     not FileExists(AddBackslash(AppDataRoot) + 'storage-id.txt') or
     not FileExists(AddBackslash(Root) + '.lotus-storage-id') then Exit;
  if not LoadStringsFromFile(AddBackslash(AppDataRoot) + 'storage-id.txt', ExpectedId) or
     not LoadStringsFromFile(AddBackslash(Root) + '.lotus-storage-id', MarkerId) then Exit;
  if (GetArrayLength(ExpectedId) <> 1) or
     (GetArrayLength(MarkerId) <> 1) then Exit;
  Result := (Trim(ExpectedId[0]) <> '') and
    (Trim(ExpectedId[0]) = Trim(MarkerId[0]));
end;

function SettingsRoot: String;
begin
  Result := ExpandConstant('{userappdata}\{#ProductName}\{#ProductName}');
end;

procedure CopyVerifiedTree(const SourceDir, DestinationDir: String);
var
  Entry: TFindRec;
  SourceFile, DestinationFile: String;
begin
  if not DirExists(SourceDir) then Exit;
  if not ForceDirectories(DestinationDir) then
    RaiseException('Cannot create the backup folder: ' + DestinationDir);
  if FindFirst(AddBackslash(SourceDir) + '*', Entry) then
  begin
    try
      repeat
        if (Entry.Name <> '.') and (Entry.Name <> '..') then
        begin
          SourceFile := AddBackslash(SourceDir) + Entry.Name;
          DestinationFile := AddBackslash(DestinationDir) + Entry.Name;
          if (Entry.Attributes and FILE_ATTRIBUTE_REPARSE_POINT) <> 0 then
            RaiseException('A linked data folder needs a manual backup: ' + SourceFile);
          if (Entry.Attributes and FILE_ATTRIBUTE_DIRECTORY) <> 0 then
            CopyVerifiedTree(SourceFile, DestinationFile)
          else
          begin
            if not CopyFile(SourceFile, DestinationFile, True) then
              RaiseException('Cannot back up a data file: ' + SourceFile);
            if GetSHA256OfFile(SourceFile) <> GetSHA256OfFile(DestinationFile) then
              RaiseException('Backup verification failed: ' + SourceFile);
          end;
        end;
      until not FindNext(Entry);
    finally
      FindClose(Entry);
    end;
  end
  else
    RaiseException('Cannot read the backup source folder: ' + SourceDir);
end;

function IsWithin(const DirectoryName, ParentName: String): Boolean;
var
  DirectoryPath, ParentPath: String;
begin
  DirectoryPath := AddBackslash(ExpandFileName(DirectoryName));
  ParentPath := AddBackslash(ExpandFileName(ParentName));
  Result := CompareText(Copy(DirectoryPath, 1, Length(ParentPath)), ParentPath) = 0;
end;

#include "drive_picker.iss"
#include "fresh_location.iss"

function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  BackupRoot, Candidate, Manifest: String;
  Suffix: Integer;
begin
  Result := '';
  VerifiedBackupPath := '';
  NewBusinessRoot := '';
  Result := ValidateLocation(ExpandConstant('{app}'));
  if Result <> '' then Exit;
  if not RetainDataLocation then
    NewBusinessRoot := BusinessFolder(ExpandConstant('{app}'));
  BackupRoot := ExpandConstant('{localappdata}\{#ProductName}\Backups');
  if (DataRoot = '') or (ExtractFileDrive(DataRoot) = '') or
     (CompareText(AddBackslash(ExpandFileName(DataRoot)),
       AddBackslash(ExtractFileDrive(DataRoot) + '\')) = 0) or
     IsWithin(BackupRoot, DataRoot) or IsWithin(DataRoot, BackupRoot) then
  begin
    Result := 'The configured business-data location is missing or unsafe. Open Lotus ERP once to repair its storage configuration before updating.';
    Exit;
  end;
  if FileExists(ExpandConstant('{localappdata}\{#ProductName}\storage-root.txt')) and
     not FileExists(ExpandConstant('{localappdata}\{#ProductName}\storage-layout.json')) then
  begin
    Result := 'Storage configuration is incomplete. Open Lotus ERP once before updating.';
    Exit;
  end;
  if FileExists(ExpandConstant('{localappdata}\{#ProductName}\storage-layout.json')) and
     not DirExists(DataRoot) then
  begin
    Result := 'The selected business-data drive is disconnected. Reconnect it before updating Lotus ERP.';
    Exit;
  end;
  if FileExists(ExpandConstant('{localappdata}\{#ProductName}\storage-layout.json')) and
     not ManagedStorageMatches(DataRoot) then
  begin
    Result := 'The selected data folder does not match this Lotus ERP installation. Update stopped to protect records.';
    Exit;
  end;
  if FindWindowByWindowName('{#ProductName}') <> 0 then
  begin
    Result := 'Close {#ProductName}, then click Retry. Your records must be closed before Setup creates the update backup.';
    Exit;
  end;
  if IsWithin(ExpandConstant('{app}'), DataRoot) or
     IsWithin(DataRoot, ExpandConstant('{app}')) or
     IsWithin(ExpandConstant('{app}'), BackupRoot) or
     IsWithin(ExpandConstant('{app}'), SettingsRoot) then
  begin
    Result := 'Choose a program installation folder outside the data, settings and backup folders.';
    Exit;
  end;
  if not DirExists(DataRoot) and not DirExists(SettingsRoot) then Exit;
  try
    Candidate := AddBackslash(BackupRoot) + 'before-{#AppVersion}-' +
      GetDateTimeString('yyyymmdd-hhnnss', '-', ':');
    Suffix := 0;
    while DirExists(Candidate + '-' + IntToStr(Suffix)) do Suffix := Suffix + 1;
    Candidate := Candidate + '-' + IntToStr(Suffix);
    if not ForceDirectories(Candidate) then
      RaiseException('The update backup folder could not be created.');
    CopyVerifiedTree(DataRoot, AddBackslash(Candidate) + 'Data');
    CopyVerifiedTree(SettingsRoot, AddBackslash(Candidate) + 'Settings');
    Manifest := '{#ProductName} pre-update backup' + #13#10 +
      'Target version: {#AppVersion}' + #13#10 +
      'Data folder: ' + DataRoot + #13#10 +
      'Settings folder: ' + SettingsRoot + #13#10 +
      'Every copied file was verified with SHA-256.' + #13#10;
    if not SaveStringToFile(AddBackslash(Candidate) + 'backup-complete.txt', Manifest, False) then
      RaiseException('The backup completion record could not be saved.');
    VerifiedBackupPath := Candidate;
    Log('Verified pre-update backup: ' + VerifiedBackupPath);
  except
    Result := 'Setup stopped because the data backup could not be completed. No application files have been replaced.';
    Result := Result + #13#10 + GetExceptionMessage;
  end;
end;

procedure InitializeWizard;
var
  InstalledVersion: String;
begin
  IsUpgrade := RegQueryStringValue(HKCU,
    'Software\Microsoft\Windows\CurrentVersion\Uninstall\{#ProductId}_is1',
    'DisplayVersion', InstalledVersion);
  if IsUpgrade then
  begin
    WizardForm.Caption := '{#ProductName} Update';
    WizardForm.WelcomeLabel1.Caption := 'Update {#ProductName} to {#AppVersion}';
    WizardForm.WelcomeLabel2.Caption :=
      'Setup will update your existing installation and keep your business records.' + #13#10 + #13#10 +
      'A verified backup of your data and settings will be created before any application files are replaced.' + #13#10 + #13#10 +
      'Close {#ProductName} before continuing.';
  end
  else
  begin
    WizardForm.Caption := '{#ProductName} Setup';
    WizardForm.WelcomeLabel1.Caption := 'Welcome to {#ProductName}';
    WizardForm.WelcomeLabel2.Caption :=
      'Set up your jewellery billing workspace on this PC.' + #13#10 + #13#10 +
      'Choose a drive. Setup will keep the application and business records in separate folders on that drive.' + #13#10 + #13#10 +
      'A new workspace starts empty. Existing records are kept when you reinstall.';
  end;
  CreateLocationPicker;
end;

function ShouldSkipPage(PageID: Integer): Boolean;
begin
  Result := (PageID = LocationPage.ID) and (IsUpgrade or WizardSilent);
end;

function UpdateReadyMemo(Space, NewLine, MemoUserInfoInfo, MemoDirInfo,
  MemoTypeInfo, MemoComponentsInfo, MemoGroupInfo, MemoTasksInfo: String): String;
var
  BusinessRoot: String;
begin
  BusinessRoot := BusinessFolder(WizardDirValue);
  if BusinessRoot = '' then BusinessRoot := 'Storage configuration requires repair';
  Result := '{#ProductName} {#AppVersion}' + NewLine + NewLine +
    'Program folder' + NewLine + Space + WizardDirValue + NewLine + NewLine +
    'Business data folder' + NewLine + Space + BusinessRoot;
  if MemoTasksInfo <> '' then Result := Result + NewLine + NewLine + MemoTasksInfo;
  if DirExists(DataRoot) or DirExists(SettingsRoot) then
    Result := Result + NewLine + NewLine + 'Existing data and settings will be backed up before installation.';
end;

function NextButtonClick(CurPageID: Integer): Boolean;
var
  Problem: String;
begin
  Result := True;
  if (CurPageID <> LocationPage.ID) or WizardSilent or IsUpgrade then Exit;
  if DriveList.ItemIndex < 0 then
    Problem := 'Select a drive to continue.'
  else
    Problem := ValidateLocation(WizardDirValue);
  if Problem <> '' then
  begin
    MsgBox(Problem, mbError, MB_OK);
    Result := False;
  end;
end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  ChoiceFile: String;
  ChoiceLines: TArrayOfString;
begin
  if (CurStep <> ssPostInstall) or (NewBusinessRoot = '') then Exit;
  ChoiceFile := ExpandConstant('{localappdata}\{#ProductName}\storage-choice.txt');
  SetArrayLength(ChoiceLines, 1);
  ChoiceLines[0] := NewBusinessRoot;
  if not ForceDirectories(ExtractFilePath(ChoiceFile)) or
     not SaveStringsToUTF8FileWithoutBOM(ChoiceFile, ChoiceLines, False) then
    RaiseException('The business-data location could not be saved.');
end;

procedure CurPageChanged(CurPageID: Integer);
begin
  if IsUpgrade and (CurPageID = wpReady) then
    WizardForm.NextButton.Caption := '&Update';
  if IsUpgrade and (CurPageID = wpInstalling) then
    WizardForm.PageNameLabel.Caption := 'Updating {#ProductName}';
  if (CurPageID = wpFinished) and (VerifiedBackupPath <> '') then
    WizardForm.FinishedLabel.Caption :=
      '{#ProductName} {#AppVersion} is ready. Your existing business data has been kept.' + #13#10 +
      'Pre-update backup:' + #13#10 + VerifiedBackupPath;
end;
