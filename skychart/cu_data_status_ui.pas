// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_data_status_ui;
{ Data > Data Status: a window listing each kind of downloaded data with its
  state, when it was updated, what it covers and where it came from.

  It is an ordinary window, closed with Command-W or its close button, with
  no Done button, since closing is all Done would do. It can't close while
  an update started from it runs. It stays open while
  Update or Update All runs in the usual progress window, and its rows are
  read again whenever an update ends, however it was started. Open Source
  shows the selected row's address in the browser, to see whether it
  answers when downloads keep failing, and Show in Finder opens its folder.

  Clicking a column header sorts the rows by it, and again reverses them,
  as in Finder. Dates sort as dates and states in the order Current, Update
  due, Not downloaded; ties keep the menu's order. Until a header is
  clicked, the rows are in the Data menu's order. Each item keeps its row's
  index, so Update acts on the row shown however the list is sorted. }
{$mode objfpc}{$H+}
interface
uses
  Classes, SysUtils, Forms, Controls, StdCtrls, ComCtrls, cu_data_status;

type
  { The rows, read when the window shows and after each update. }
  TDataRowsFunc = function: TDataRows of object;
  { Updates the data of a row. }
  TDataRowProc = procedure(Row: Integer) of object;

{ Shows the window, or brings it forward with its rows read again. }
procedure ShowDataStatus(Rows: TDataRowsFunc; Update: TDataRowProc; UpdateAll: TNotifyEvent);

implementation

uses
  Math, LCLIntf, cu_update_progress;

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

type
  TStatusWindow = class(TForm)
  public
    Rows: TDataRows;
    ReadRows: TDataRowsFunc;
    UpdateRow: TDataRowProc;
    UpdateAll: TNotifyEvent;
    List: TListView;
    Detail: TLabel;
    SourceButton, FinderButton, UpdateButton, AllButton: TButton;
    // Busy while an update started here runs.
    Busy: Boolean;
    procedure Fill;
    function RowOf(Item: TListItem): Integer;
    function SelectedRow: Integer;
    procedure ColumnClick(Sender: TObject; Column: TListColumn);
    procedure Compare(Sender: TObject; Item1, Item2: TListItem; Data: Integer;
      var Order: Integer);
    procedure Select(Sender: TObject; Item: TListItem; Selected: Boolean);
    procedure Refresh;
    procedure SourceClick(Sender: TObject);
    procedure FinderClick(Sender: TObject);
    procedure UpdateClick(Sender: TObject);
    procedure AllClick(Sender: TObject);
    procedure Closed(Sender: TObject; var CloseAction: TCloseAction);
    procedure CloseQuery(Sender: TObject; var CanClose: Boolean);
  end;

var
  Window: TStatusWindow = nil;

function TStatusWindow.RowOf(Item: TListItem): Integer;
begin
  Result := PtrInt(Item.Data);
end;

function TStatusWindow.SelectedRow: Integer;
begin
  Result := -1;
  if List.Selected <> nil then
    Result := RowOf(List.Selected);
  if Result > High(Rows) then
    Result := -1;
end;

procedure TStatusWindow.ColumnClick(Sender: TObject; Column: TListColumn);
begin
  // The list sorts from the first click on; before it, the menu's order.
  List.SortType := stText;
end;

procedure TStatusWindow.Compare(Sender: TObject; Item1, Item2: TListItem; Data: Integer;
  var Order: Integer);
var
  A, B: Integer;
begin
  A := RowOf(Item1);
  B := RowOf(Item2);
  case List.SortColumn of
    1: Order := Ord(Rows[A].State) - Ord(Rows[B].State);
    2: Order := CompareValue(Rows[A].Updated, Rows[B].Updated);
    3: Order := AnsiCompareText(Rows[A].Covers, Rows[B].Covers);
    4: Order := AnsiCompareText(Rows[A].Source, Rows[B].Source);
  else
    Order := AnsiCompareText(Rows[A].Name, Rows[B].Name);
  end;
  if Order = 0 then
    Order := A - B;
  // With OnCompare, the list leaves the direction to it.
  if List.SortDirection = sdDescending then
    Order := -Order;
end;

procedure TStatusWindow.Fill;
var
  I, Selected: Integer;
  Item: TListItem;
begin
  Selected := SelectedRow;
  Rows := ReadRows();
  List.Items.BeginUpdate;
  try
    List.Items.Clear;
    for I := 0 to High(Rows) do
    begin
      Item := List.Items.Add;
      Item.Data := Pointer(PtrInt(I));
      Item.Caption := Rows[I].Name;
      Item.SubItems.Add(StateText(Rows[I].State));
      Item.SubItems.Add(AgeText(Rows[I].Updated, Now));
      Item.SubItems.Add(Rows[I].Covers);
      Item.SubItems.Add(Rows[I].Source);
    end;
  finally
    List.Items.EndUpdate;
  end;
  if List.SortType <> stNone then
    List.Sort;
  for I := 0 to List.Items.Count - 1 do
    if RowOf(List.Items[I]) = Selected then
      List.Items[I].Selected := True;
  Refresh;
