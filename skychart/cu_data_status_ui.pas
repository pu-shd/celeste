// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_data_status_ui;
{ Data > Data Status: a window listing each kind of downloaded data with its
  state, when it was updated, what it covers and where it came from. Update
  and Update All close it and say so, because an update's progress window
  can't be used while a modal window is up; the caller runs the update, then
  shows the window again with the new dates. Open Source shows the selected
  row's address in the browser, to see whether it answers when downloads
  keep failing, and Show in Finder opens its folder. }
{$mode objfpc}{$H+}
interface
uses
  Classes, SysUtils, Forms, Controls, StdCtrls, ComCtrls, cu_data_status;

type
  TDataStatusAction = (dsaNone, dsaUpdate, dsaUpdateAll);

{ Shows Rows, starting with row Selected selected (-1 for none). Returns
  what the user chose; Selected is then the row to update. }
function ShowDataStatus(const Rows: TDataRows; var Selected: Integer): TDataStatusAction;

implementation

uses
  LCLIntf, cu_update_progress;

resourcestring
  rsDataStatusTitle = 'Data Status';
  rsDataStatusIntro = 'The data charts use for moving objects and time. Update keeps the ' +
    'selected data current; Update All updates everything in one go.';
  rsColData = 'Data';
  rsColState = 'Status';
  rsColUpdated = 'Updated';
  rsColCovers = 'Covers';
  rsColSource = 'Source';
  rsNoSelection = 'Select a row to see where its data comes from.';
  rsComesFrom = '%0:s comes from %1:s. If updating it keeps failing, Open Source opens ' +
    'that address in your browser, so you can see whether it answers. When the server asks ' +
    'for a security check, the update lets you choose a file your browser saved.';
  rsComesFromNoUrl = '%0:s comes from %1:s.';
  rsOpenSource = 'Open Source';
  rsShowInFinder = 'Show in Finder';
  rsUpdateOne = 'Update';
  rsUpdateAllButton = 'Update All';
  rsDone = 'Done';

type
  TStatusWindow = class(TForm)
  public
    Rows: TDataRows;
    List: TListView;
    Detail: TLabel;
    SourceButton, FinderButton, UpdateButton, AllButton, DoneButton: TButton;
    Chosen: TDataStatusAction;
    procedure Select(Sender: TObject; Item: TListItem; Selected: Boolean);
    procedure Refresh;
    procedure SourceClick(Sender: TObject);
    procedure FinderClick(Sender: TObject);
    procedure UpdateClick(Sender: TObject);
    procedure AllClick(Sender: TObject);
  end;

procedure TStatusWindow.Refresh;
var
  Row: Integer;
begin
  Row := -1;
  if List.Selected <> nil then
    Row := List.Selected.Index;
  if (Row < 0) or (Row > High(Rows)) then
  begin
    Detail.Caption := rsNoSelection;
    SourceButton.Enabled := False;
    FinderButton.Enabled := False;
    UpdateButton.Enabled := False;
    Exit;
  end;
  if Rows[Row].Url <> '' then
    Detail.Caption := Format(rsComesFrom, [Rows[Row].Name, Rows[Row].Source])
  else
    Detail.Caption := Format(rsComesFromNoUrl, [Rows[Row].Name, Rows[Row].Source]);
  SourceButton.Enabled := (Pos('://', Rows[Row].Url) > 0);
  FinderButton.Enabled := DirectoryExists(Rows[Row].Folder);
  UpdateButton.Enabled := True;
end;

procedure TStatusWindow.Select(Sender: TObject; Item: TListItem; Selected: Boolean);
begin
  Refresh;
end;

procedure TStatusWindow.SourceClick(Sender: TObject);
begin
  if List.Selected <> nil then
    OpenURL(Rows[List.Selected.Index].Url);
end;

procedure TStatusWindow.FinderClick(Sender: TObject);
begin
  if List.Selected <> nil then
    OpenDocument(Rows[List.Selected.Index].Folder);
end;

