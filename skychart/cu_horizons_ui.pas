// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_horizons_ui;
{ Data > Add from JPL Horizons: a window that searches Horizons for a
  spacecraft, asteroid or comet by name or designation and adds it to the
  bodies Data > Update Spacecraft keeps current, or removes one added before. The
  curated spacecraft are always there and are not listed. The search runs
  while the window keeps answering; closing the window stops it. }
{$mode objfpc}{$H+}
interface
uses
  Classes, SysUtils, Forms, Controls, StdCtrls, ComCtrls, ExtCtrls, Graphics, u_constant,
  cu_horizons, cu_spacecraft;

{ Shows the window for the bodies listed in Dir. Added gets the names of the
  bodies to download now; Removed the SPK file names of the bodies removed
  (to delete). True when either has any. }
function EditHorizonsBodies(const Dir: string; Main: Tconf_main;
  Added, Removed: TStrings): Boolean;

implementation

uses cu_update_progress;

resourcestring
  rsHorizonsTitle = 'Add from JPL Horizons';
  rsHorizonsIntro = 'Search for a spacecraft, asteroid or comet by name or designation. ' +
    'Data > Update Spacecraft keeps the positions of the bodies you add current.';
  rsHorizonsHint = 'Voyager, Eros, 12P…';
  rsHorizonsSearch = 'Search';
  rsHorizonsSearching = 'Searching JPL Horizons…';
  rsHorizonsNone = 'No spacecraft, asteroid or comet matches “%s”.';
  rsHorizonsFound = '%d found. Select one and click Add.';
  rsHorizonsFailed = 'JPL Horizons could not be searched: %s';
  rsHorizonsName = 'Name';
  rsHorizonsKind = 'Kind';
  rsHorizonsDesignation = 'Designation';
  rsHorizonsAdd = 'Add';
  rsHorizonsAdded = 'Added bodies';
  rsHorizonsNoneAdded = 'None yet.';
  rsHorizonsRemove = 'Remove';
  rsHorizonsDone = 'Done';
  rsHorizonsTracked = 'Already on the charts';
  rsKindSpacecraft = 'Spacecraft';
  rsKindAsteroid = 'Asteroid';
  rsKindComet = 'Comet';

type
  TBodiesWindow = class(TForm)
  public
    Dir: string;
    Main: Tconf_main;
    Query: TEdit;
    SearchButton, AddButton, RemoveButton, DoneButton: TButton;
    Status, AddedTitle: TLabel;
    Results: TListView;
    AddedList: TListBox;
    Found, Chosen: THorizonsBodies;
    NewNames, RemovedFiles: TStrings;
    Searching, Cancel: Boolean;
    procedure Fill;
    function Tracked(const Body: THorizonsBody): Boolean;
    procedure SearchClick(Sender: TObject);
    procedure AddClick(Sender: TObject);
    procedure RemoveClick(Sender: TObject);
    procedure SelectionChange(Sender: TObject);
    procedure ResultsSelect(Sender: TObject; Item: TListItem; Selected: Boolean);
    procedure AddedSelect(Sender: TObject; User: Boolean);
    procedure CloseQuery(Sender: TObject; var CanClose: Boolean);
  end;

function KindName(Kind: THorizonsKind): string;
begin
  case Kind of
    hkSpacecraft: Result := rsKindSpacecraft;
    hkAsteroid: Result := rsKindAsteroid;
  else
    Result := rsKindComet;
  end;
end;

function TBodiesWindow.Tracked(const Body: THorizonsBody): Boolean;
var
  Bodies: TTrackedBodies;
  I: Integer;
begin
  Bodies := TrackedBodies(Dir);
  for I := 0 to High(Bodies) do
    if (Bodies[I].Body.Id = Body.Id) or SameText(Bodies[I].Body.Name, Body.Name) then
      Exit(True);
  Result := False;
end;

procedure TBodiesWindow.Fill;
var I: Integer;
begin
  Chosen := LoadAddedBodies(Dir);
  AddedList.Items.BeginUpdate;
  try
    AddedList.Items.Clear;
    for I := 0 to High(Chosen) do
      AddedList.Items.Add(Chosen[I].Name + ' (' + KindName(Chosen[I].Kind) + ')');
  finally
    AddedList.Items.EndUpdate;
  end;
  if Length(Chosen) = 0 then
    AddedTitle.Caption := rsHorizonsAdded + ' — ' + rsHorizonsNoneAdded
  else
    AddedTitle.Caption := rsHorizonsAdded;
  SelectionChange(nil);
