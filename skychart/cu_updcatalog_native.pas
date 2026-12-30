// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_updcatalog_native;

{ Update > Manage Object Catalog on macOS: a SwiftUI window
  (macos/ManageCatalogs.swift) over the Lazarus window pu_updcatalog, which
  stays, hidden, and keeps doing the downloads.

  The Lazarus window spreads the catalogs over seven grids, one per tab,
  and keeps each catalog's state in an object the grid cannot show. A
  hidden grid made here lists every catalog once, with its kind, state,
  versions, prerequisite and web page, and is filled again as the state
  changes. The SwiftUI window reads it, sets Target to a row, and presses
  hidden buttons that install, update or remove that catalog through
  Tf_updcatalog.NativeAction. The window's Open Catalog Setup and Close
  buttons are not offered: Chart > Catalog opens the setup, and the window
  closes as other Mac windows do. Other systems keep the Lazarus window. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, Forms, StdCtrls, ExtCtrls, ComCtrls, Grids, pu_updcatalog;

const
  { Columns of the hidden NativeCatalogs grid. }
  ncKind = 0;
  ncName = 1;
  ncDescription = 2;
  ncSize = 3;
  ncState = 4;
  ncVersion = 5;
  ncInstalledVersion = 6;
  ncPrerequisite = 7;
  ncWebPage = 8;
  // The Remove sheet's question and note, translated here.
  ncRemoveQuestion = 9;
  ncRemoveNote = 10;
  ncColumns = 11;
  { Kinds of catalog, in the order of the Lazarus window's tabs. }
  CatalogKindCount = 7;

type
  TUpdCatalogNative = class(TComponent)
  private
    FForm: Tf_updcatalog;
    FHolder: TPanel;
    FRows: TStringGrid;
    FTarget: TEdit;
    FBusy: TCheckBox;
    FTimer: TTimer;
    FSignature: string;
    function Grid(Kind: Integer): TStringGrid;
    function Locate(Index: Integer; out Source: TStringGrid; out Row: Integer): Boolean;
    procedure ActionClick(Sender: TObject);
    procedure Tick(Sender: TObject);
  public
    constructor Attach(Form: Tf_updcatalog);
    { Lists every catalog in the hidden grid, when anything changed. }
    procedure Sync;
    property Holder: TPanel read FHolder;
  end;

{ A catalog's state as the window shows it: install, installed, update or
  prerequisite (another catalog must be installed first). }
function CatalogState(Info: TCatInfo): string;

{ Lays Form out as the SwiftUI window when the Swift object is linked;
  returns nil, leaving the window as it is, without it. }
function ShowUpdCatalogNative(Form: Tf_updcatalog): TUpdCatalogNative;

implementation

uses
  u_translation
  {$ifdef LCLCocoa}, cu_native_setup{$endif};

const
  ColInstall = 1;

function CatalogState(Info: TCatInfo): string;
begin
  if Info.installed then
  begin
    if Info.newversion then
      Result := 'update'
    else
      Result := 'installed';
  end
  else if Info.prereqok then
    Result := 'install'
  else
    Result := 'prerequisite';
end;

constructor TUpdCatalogNative.Attach(Form: Tf_updcatalog);

  function AddLabel(const LabelName, Text: string): TLabel;
  begin
    Result := TLabel.Create(Form);
    Result.Name := LabelName;
    Result.Caption := Text;
    Result.Parent := FHolder;
  end;

  function AddButton(const ButtonName: string; Remove: Boolean): TButton;
  begin
    Result := TButton.Create(Form);
    Result.Name := ButtonName;
    Result.Caption := '';
    Result.Tag := Ord(Remove);
    Result.OnClick := @ActionClick;
    Result.Parent := FHolder;
  end;

var
  Kind: Integer;
begin
  inherited Create(Form);
  FForm := Form;
  // The window's own controls move into a holder, which the SwiftUI window
  // hides and reads by name, with the hidden controls made here.
  FHolder := TPanel.Create(Form);
  FHolder.Name := 'NativeHolder';
  FHolder.Caption := '';
  FHolder.Align := alClient;
  FHolder.Parent := Form;
  Form.Panel1.Parent := FHolder;
  Form.PageControl1.Parent := FHolder;
  Form.Panel2.Parent := FHolder;
  FRows := TStringGrid.Create(Form);
  FRows.Name := 'NativeCatalogs';
  FRows.FixedCols := 0;
  FRows.ColCount := ncColumns;
  FRows.RowCount := 1;
  FRows.Parent := FHolder;
  FTarget := TEdit.Create(Form);
  FTarget.Name := 'NativeTarget';
  FTarget.Parent := FHolder;
  FBusy := TCheckBox.Create(Form);
  FBusy.Name := 'NativeBusy';
  FBusy.Caption := '';
  FBusy.Parent := FHolder;
  AddButton('NativeInstall', False);
  AddButton('NativeRemove', True);
  // Each kind's name, from its tab, and what the window says about it.
  for Kind := 0 to CatalogKindCount - 1 do
    AddLabel('Kind' + IntToStr(Kind), TTabSheet(Grid(Kind).Parent).Caption);
  AddLabel('KindNote0', rsInstallStarC);
  AddLabel('KindNote1', rsInstallOneOf);
  AddLabel('KindNote2', rsInstallOneOf2);
  AddLabel('KindNote3', rsInstallAddit);
  AddLabel('KindNote4', rsInstallPictu);
  AddLabel('KindNote5', rsInstallEphem);
  AddLabel('KindNote6', rsInstallSpeci);
  FTimer := TTimer.Create(Self);
  FTimer.Interval := 250;
  FTimer.OnTimer := @Tick;
  Sync;
end;

function TUpdCatalogNative.Grid(Kind: Integer): TStringGrid;
begin
  case Kind of
    0: Result := FForm.GridStar;
    1: Result := FForm.GridVar;
    2: Result := FForm.GridDouble;
    3: Result := FForm.GridDSO;
    4: Result := FForm.GridPicture;
    5: Result := FForm.GridKernel;
  else
    Result := FForm.GridExpert;
  end;
end;

function TUpdCatalogNative.Locate(Index: Integer; out Source: TStringGrid;
  out Row: Integer): Boolean;
var
  Kind, Count: Integer;
begin
  // The hidden grid lists the kinds' rows in order, so its row Index is
  // the Index-th catalog counted across the grids.
  Count := 0;
  for Kind := 0 to CatalogKindCount - 1 do
  begin
    Source := Grid(Kind);
    if Index <= Count + Source.RowCount - 1 then
    begin
      Row := Index - Count;
      Exit(Row >= 1);
    end;
    Count := Count + Source.RowCount - 1;
  end;
  Source := nil;
  Row := -1;
  Result := False;
end;

function RemoveQuestion(Info: TCatInfo): string;
begin
  Result := '';
  {$ifdef LCLCocoa}
  if Info.installed then
    Result := Format(rsRemoveCatalogQ, [Info.catname]);
  {$endif}
end;

// Catalogs in one folder go together; the note names the others.
function RemoveNote(Info: TCatInfo): string;
var
  Others: string;
begin
  Result := '';
  {$ifdef LCLCocoa}
  if not Info.installed then
    Exit;
  Result := rsRemoveCatalogNote;
  Others := StringReplace(Copy(Info.ListSamePathinGrid(Info.grid), 2, MaxInt), ';', ', ',
    [rfReplaceAll]);
  if Others <> '' then
    Result := Result + ' ' + Format(rsAlsoRemoves, [Others]);
  {$endif}
end;

procedure TUpdCatalogNative.Sync;
var
  Lines, Fields: TStringList;
  Kind, Row, Index, Column: Integer;
  Source: TStringGrid;
  Info: TCatInfo;
  Signature: string;
begin
  if FBusy.Checked <> FForm.Running then
    FBusy.Checked := FForm.Running;
  Lines := TStringList.Create;
  try
    for Kind := 0 to CatalogKindCount - 1 do
    begin
      Source := Grid(Kind);
      for Row := 1 to Source.RowCount - 1 do
      begin
        Info := TObject(Source.Objects[ColInstall, Row]) as TCatInfo;
        if Info = nil then
          Lines.Add(IntToStr(Kind) + #9#9#9#9'install'#9#9#9#9)
        else
          Lines.Add(IntToStr(Kind) + #9 + Info.catname + #9 + Info.desc + #9 + Info.size +
            #9 + CatalogState(Info) + #9 + Info.version + #9 + Info.installedversion + #9 +
            Info.prereq + #9 + Info.infourl + #9 + RemoveQuestion(Info) + #9 +
            RemoveNote(Info));
      end;
    end;
    Signature := Lines.Text;
    if Signature = FSignature then
      Exit;
    FSignature := Signature;
    FRows.RowCount := Lines.Count + 1;
    Fields := TStringList.Create;
    try
      Fields.Delimiter := #9;
      Fields.StrictDelimiter := True;
      for Index := 0 to Lines.Count - 1 do
      begin
        Fields.DelimitedText := Lines[Index];
        for Column := 0 to ncColumns - 1 do
          if Column < Fields.Count then
            FRows.Cells[Column, Index + 1] := Fields[Column]
          else
            FRows.Cells[Column, Index + 1] := '';
      end;
    finally
      Fields.Free;
    end;
  finally
    Lines.Free;
  end;
end;

procedure TUpdCatalogNative.ActionClick(Sender: TObject);
var
  Source: TStringGrid;
  Row: Integer;
begin
  if Locate(StrToIntDef(FTarget.Text, 0), Source, Row) then
    FForm.NativeAction(Source, Row, TComponent(Sender).Tag = 1);
  Sync;
end;

procedure TUpdCatalogNative.Tick(Sender: TObject);
begin
  if FForm.Visible then
    Sync;
end;

function ShowUpdCatalogNative(Form: Tf_updcatalog): TUpdCatalogNative;
begin
  Result := nil;
  {$ifdef LCLCocoa}
  if not NativeSetupLinked then
    Exit;
  // The layout has a fixed size, so the window doesn't resize.
  Form.BorderStyle := bsSingle;
  Result := TUpdCatalogNative.Attach(Form);
  if ShowNativeSetup(Form, Result.Holder, 'updcatalog', rsManageObjectCatalog, Form) = nil then
  begin
    // Without the layout the window keeps its own controls.
    Result.Holder.Visible := True;
    Exit(nil);
  end;
  {$endif}
end;

end.