end;

procedure TStatusWindow.Refresh;
var
  Row: Integer;
begin
  Row := SelectedRow;
  if Row < 0 then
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
  if SelectedRow >= 0 then
    OpenURL(Rows[SelectedRow].Url);
end;

procedure TStatusWindow.FinderClick(Sender: TObject);
begin
  if SelectedRow >= 0 then
    OpenDocument(Rows[SelectedRow].Folder);
end;

procedure TStatusWindow.UpdateClick(Sender: TObject);
begin
  // The update runs in its own window; this one stays and is read again
  // when it ends (DataStatusChanged).
  if Busy or (SelectedRow < 0) or not Assigned(UpdateRow) then
    Exit;
  Busy := True;
  try
    UpdateRow(SelectedRow);
  finally
    Busy := False;
  end;
end;

procedure TStatusWindow.AllClick(Sender: TObject);
begin
  if Busy or not Assigned(UpdateAll) then
    Exit;
  Busy := True;
  try
    UpdateAll(Self);
  finally
    Busy := False;
  end;
end;

procedure TStatusWindow.CloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  // Not while an update started here runs: the window is freed once closed.
  CanClose := not Busy;
end;

procedure TStatusWindow.Closed(Sender: TObject; var CloseAction: TCloseAction);
begin
  // Freed, not hidden: after an update's alert had run while it was open, a
  // hidden window stayed on screen. The next Data Status makes a new one.
  CloseAction := caFree;
  Window := nil;
end;

{ Called when any update ends: the rows are read again if the window shows. }
procedure DataStatusChanged;
begin
  if (Window <> nil) and Window.Visible then
    Window.Fill;
end;

procedure ShowDataStatus(Rows: TDataRowsFunc; Update: TDataRowProc; UpdateAll: TNotifyEvent);
var
  W: TStatusWindow;
  Intro: TLabel;
  Column: TListColumn;

  procedure AddColumn(const Caption: string; Width: Integer);
  begin
    Column := W.List.Columns.Add;
    Column.Caption := Caption;
    Column.Width := Width;
  end;

  function NewButton(const Caption: string; Left, Width: Integer; Click: TNotifyEvent): TButton;
  begin
    Result := TButton.Create(W);
    Result.Parent := W;
    Result.Caption := Caption;
    Result.SetBounds(Left, 476, Width, 30);
    Result.OnClick := Click;
  end;

begin
  if Window = nil then
  begin
    W := TStatusWindow.CreateNew(Application);
    Window := W;
    W.Caption := rsDataStatusTitle;
    W.BorderStyle := bsSingle;
    W.BorderIcons := [biSystemMenu];
    W.Position := poMainFormCenter;
    W.ClientWidth := 820;
    W.ClientHeight := 520;
    W.OnClose := @W.Closed;
    W.OnCloseQuery := @W.CloseQuery;

    Intro := TLabel.Create(W);
    Intro.Parent := W;
    Intro.WordWrap := True;
    Intro.AutoSize := False;
    Intro.SetBounds(20, 16, 780, 36);
    Intro.Caption := rsDataStatusIntro;

    W.List := TListView.Create(W);
    W.List.Name := 'DataStatusList';
    W.List.Parent := W;
    W.List.SetBounds(20, 60, 780, 330);
    W.List.ViewStyle := vsReport;
    W.List.ReadOnly := True;
    W.List.RowSelect := True;
    W.List.HideSelection := False;
    AddColumn(rsColData, 170);
    AddColumn(rsColState, 110);
    AddColumn(rsColUpdated, 110);
    AddColumn(rsColCovers, 230);
    AddColumn(rsColSource, 140);
    W.List.OnSelectItem := @W.Select;
    W.List.SortType := stNone;
    W.List.AutoSort := True;
    W.List.AutoSortIndicator := True;
    W.List.ColumnClick := True;
    W.List.OnColumnClick := @W.ColumnClick;
    W.List.OnCompare := @W.Compare;

    W.Detail := TLabel.Create(W);
    W.Detail.Parent := W;
    W.Detail.WordWrap := True;
    W.Detail.AutoSize := False;
    W.Detail.SetBounds(20, 402, 780, 56);

    W.SourceButton := NewButton(rsOpenSource, 20, 120, @W.SourceClick);
    W.FinderButton := NewButton(rsShowInFinder, 148, 130, @W.FinderClick);
    W.AllButton := NewButton(rsUpdateAllButton, 582, 110, @W.AllClick);
    W.UpdateButton := NewButton(rsUpdateOne, 700, 100, @W.UpdateClick);
  end;
  Window.ReadRows := Rows;
  Window.UpdateRow := Update;
  Window.UpdateAll := UpdateAll;
  Window.Fill;
  Window.Show;
  Window.BringToFront;
end;

initialization
  OnDataUpdated := @DataStatusChanged;
end.