end;

procedure TBodiesWindow.SelectionChange(Sender: TObject);
begin
  AddButton.Enabled := (not Searching) and (Results.Selected <> nil) and
    (Results.Selected.Index <= High(Found)) and not Tracked(Found[Results.Selected.Index]);
  RemoveButton.Enabled := AddedList.ItemIndex >= 0;
  SearchButton.Enabled := not Searching;
end;

procedure TBodiesWindow.ResultsSelect(Sender: TObject; Item: TListItem; Selected: Boolean);
begin
  SelectionChange(Sender);
end;

procedure TBodiesWindow.AddedSelect(Sender: TObject; User: Boolean);
begin
  SelectionChange(Sender);
end;

procedure TBodiesWindow.SearchClick(Sender: TObject);
var
  Url, Reply, Error: string;
  I: Integer;
  Item: TListItem;
begin
  if Searching or (Trim(Query.Text) = '') then
    Exit;
  try
    Url := HorizonsLookupURL(Query.Text);
  except
    on E: EConvertError do
    begin
      Status.Caption := E.Message;
      Exit;
    end;
  end;
  Searching := True;
  Cancel := False;
  Results.Items.Clear;
  Found := nil;
  Status.Caption := rsHorizonsSearching;
  SelectionChange(nil);
  try
    if not FetchText(Url, Main, Reply, Error, Cancel) then
    begin
      if not Cancel then
        Status.Caption := Format(rsHorizonsFailed, [Error]);
      Exit;
    end;
    try
      Found := ParseHorizonsLookup(Reply);
    except
      on E: Exception do
      begin
        Status.Caption := Format(rsHorizonsFailed, [E.Message]);
        Exit;
      end;
    end;
    Results.Items.BeginUpdate;
    try
      for I := 0 to High(Found) do
      begin
        Item := Results.Items.Add;
        Item.Caption := Found[I].Name;
        if Tracked(Found[I]) then
          Item.SubItems.Add(rsHorizonsTracked)
        else
          Item.SubItems.Add(KindName(Found[I].Kind));
        Item.SubItems.Add(Found[I].Designation);
      end;
    finally
      Results.Items.EndUpdate;
    end;
    if Length(Found) = 0 then
      Status.Caption := Format(rsHorizonsNone, [Trim(Query.Text)])
    else
    begin
      Status.Caption := Format(rsHorizonsFound, [Length(Found)]);
      Results.Items[0].Selected := True;
    end;
  finally
    Searching := False;
    SelectionChange(nil);
  end;
end;

procedure TBodiesWindow.AddClick(Sender: TObject);
var
  Body: THorizonsBody;
  I: Integer;
begin
  if (Results.Selected = nil) or (Results.Selected.Index > High(Found)) then
    Exit;
  Body := Found[Results.Selected.Index];
  if Tracked(Body) then
    Exit;
  Chosen := LoadAddedBodies(Dir);
  SetLength(Chosen, Length(Chosen) + 1);
  Chosen[High(Chosen)] := Body;
  SaveAddedBodies(Dir, Chosen);
  NewNames.Add(Body.Name);
  // Added again after a removal: its file is kept.
  I := RemovedFiles.IndexOf(BodyFile(Body.Name));
  if I >= 0 then
    RemovedFiles.Delete(I);
  Results.Selected.SubItems[0] := rsHorizonsTracked;
  Fill;
end;

procedure TBodiesWindow.RemoveClick(Sender: TObject);
var
  Body: THorizonsBody;
  I: Integer;
begin
  I := AddedList.ItemIndex;
  if (I < 0) or (I > High(Chosen)) then
    Exit;
  Body := Chosen[I];
  Delete(Chosen, I, 1);
  SaveAddedBodies(Dir, Chosen);
  I := NewNames.IndexOf(Body.Name);
  if I >= 0 then
    NewNames.Delete(I)
  else
    RemovedFiles.Add(BodyFile(Body.Name));
  Fill;
  // Its search result can be added again.
  for I := 0 to High(Found) do
    if (Found[I].Id = Body.Id) and (I < Results.Items.Count) then
      Results.Items[I].SubItems[0] := KindName(Found[I].Kind);
  SelectionChange(nil);
end;

procedure TBodiesWindow.CloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  // A search still running stops; the window closes once it has.
  Cancel := True;
  CanClose := not Searching;
end;

