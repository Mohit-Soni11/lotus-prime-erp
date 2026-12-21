procedure CheckConfirmedPlan(const Confirmed: TRemovalPlan);
var
  Current: TRemovalPlan;
begin
  Current := BuildRemovalPlan;
  if (Confirmed.Identity <> Current.Identity) or
     (Confirmed.Business <> Current.Business) or
     (Confirmed.Recovery <> Current.Recovery) or
     (Confirmed.Backups <> Current.Backups) or
     (Confirmed.Profile <> Current.Profile) or
     (Confirmed.Settings <> Current.Settings) or
     (Confirmed.Cache <> Current.Cache) then
    RaiseException('Storage changed after confirmation. Local deletion has been stopped.');
end;

procedure RemoveConfirmedTree(const Root: String);
begin
  if Root = '' then Exit;
  CheckRemovalTree(Root);
  if not DelTree(Root, True, True, True) then
    RaiseException('Some files remain. Check this folder before reinstalling:' + #13#10 + Root);
end;

procedure RemoveStorageHint(const Profile, Name: String);
var
  Path: String;
begin
  Path := AddBackslash(Profile) + Name;
  if FileExists(Path) and not DeleteFile(Path) then
    RaiseException('Cannot remove the storage setting:' + #13#10 + Path);
end;

procedure RemoveLocalRecords(const Plan: TRemovalPlan);
begin
  CheckConfirmedPlan(Plan);
  RemoveConfirmedTree(Plan.Business);
  RemoveConfirmedTree(Plan.Recovery);
  if Plan.Recovery <> '' then RemoveDir(ExtractFileDir(Plan.Recovery));
  RemoveConfirmedTree(Plan.Backups);
  ProcessSettings(Plan.Settings, True);
  if Plan.Settings <> '' then RemoveDir(ExtractFileDir(Plan.Settings));
  RemoveStorageHint(Plan.Profile, 'storage-choice.txt');
  RemoveStorageHint(Plan.Profile, 'storage-root.txt');
  RemoveStorageHint(Plan.Profile, 'storage-id.txt');
  RemoveStorageHint(Plan.Profile, 'storage-layout.json');
  RemoveDir(Plan.Profile);
  RemoveDir(ExpandConstant('{app}'));
end;
