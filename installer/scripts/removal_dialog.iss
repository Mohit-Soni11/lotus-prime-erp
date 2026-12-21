var
  ConfirmEraseButton: TNewButton;

function SelectUninstallMode: Integer;
begin
  Result := TaskDialogMsgBox('Uninstall {#ProductName}',
    'Choose what to keep on this PC.', mbConfirmation, MB_YESNOCANCEL, ['&Standard - keep my data'#13#10'Remove the app and temporary files. Keep your shop, settings and backups for reinstall.',
     '&Full - delete local data'#13#10'Also remove business records, settings, local backups and recovery copies. Review folders before deleting.'],
    IDYES);
end;

procedure ConfirmTextChanged(Sender: TObject);
begin
  ConfirmEraseButton.Enabled := TNewEdit(Sender).Text = 'DELETE';
end;

procedure RemovalLabel(Form: TSetupForm; Y, H: Integer; const Caption: String;
  Emphasis: Boolean);
var
  Note: TNewStaticText;
begin
  Note := TNewStaticText.Create(Form);
  Note.Parent := Form;
  Note.AutoSize := False;
  Note.SetBounds(ScaleX(20), ScaleY(Y), Form.ClientWidth - ScaleX(40), ScaleY(H));
  Note.WordWrap := True;
  Note.ShowAccelChar := False;
  Note.Caption := Caption;
  if Emphasis then Note.Font.Style := [fsBold];
end;

procedure AddRemovalPath(Paths: TNewMemo; const LabelText, Path: String);
begin
  if Path = '' then Exit;
  Paths.Lines.Add(LabelText);
  Paths.Lines.Add(Path);
  Paths.Lines.Add('');
end;

function ConfirmFullRemoval(const Plan: TRemovalPlan): Boolean;
var
  Dialog: TSetupForm;
  Paths: TNewMemo;
  Confirmation: TNewEdit;
  CancelButton: TNewButton;
begin
  Result := False;
  Dialog := CreateCustomForm(ScaleX(530), ScaleY(410), False, True);
  try
    Dialog.Caption := '{#ProductName} - Full uninstall';
    RemovalLabel(Dialog, 16, 22, 'Permanently delete this shop from this PC?', True);
    RemovalLabel(Dialog, 42, 46,
      'This cannot be undone. Save a verified backup and its recovery key elsewhere first. All files inside the listed business and backup folders will be deleted.', False);
    Paths := TNewMemo.Create(Dialog);
    Paths.Parent := Dialog;
    Paths.SetBounds(ScaleX(20), ScaleY(90), Dialog.ClientWidth - ScaleX(40), ScaleY(156));
    Paths.ReadOnly := True;
    Paths.ScrollBars := ssVertical;
    Paths.WordWrap := True;
    AddRemovalPath(Paths, 'Business records and attachments', Plan.Business);
    AddRemovalPath(Paths, 'Previous installation records', Plan.Recovery);
    AddRemovalPath(Paths, 'Local backups and update copies', Plan.Backups);
    AddRemovalPath(Paths, 'Settings, saved sign-in, fonts and recovery keys only', Plan.Settings);
    AddRemovalPath(Paths, 'Storage configuration files only', Plan.Profile);
    AddRemovalPath(Paths, 'Recognized temporary files only', Plan.Cache);
    Paths.SelStart := 0;
    RemovalLabel(Dialog, 254, 40,
      'Your online account, Google Drive backups and files saved outside these folders will remain.', False);
    RemovalLabel(Dialog, 300, 22, 'Type DELETE to enable full removal', True);
    Confirmation := TNewEdit.Create(Dialog);
    Confirmation.Parent := Dialog;
    Confirmation.SetBounds(ScaleX(20), ScaleY(325), Dialog.ClientWidth - ScaleX(40), ScaleY(24));
    CancelButton := TNewButton.Create(Dialog);
    CancelButton.Parent := Dialog;
    CancelButton.SetBounds(ScaleX(194), ScaleY(365), ScaleX(116), ScaleY(28));
    CancelButton.Caption := '&Cancel';
    CancelButton.Cancel := True;
    CancelButton.Default := True;
    CancelButton.ModalResult := mrCancel;
    ConfirmEraseButton := TNewButton.Create(Dialog);
    ConfirmEraseButton.Parent := Dialog;
    ConfirmEraseButton.SetBounds(ScaleX(320), ScaleY(365), ScaleX(190), ScaleY(28));
    ConfirmEraseButton.Caption := 'Delete local data and uninstall';
    ConfirmEraseButton.ModalResult := mrOk;
    ConfirmEraseButton.Enabled := False;
    Confirmation.OnChange := @ConfirmTextChanged;
    Dialog.ActiveControl := Confirmation;
    Result := (Dialog.ShowModal() = mrOk) and (Confirmation.Text = 'DELETE');
  finally
    Dialog.Free();
    ConfirmEraseButton := nil;
  end;
end;