function EditHorizonsBodies(const Dir: string; Main: Tconf_main;
  Added, Removed: TStrings): Boolean;
var
  W: TBodiesWindow;
  Intro: TLabel;
  Column: TListColumn;
begin
  W := TBodiesWindow.CreateNew(nil);
  try
    W.Name := 'HorizonsBodies';
    W.Dir := Dir;
    W.Main := Main;
    W.NewNames := Added;
    W.RemovedFiles := Removed;
    W.Caption := rsHorizonsTitle;
    W.BorderStyle := bsDialog;
    W.Position := poMainFormCenter;
    W.ClientWidth := 600;
    W.ClientHeight := 520;
    W.OnCloseQuery := @W.CloseQuery;

    Intro := TLabel.Create(W);
    Intro.Parent := W;
    Intro.WordWrap := True;
    Intro.AutoSize := False;
    Intro.SetBounds(20, 16, 560, 36);
    Intro.Caption := rsHorizonsIntro;

    W.Query := TEdit.Create(W);
    W.Query.Name := 'HorizonsQuery';
    W.Query.Parent := W;
    W.Query.SetBounds(20, 60, 456, 26);
    // Naming a new control also gives it that text.
    W.Query.Text := '';
    W.Query.TextHint := rsHorizonsHint;

    W.SearchButton := TButton.Create(W);
    W.SearchButton.Name := 'HorizonsSearch';
    W.SearchButton.Parent := W;
    W.SearchButton.SetBounds(484, 58, 96, 30);
    W.SearchButton.Caption := rsHorizonsSearch;
    W.SearchButton.Default := True;
    W.SearchButton.OnClick := @W.SearchClick;

    W.Status := TLabel.Create(W);
    W.Status.Name := 'HorizonsStatus';
    W.Status.Parent := W;
    W.Status.AutoSize := False;
    W.Status.SetBounds(20, 94, 560, 20);
    W.Status.Caption := '';

    W.Results := TListView.Create(W);
    W.Results.Name := 'HorizonsResults';
    W.Results.Parent := W;
    W.Results.SetBounds(20, 118, 560, 180);
    W.Results.ViewStyle := vsReport;
    W.Results.ReadOnly := True;
    W.Results.RowSelect := True;
    W.Results.HideSelection := False;
    Column := W.Results.Columns.Add;
    Column.Caption := rsHorizonsName;
    Column.Width := 240;
    Column := W.Results.Columns.Add;
    Column.Caption := rsHorizonsKind;
    Column.Width := 140;
    Column := W.Results.Columns.Add;
    Column.Caption := rsHorizonsDesignation;
    Column.Width := 120;
    W.Results.OnSelectItem := @W.ResultsSelect;
    W.Results.OnDblClick := @W.AddClick;

    W.AddButton := TButton.Create(W);
    W.AddButton.Name := 'HorizonsAdd';
    W.AddButton.Parent := W;
    W.AddButton.SetBounds(484, 304, 96, 30);
    W.AddButton.Caption := rsHorizonsAdd;
    W.AddButton.OnClick := @W.AddClick;

    W.AddedTitle := TLabel.Create(W);
    W.AddedTitle.Parent := W;
    W.AddedTitle.SetBounds(20, 340, 400, 20);
    W.AddedTitle.Font.Style := [fsBold];

    W.AddedList := TListBox.Create(W);
    W.AddedList.Name := 'HorizonsAddedList';
    W.AddedList.Parent := W;
    W.AddedList.SetBounds(20, 364, 456, 100);
    W.AddedList.OnSelectionChange := @W.AddedSelect;

    W.RemoveButton := TButton.Create(W);
    W.RemoveButton.Name := 'HorizonsRemove';
    W.RemoveButton.Parent := W;
    W.RemoveButton.SetBounds(484, 364, 96, 30);
    W.RemoveButton.Caption := rsHorizonsRemove;
    W.RemoveButton.OnClick := @W.RemoveClick;

    W.DoneButton := TButton.Create(W);
    W.DoneButton.Name := 'HorizonsDone';
    W.DoneButton.Parent := W;
    W.DoneButton.SetBounds(484, 476, 96, 30);
    W.DoneButton.Caption := rsHorizonsDone;
    W.DoneButton.ModalResult := mrOK;
    W.DoneButton.Cancel := True;

    W.Fill;
    W.ActiveControl := W.Query;
    W.ShowModal;
  finally
    W.Free;
  end;
  Result := (Added.Count > 0) or (Removed.Count > 0);
end;

end.
