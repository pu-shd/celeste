// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 NavCeleste contributors
unit cu_optionalstars_ui;
{$mode objfpc}{$H+}{$codepage utf8}
interface
uses Classes, Forms, Controls, StdCtrls, u_constant;
type
  TOriginalDownloader = class
  public
    Owner: TComponent;
    procedure Download(const URL, Destination: String);
  end;

function CreateHipTermsDialog(AOwner: TComponent): TForm;
procedure PrepareOptionalCatalogAction(Anchor: TWinControl; Config: Tconf_catalog;
  const PrivateCatalogRoot, AppRoot: String; Apply: TNotifyEvent);
procedure AppendOptionalHipCredit(Memo: TMemo; const PrivateCatalogRoot: String);
implementation
uses SysUtils, ExtCtrls, Dialogs, LCLIntf, downloaddialog,
     cu_branding, cu_hipparcos, cu_optionalstars, cu_freestars;
type
  TLicenseAction = class(TComponent)
  public
    procedure OpenLicense(Sender: TObject);
  end;
  TOptionalCatalogAction = class(TComponent)
  public
    Config: Tconf_catalog;
    PrivateRoot, AppRoot: String;
    Apply: TNotifyEvent;
    procedure Click(Sender: TObject);
  end;
procedure TLicenseAction.OpenLicense(Sender: TObject);
begin
  OpenURL(OptionalHipLicenseURL);
end;
function CreateHipTermsDialog(AOwner: TComponent): TForm;
var Memo: TMemo; Panel: TPanel; Yes, No, Link: TButton; Action: TLicenseAction;
begin
  Result := TForm.CreateNew(AOwner);
  try
    Result.Caption := ProductName + ' optional star catalog terms';
    Result.Position := poScreenCenter; Result.BorderStyle := bsDialog;
    Result.ClientWidth := 640; Result.ClientHeight := 400;
    Memo := TMemo.Create(Result); Memo.Name := 'HipTerms'; Memo.Parent := Result;
    Memo.Align := alClient; Memo.ReadOnly := True; Memo.WordWrap := True;
    Memo.ScrollBars := ssAutoVertical;
    Memo.Lines.Text := OptionalHipTerms + LineEnding + LineEnding +
      'This is an optional original-source download, converted privately on this computer. ' +
      'Declining keeps the free default catalog. Accept only if these data terms suit your use.';
    Panel := TPanel.Create(Result); Panel.Parent := Result; Panel.Align := alBottom;
    Panel.Height := 56; Panel.BevelOuter := bvNone;
    Link := TButton.Create(Result); Link.Name := 'HipLicenseLink'; Link.Parent := Panel;
    Link.Caption := 'View license'; Link.SetBounds(12,12,120,30);
    Action := TLicenseAction.Create(Result); Link.OnClick := @Action.OpenLicense;
    No := TButton.Create(Result); No.Name := 'DeclineHipTerms'; No.Parent := Panel;
    No.Caption := 'Decline'; No.SetBounds(332,12,120,30);
    No.ModalResult := mrNo; No.Default := True; No.Cancel := True;
    Yes := TButton.Create(Result); Yes.Name := 'AcceptHipTerms'; Yes.Parent := Panel;
    Yes.Caption := 'Accept and download'; Yes.SetBounds(464,12,164,30);
    Yes.ModalResult := mrYes; Yes.Default := False;
    Result.ActiveControl := No;
  except Result.Free; raise; end;
end;
procedure TOriginalDownloader.Download(const URL, Destination: String);
var Dialog: TDownloadDialog;
begin
  Dialog := TDownloadDialog.Create(Owner);
  try
    Dialog.URL := URL; Dialog.SaveToFile := Destination;
    Dialog.UserAgent := ProductUserAgent(ProductVersion);
    Dialog.HttpDirectDownload := True; Dialog.ConfirmDownload := False;
    Dialog.Timeout := 180000;
    if not Dialog.Execute then begin
      // Only the user's Cancel stops the install. A failure, such as a
      // redirect loop that leaves no response text, tries the next mirror.
      if Dialog.Cancelled then Abort;
      raise Exception.Create('Original-source download failed: ' + Dialog.ResponseText);
    end;
  finally Dialog.Free; end;