procedure TStatusWindow.UpdateClick(Sender: TObject);
begin
  if List.Selected = nil then
    Exit;
  Chosen := dsaUpdate;
  ModalResult := mrOK;
end;

procedure TStatusWindow.AllClick(Sender: TObject);
begin
  Chosen := dsaUpdateAll;
  ModalResult := mrOK;
end;

function ShowDataStatus(const Rows: TDataRows; var Selected: Integer): TDataStatusAction;
var
  Window: TStatusWindow;
  Intro: TLabel;
  Column: TListColumn;
  Item: TListItem;
  I: Integer;

  procedure AddColumn(const Caption: string; Width: Integer);
  begin
    Column := Window.List.Columns.Add;
    Column.Caption := Caption;
    Column.Width := Width;
  end;

  function NewButton(const Caption: string; Left, Width: Integer; Click: TNotifyEvent): TButton;
  begin
    Result := TButton.Create(Window);
    Result.Parent := Window;
    Result.Caption := Caption;
    Result.SetBounds(Left, 476, Width, 30);
    Result.OnClick := Click;
  end;

begin
  Result := dsaNone;
  // A running update's window comes forward instead.
  if DataUpdateRunning then
    Exit;
  Window := TStatusWindow.CreateNew(nil);
  try
    Window.Rows := Rows;
    Window.Caption := rsDataStatusTitle;
    Window.BorderStyle := bsDialog;
    Window.Position := poScreenCenter;
    Window.ClientWidth := 820;
    Window.ClientHeight := 520;

    Intro := TLabel.Create(Window);
    Intro.Parent := Window;
    Intro.WordWrap := True;
    Intro.AutoSize := False;
    Intro.SetBounds(20, 16, 780, 36);
    Intro.Caption := rsDataStatusIntro;

    Window.List := TListView.Create(Window);
    Window.List.Name := 'DataStatusList';
    Window.List.Parent := Window;
    Window.List.SetBounds(20, 60, 780, 330);
    Window.List.ViewStyle := vsReport;
    Window.List.ReadOnly := True;
    Window.List.RowSelect := True;
    Window.List.HideSelection := False;
    AddColumn(rsColData, 170);
    AddColumn(rsColState, 110);
    AddColumn(rsColUpdated, 110);
    AddColumn(rsColCovers, 230);
    AddColumn(rsColSource, 140);
    for I := 0 to High(Rows) do
    begin
      Item := Window.List.Items.Add;
      Item.Caption := Rows[I].Name;
      Item.SubItems.Add(StateText(Rows[I].State));
      Item.SubItems.Add(AgeText(Rows[I].Updated, Now));
      Item.SubItems.Add(Rows[I].Covers);
      Item.SubItems.Add(Rows[I].Source);
    end;
    Window.List.OnSelectItem := @Window.Select;

    Window.Detail := TLabel.Create(Window);
    Window.Detail.Parent := Window;
    Window.Detail.WordWrap := True;
    Window.Detail.AutoSize := False;
    Window.Detail.SetBounds(20, 402, 780, 56);

    Window.SourceButton := NewButton(rsOpenSource, 20, 120, @Window.SourceClick);
    Window.FinderButton := NewButton(rsShowInFinder, 148, 130, @Window.FinderClick);
    Window.AllButton := NewButton(rsUpdateAllButton, 480, 110, @Window.AllClick);
    Window.UpdateButton := NewButton(rsUpdateOne, 598, 100, @Window.UpdateClick);
    Window.DoneButton := NewButton(rsDone, 706, 94, nil);
    Window.DoneButton.ModalResult := mrCancel;
    Window.DoneButton.Default := True;
    Window.DoneButton.Cancel := True;

    if (Selected >= 0) and (Selected < Window.List.Items.Count) then
      Window.List.Items[Selected].Selected := True;
    Window.Refresh;
    if Window.ShowModal = mrOK then
    begin
      Result := Window.Chosen;
      if Window.List.Selected <> nil then
        Selected := Window.List.Selected.Index
      else
        Selected := -1;
    end;
  finally
    Window.Free;
  end;
end;

end.