end;
procedure TOptionalCatalogAction.Click(Sender: TObject);
var Dialog: TForm; Downloader: TOriginalDownloader; Converter, Bright: String;
    I: Integer; Status: THipInstallResult;
{$ifdef darwin}
    BundleContents: String;
{$endif}
begin
  Dialog := CreateHipTermsDialog(Owner);
  try
    if Dialog.ShowModal <> mrYes then Exit;
  finally Dialog.Free; end;
  {$ifdef darwin}
  BundleContents := FindCelesteBundleContents(ParamStr(0));
  if BundleContents <> '' then
    Converter := IncludeTrailingPathDelimiter(BundleContents) + 'Helpers/'
  else
    Converter := IncludeTrailingPathDelimiter(AppRoot);
  Converter := Converter + CatGenBundleName + '/Contents/MacOS/' + CatGenExecutable;
  {$else}
  Converter := IncludeTrailingPathDelimiter(ExtractFileDir(ParamStr(0))) + 'catgen';
  {$endif}
  Downloader := TOriginalDownloader.Create;
  try
    Downloader.Owner := Owner;
    try
      Status := InstallOptionalHipparcos(PrivateRoot, Converter, True,
        @Downloader.Download, ProductionHipparcosSource);
      if Status = hirDeclined then Exit;
      Config.StarCatPath[DefStar - BaseStar] := OptionalHipCatalogPath(PrivateRoot);
      Config.StarCatDef[DefStar - BaseStar] := True;
      Bright := IncludeTrailingPathDelimiter(AppRoot) + 'cat/' + FreeBrightStarDirectory;
      for I := 0 to Config.GCatNum - 1 do
        if (LowerCase(Trim(Config.GCatLst[I].shortname)) = 'brgt') and
          (ExpandFileName(Config.GCatLst[I].path) = ExpandFileName(Bright)) then begin
          Config.GCatLst[I].Actif := False; Config.GCatLst[I].Search := False;
        end;
      if Assigned(Apply) then Apply(Owner);
      MessageDlg('The optional catalog is installed privately. Apply the catalog settings to use it.',
        mtInformation, [mbOK], 0);
    except
      on EAbort do ;
      on E: Exception do
      MessageDlg('Optional catalog installation failed: ' + E.Message, mtError, [mbOK], 0);
    end;
  finally Downloader.Free; end;
end;
procedure PrepareOptionalCatalogAction(Anchor: TWinControl; Config: Tconf_catalog;
  const PrivateCatalogRoot, AppRoot: String; Apply: TNotifyEvent);
var Existing: TComponent; Action: TOptionalCatalogAction; Button: TButton;
begin
  Existing := Anchor.Owner.FindComponent('OptionalHipCatalogAction');
  if Existing = nil then begin
    Action := TOptionalCatalogAction.Create(Anchor.Owner);
    Action.Name := 'OptionalHipCatalogAction';
    Button := TButton.Create(Anchor.Owner); Button.Name := 'OptionalHipCatalogButton';
    Button.Parent := Anchor; Button.Caption := 'Download optional extended Hipparcos star catalog';
    Button.SetBounds(15,44,Anchor.ClientWidth - 30,30);
    Button.Anchors := [akLeft, akTop, akRight];
    Button.OnClick := @Action.Click; Anchor.Height := 86;
  end else begin
    if not (Existing is TOptionalCatalogAction) then raise Exception.Create('Optional catalog action collision');
    Action := TOptionalCatalogAction(Existing);
  end;
  Action.Config := Config; Action.PrivateRoot := PrivateCatalogRoot;
  Action.AppRoot := AppRoot; Action.Apply := Apply;
end;
procedure AppendOptionalHipCredit(Memo: TMemo; const PrivateCatalogRoot: String);
begin
  if (PrivateCatalogRoot <> '') and OptionalHipparcosInstalled(PrivateCatalogRoot) then begin
    Memo.Lines.Add(''); Memo.Lines.Add('Installed optional star catalog:');
    Memo.Lines.Add(OptionalHipTerms);
  end;
end;
end.
