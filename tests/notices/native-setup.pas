// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program NativeSetupTest;

{ Setup > Date / time is laid out with SwiftUI on macOS (NativeSetup.swift,
  SetupDateTime.swift) over the Lazarus page, which stays hidden and does
  the work. These checks guard the bridge between them:
  - reading and setting each kind of control by name, so the SwiftUI view
    shows what the page holds;
  - running the handler a click or keystroke runs, including for pop-ups,
    check groups and check lists, whose setters run none, and radio groups
    exactly once, so
    the page's rules (date rollover, enabling fields) still apply;
  - a field's OnExit running when the SwiftUI field hands over its text,
    as Observatory's latitude and longitude apply then, and an image's
    picture read for the Observatory map;
  - an angle field (like Celeste's TRaDec) read through its published Text
    and set through its published Value, running its OnChange, and a
    pop-up whose text was set to an item reading as that item, as Chart
    Features' grid spacing and projections need;
  - a string grid's rows, cells, column titles and pick lists read, a cell
    set as typing sets it (the page's validation may refuse it) and its
    editing ended, as Update's online pictures need, a row selected, and
    a click on a cell reaching the page's mouse handlers at that cell, even
    on a tab not shown and a row scrolled out of view, as Catalog's lists
    need; a page control's page read and chosen;
  - a list view read as a grid, its items checked as a click checks them,
    and its context menu opened at an item, on a tab not shown, so the
    page's menu items then act on that item, as Solar System's SPICE files
    need; a date edit's and a Julian day picker's day read and set, running
    OnChange; an up-down arrow's position and range; a spin field's value
    set even without a handle; a color swatch's color read and a click on it
    reaching its mouse handler, as Display's colors need; a control held
    and let go, running its mouse down and then its mouse up, as Telescope
    Connection's handpad arrows need; a form's own controls, moved into a
    hidden panel, found through the form and shown, as Telescope
    Connection, a form rather than a frame, needs;
  - disabled controls and arrows not acting, and unknown names doing nothing
    rather than failing;
  - without the Swift object the Lazarus page stays and the SwiftUI windows
    read as not linked, as Setup > Calendar needs; with it, the SwiftUI view
    covers the window, the page is hidden, and an unknown layout is
    refused. }

{$mode objfpc}{$H+}
{$modeswitch objectivec1}

uses Interfaces, Classes, Types, Forms, Controls, Graphics, StdCtrls, ExtCtrls, ComCtrls,
  CheckLst, Grids, Menus, EditBtn, Spin, DateUtils, SysUtils, CocoaAll, cu_native_setup;

var
  Checks: Integer = 0;

procedure Check(Condition: Boolean; const Description: string);
begin
  if not Condition then
  begin
    WriteLn(StdErr, 'FAIL: ', Description);
    Halt(1);
  end;
  Inc(Checks);
end;

type
  { Stands in for Celeste's TRaDec: a panel with a published number. }
  TAngle = class(TPanel)
  private
    FValue: Double;
    FOnChange: TNotifyEvent;
    function GetText: string;
  published
    property Value: Double read FValue write FValue;
    property Text: string read GetText;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

function TAngle.GetText: string;
begin
  Result := FormatFloat('0.00', FValue) + 'd';
end;

type
  { Stands in for Celeste's TJDDatePicker: a published Julian day. }
  TJDPicker = class(TPanel)
  private
    FJD: Double;
    FOnChange: TNotifyEvent;
  published
    property JD: Double read FJD write FJD;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

type
  TPage = class(TPanel)
  public
    Edit: TEdit;
    Box: TCheckBox;
    Combo: TComboBox;
    Radio: TRadioGroup;
    Group: TCheckGroup;
    List: TCheckListBox;
    Track: TTrackBar;
    Arrows: TUpDown;
    Push: TButton;
    Note: TLabel;
    Inner: TPanel;
    Hidden: TEdit;
    Map: TImage;
    Angle: TAngle;
    Projection: TComboBox;
    Tabs: TPageControl;
    Grid: TStringGrid;
    Files: TListView;
    Menu: TPopupMenu;
    RefreshItem: TMenuItem;
    Day: TDateEdit;
    JDDay: TJDPicker;
    Months: TUpDown;
    MonthsEdit: TEdit;
    Days: TSpinEdit;
    Swatch: TShape;
    SwatchClicks: Integer;
    Pad: TPaintBox;
    PadEvents: string;
    Popped, Refreshed: string;
    FileChecks: Integer;
    DownCol, DownRow, UpCol, UpRow, Edits, EditsDone: Integer;
    Drawn, Fitted: string;
    Exits, Changes, Selects, Clicks, Items, Steps, Presses, Closes: Integer;
    LastStep: TUDBtnType;
    procedure Changed(Sender: TObject);
    procedure Exited(Sender: TObject);
    procedure Selected(Sender: TObject);
    procedure Clicked(Sender: TObject);
    procedure ItemClicked(Sender: TObject; Index: Integer);
    procedure Stepped(Sender: TObject; Button: TUDBtnType);
    procedure Pressed(Sender: TObject);
    procedure Closed(Sender: TObject);
    procedure Fitted_(Width, Height: Integer);
    procedure GridDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure FileChecked(Sender: TObject; Item: TListItem);
    procedure FilePopup(Sender: TObject; MousePos: TPoint; var Handled: Boolean);
    procedure RefreshClick(Sender: TObject);
    procedure SwatchUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure PadDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure PadUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure GridUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure GridValidate(Sender: TObject; ACol, ARow: Integer; const OldValue: string;
      var NewValue: string);
    procedure GridEdited(Sender: TObject; ACol, ARow: Integer; const Value: string);
    procedure GridDone(Sender: TObject);
    procedure GridDrawn(Sender: TObject; ACol, ARow: Integer; ARect: TRect;
      AState: TGridDrawState);
    constructor Build(AOwner: TComponent);
  end;

procedure TPage.Changed(Sender: TObject); begin Inc(Changes); end;
procedure TPage.Exited(Sender: TObject); begin Inc(Exits); end;
procedure TPage.Selected(Sender: TObject); begin Inc(Selects); end;
procedure TPage.Clicked(Sender: TObject); begin Inc(Clicks); end;
procedure TPage.ItemClicked(Sender: TObject; Index: Integer); begin Inc(Items); end;
procedure TPage.Pressed(Sender: TObject); begin Inc(Presses); end;
procedure TPage.Closed(Sender: TObject); begin Inc(Closes); end;

procedure TPage.Fitted_(Width, Height: Integer);
begin
  Fitted := Fitted + Format('%dx%d ', [Width, Height]);
end;

procedure TPage.GridDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
begin
  Grid.MouseToCell(X, Y, DownCol, DownRow);
end;

procedure TPage.GridUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
begin
  Grid.MouseToCell(X, Y, UpCol, UpRow);
end;

{ Like Catalog's grids: a field must be a number. }
procedure TPage.GridValidate(Sender: TObject; ACol, ARow: Integer; const OldValue: string;
  var NewValue: string);
begin
  if StrToIntDef(NewValue, -1) < 0 then
    NewValue := OldValue;
end;

procedure TPage.GridEdited(Sender: TObject; ACol, ARow: Integer; const Value: string);
begin
  Inc(Edits);
end;

{ Like Update's online pictures grid: the page reads every cell into its
  settings when editing ends. }
procedure TPage.GridDone(Sender: TObject);
begin
  Inc(EditsDone);
end;

{ Like Pictures' archive grid: the page reads a cell into its settings as
  it draws it, and draws on the grid's canvas. }
procedure TPage.GridDrawn(Sender: TObject; ACol, ARow: Integer; ARect: TRect;
  AState: TGridDrawState);
begin
  if (ACol = 3) and (ARow > 0) then
  begin
    Drawn := Grid.Cells[ACol, ARow];
    Grid.Canvas.Brush.Color := clWindow;
    Grid.Canvas.FillRect(ARect);
  end;
end;

procedure TPage.FileChecked(Sender: TObject; Item: TListItem);
begin
  Inc(FileChecks);
end;

{ As Solar System's SPICE list does: the item under the point. }
procedure TPage.FilePopup(Sender: TObject; MousePos: TPoint; var Handled: Boolean);
var
  Item: TListItem;
begin
  Item := Files.GetItemAt(MousePos.X, MousePos.Y);
  if Item <> nil then
    Popped := Item.Caption
  else
    Popped := '';
  Handled := Popped = '';
end;

procedure TPage.RefreshClick(Sender: TObject);
begin
  Refreshed := Popped;
end;

{ As Display's color swatches do: a click opens the color dialog. }
procedure TPage.SwatchUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
begin
  if (X > 0) and (Y > 0) then
    Inc(SwatchClicks);
  Swatch.Brush.Color := clBlue;
end;

{ As Telescope Connection's handpad arrows do: the mount moves while an
  arrow is held, from its mouse down, and stops at its mouse up. }
procedure TPage.PadDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
begin
  if (X > 0) and (Y > 0) then
    PadEvents := PadEvents + 'd';
end;

procedure TPage.PadUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
begin
  if (X > 0) and (Y > 0) then
    PadEvents := PadEvents + 'u';
end;

procedure TPage.Stepped(Sender: TObject; Button: TUDBtnType);
begin
  Inc(Steps);
  LastStep := Button;
end;

constructor TPage.Build(AOwner: TComponent);
var
  I: Integer;

  procedure Place(Control: TControl; const AName: string; AParent: TWinControl);
  begin
    Control.Name := AName;
    Control.Parent := AParent;
  end;

begin
  inherited Create(AOwner);
  Name := 'Page';
  // The controls belong to the page, as a frame's do.
  Edit := TEdit.Create(Self);
  Place(Edit, 'Edit', Self);
  Edit.OnChange := @Changed;
  Edit.OnExit := @Exited;
  Box := TCheckBox.Create(Self);
  Place(Box, 'Box', Self);
  Box.Caption := '&Use system time ';
  Box.OnClick := @Clicked;
  Combo := TComboBox.Create(Self);
  Place(Combo, 'Combo', Self);
  Combo.Style := csDropDownList;
  Combo.Items.CommaText := 'UTC,Paris,Tokyo';
  Combo.OnChange := @Changed;
  Combo.OnSelect := @Selected;
  Radio := TRadioGroup.Create(Self);
  Place(Radio, 'Radio', Self);
  Radio.Items.CommaText := 'AD,BC';
  Radio.ItemIndex := 0;
  Radio.OnClick := @Clicked;
  Group := TCheckGroup.Create(Self);
  Place(Group, 'Group', Self);
  Group.Items.CommaText := 'Name,Date,Magnitude';
  Group.OnItemClick := @ItemClicked;
  List := TCheckListBox.Create(Self);
  Place(List, 'List', Self);
  List.Items.CommaText := 'Sun,Moon';
  List.OnItemClick := @ItemClicked;
  Track := TTrackBar.Create(Self);
  Place(Track, 'Track', Self);
  Track.Min := 0;
  Track.Max := 50;
  Track.OnChange := @Changed;
  Arrows := TUpDown.Create(Self);
  Place(Arrows, 'Arrows', Self);
  Arrows.OnClick := @Stepped;
  Push := TButton.Create(Self);
  Place(Push, 'Push', Self);
  Push.Caption := 'Now';
  Push.OnClick := @Pressed;
  Note := TLabel.Create(Self);
  Place(Note, 'Note', Self);
  Note.Caption := '12:00 UT';
  Inner := TPanel.Create(Self);
  Place(Inner, 'Inner', Self);
  Hidden := TEdit.Create(Self);
  Place(Hidden, 'Hidden', Inner);
  Map := TImage.Create(Self);
  Place(Map, 'Map', Self);
  Map.Picture.Bitmap.SetSize(4, 2);
  Angle := TAngle.Create(Self);
  Place(Angle, 'Angle', Self);
  Angle.OnChange := @Changed;
  Projection := TComboBox.Create(Self);
  Place(Projection, 'Projection', Self);
  Projection.Items.CommaText := 'HAI,MER,CAR';
  // The grid is on the second tab, not shown, as Catalog's are.
  Tabs := TPageControl.Create(Self);
  Place(Tabs, 'Tabs', Self);
  Tabs.SetBounds(0, 0, 300, 160);
  Tabs.AddTabSheet.Caption := 'Stars';
  Tabs.AddTabSheet.Caption := 'Nebulae';
  Tabs.PageIndex := 0;
  // Filling its tab, which has never been shown, the grid has no size yet,
  // as Catalog's grids have none behind the SwiftUI view.
  Grid := TStringGrid.Create(Self);
  Place(Grid, 'Grid', Tabs.Pages[1]);
  Grid.Align := alClient;
  Grid.FixedCols := 1;
  Grid.FixedRows := 1;
  with Grid.Columns.Add do
  begin
    Title.Caption := 'Type';
    PickList.CommaText := 'Star,Galaxy';
  end;
  Grid.Columns.Add.Title.Caption := 'Min';
  Grid.Columns.Add.Title.Caption := 'Path';
  Grid.RowCount := 30;
  Grid.Cells[2, 5] := '3';
  Grid.OnMouseDown := @GridDown;
  Grid.OnMouseUp := @GridUp;
  Grid.OnValidateEntry := @GridValidate;
  Grid.OnSetEditText := @GridEdited;
  Grid.OnEditingDone := @GridDone;
  Grid.OnDrawCell := @GridDrawn;
  // The SPICE file list is on a third tab, never shown.
  Tabs.AddTabSheet.Caption := 'Files';
  Files := TListView.Create(Self);
  Place(Files, 'Files', Tabs.Pages[2]);
  Files.Align := alClient;
  Files.ViewStyle := vsReport;
  Files.Checkboxes := True;
  Files.Columns.Add.Caption := 'File';
  Files.Columns.Add.Caption := 'From';
  for I := 1 to 40 do
    with Files.Items.Add do
    begin
      Caption := 'f' + IntToStr(I) + '.bsp';
      SubItems.Add('2026-0' + IntToStr(1 + I mod 9) + '-01');
    end;
  Files.OnItemChecked := @FileChecked;
  Files.OnContextPopup := @FilePopup;
  Menu := TPopupMenu.Create(Self);
  Menu.Name := 'Menu';
  RefreshItem := TMenuItem.Create(Self);
  RefreshItem.Name := 'Refresh';
  RefreshItem.Caption := 'Refresh';
  RefreshItem.OnClick := @RefreshClick;
  Menu.Items.Add(RefreshItem);
  Day := TDateEdit.Create(Self);
  Place(Day, 'Day', Self);
  Day.Date := EncodeDate(2026, 12, 23);
  Day.OnChange := @Changed;
  JDDay := TJDPicker.Create(Self);
  Place(JDDay, 'JDDay', Self);
  JDDay.JD := 2461397.5;
  JDDay.OnChange := @Changed;
  MonthsEdit := TEdit.Create(Self);
  Place(MonthsEdit, 'MonthsEdit', Self);
  Months := TUpDown.Create(Self);
  Place(Months, 'Months', Self);
  Months.Associate := MonthsEdit;
  Months.Min := 2;
  Months.Max := 12;
  Months.Position := 2;
  Days := TSpinEdit.Create(Self);
  Place(Days, 'Days', Tabs.Pages[2]);
  Days.MinValue := 1;
  Days.MaxValue := 365;
  Days.Value := 5;
  Days.OnChange := @Changed;
  Swatch := TShape.Create(Self);
  Place(Swatch, 'Swatch', Tabs.Pages[2]);
  Swatch.SetBounds(0, 0, 30, 20);
  Swatch.Brush.Color := clRed;
  Swatch.OnMouseUp := @SwatchUp;
  Pad := TPaintBox.Create(Self);
  Place(Pad, 'Pad', Tabs.Pages[2]);
  Pad.SetBounds(0, 0, 24, 24);
  Pad.OnMouseDown := @PadDown;
  Pad.OnMouseUp := @PadUp;
  // Sized alone a bitmap holds no pixels yet and reads as empty.
  Map.Picture.Bitmap.Canvas.Pixels[0, 0] := clRed;
end;

var
  Form: TForm;
  Page: TPage;
  Bridge: TSetupControls;
  Names: TStringList;
  Setup: TNativeSetup;
  Before: Integer;
  Owned: TForm;
  Holder: TPanel;
  Box: TCheckBox;
  Other: TSetupControls;
begin
  Application.Initialize;
  Form := TForm.CreateNew(nil);
  Page := TPage.Build(Form);
  Page.Parent := Form;
  Bridge := TSetupControls.Create(Page, @Page.Closed);
  Names := TStringList.Create;
  try
    Check(Bridge.Find('Edit') = Page.Edit, 'controls are found by name');
    Check((Bridge.Find('Missing') = nil) and (Bridge.Text('Missing') = ''),
      'an unknown name reads as empty');
    Bridge.SetText('Missing', 'x');
    Bridge.Press('Missing');
    Bridge.Step('Missing', True);
    Check(Bridge.Index('Missing') = -1, 'an unknown name has no selection');

    Bridge.SetText('Edit', '2026');
    Check((Page.Edit.Text = '2026') and (Page.Changes = 1), 'setting a field runs OnChange');
    Check(Page.Exits = 1, 'handing over a field''s text runs OnExit, as leaving it does');
    Bridge.SetText('Edit', '2026');
    Check((Page.Changes = 1) and (Page.Exits = 1), 'setting the same text runs nothing');
    Check(Bridge.Text('Edit') = '2026', 'a field reads its text');
    Check(Bridge.Text('Note') = '12:00 UT', 'a label reads its caption');
    Check(Bridge.Text('Box') = '&Use system time ', 'a check box reads its caption');

    Check(Length(Bridge.Picture('Map')) > 0, 'an image gives its picture');
    Check((Length(Bridge.Picture('Edit')) = 0) and (Length(Bridge.Picture('Missing')) = 0),
      'a control without a picture gives none');

    Page.Changes := 0;
    Page.Angle.Value := 10;
    Check(Bridge.Text('Angle') = '10.00d', 'an angle field reads its published text');
    Bridge.SetText('Angle', '0.5');
    Check((Page.Angle.Value = 0.5) and (Page.Changes = 1), 'setting an angle field runs OnChange');
    Bridge.SetText('Angle', '0.5');
    Bridge.SetText('Angle', 'half');
    Check((Page.Angle.Value = 0.5) and (Page.Changes = 1),
      'the same or an unreadable number runs nothing');
    Page.Changes := 0;

    Page.Projection.ItemIndex := -1;
    Page.Projection.Text := 'MER';
    Check(Bridge.Index('Projection') = 1, 'a pop-up whose text is an item reads as that item');

    Bridge.SetChecked('Box', True);
    Check(Page.Box.Checked and Bridge.Checked('Box') and (Page.Clicks = 1),
      'checking a box runs OnClick');

    Page.Changes := 0;
    Bridge.SetIndex('Combo', 1);
    Check((Page.Combo.ItemIndex = 1) and (Page.Selects = 1) and (Page.Changes = 1),
      'choosing in a pop-up runs OnSelect and OnChange');
    Bridge.SetIndex('Combo', 1);
    Check((Page.Selects = 1) and (Page.Changes = 1), 'choosing the same item runs nothing');
    Bridge.GetItems('Combo', Names);
    Check(Names.CommaText = 'UTC,Paris,Tokyo', 'a pop-up lists its items');

    Page.Clicks := 0;
    Bridge.SetIndex('Radio', 1);
    Check((Bridge.Index('Radio') = 1) and (Page.Clicks = 1), 'choosing in a radio group runs OnClick');
    Bridge.GetItems('Radio', Names);
    Check(Names.CommaText = 'AD,BC', 'a radio group lists its items');

    Bridge.SetItemChecked('Group', 2, True);
    Check(Page.Group.Checked[2] and Bridge.ItemChecked('Group', 2) and (Page.Items = 1),
      'checking a check group item runs OnItemClick');
    Bridge.SetItemChecked('List', 1, True);
    Check(Page.List.Checked[1] and Bridge.ItemChecked('List', 1) and (Page.Items = 2),
      'checking a check list item runs OnItemClick');
    Bridge.SetItemChecked('List', 7, True);
    Check(not Bridge.ItemChecked('List', 7) and (Page.Items = 2), 'an item out of range is ignored');

    Page.Changes := 0;
    Bridge.SetPosition('Track', 20);
    Check((Bridge.Position('Track') = 20) and (Page.Changes = 1), 'moving a slider runs OnChange');
    Check((Bridge.Minimum('Track') = 0) and (Bridge.Maximum('Track') = 50), 'a slider gives its range');

    Bridge.Step('Arrows', True);
    Check((Page.Steps = 1) and (Page.LastStep = btNext), 'the upper arrow steps up');
    Bridge.Step('Arrows', False);
    Check((Page.Steps = 2) and (Page.LastStep = btPrev), 'the lower arrow steps down');

    Bridge.Press('Push');
    Check(Page.Presses = 1, 'pressing a button runs OnClick');
    Page.Push.Enabled := False;
    Bridge.Press('Push');
    Check((Page.Presses = 1) and not Bridge.Enabled('Push'), 'a disabled button does not act');
    Page.Push.Enabled := True;

    Page.Inner.Enabled := False;
    Check(not Bridge.Enabled('Hidden'), 'a control in a disabled panel is disabled');
    Page.Inner.Enabled := True;
    Page.Inner.Visible := False;
    Check(not Bridge.Shown('Hidden') and Bridge.Shown('Edit'), 'a control in a hidden panel is not shown');
    Page.Inner.Visible := True;
    Page.Visible := False;
    Check(Bridge.Shown('Edit') and Bridge.Enabled('Edit'),
      'the page itself, hidden behind the SwiftUI view, does not hide its controls');
    Page.Visible := True;

    Check(Bridge.RowCount('Grid') = 30, 'a grid gives its rows, with its title row');
    Check(Bridge.Cell('Grid', 2, 5) = '3', 'a grid reads a cell');
    Check(Bridge.Cell('Grid', 9, 99) = '', 'a cell out of range reads as empty');
    // Pictures' archive grid names its columns in Columns, not in its cells.
    Check((Bridge.Cell('Grid', 1, 0) = 'Type') and (Bridge.Cell('Grid', 3, 0) = 'Path'),
      'a title cell reads its column''s title');
    Bridge.GetItems('Grid', Names);
    Check(Names.CommaText = 'Type,Min,Path', 'a grid lists its column titles');
    Bridge.GetPickList('Grid', 1, Names);
    Check(Names.CommaText = 'Star,Galaxy', 'a grid column gives its pick list');
    Bridge.GetPickList('Grid', 0, Names);
    Check(Names.Count = 0, 'the fixed column has no pick list');
    Bridge.SetCell('Grid', 2, 5, '7');
    Check((Page.Grid.Cells[2, 5] = '7') and (Page.Edits = 1), 'setting a cell runs OnSetEditText');
    Bridge.SetCell('Grid', 2, 5, 'seven');
    Bridge.SetCell('Grid', 2, 5, '7');
    Check((Page.Grid.Cells[2, 5] = '7') and (Page.Edits = 1),
      'a value the page refuses, or the same value, changes nothing');
    Check(Page.EditsDone = 1, 'setting a cell ends editing, once, as leaving it does');
    // Behind the SwiftUI view the page is hidden and never draws, so a page
    // that reads cells as it draws them would miss the change.
    Page.Visible := False;
    Bridge.SetCell('Grid', 3, 6, '42');
    Check(Page.Drawn = '42', 'a hidden grid draws a changed cell for the page to read');
    Page.Grid.Cells[3, 8] := 'b8';
    Page.Drawn := '';
    Bridge.PressCell('Grid', 3, 8);
    Check(Page.Drawn = 'b8', 'a hidden grid draws a clicked row');
    Page.Visible := True;
    Bridge.SetCell('Grid', 0, 5, 'x');
    Check(Page.Grid.Cells[0, 5] = '', 'the fixed column is not set');
    Bridge.PressCell('Grid', 2, 3);
    Check((Page.DownCol = 2) and (Page.DownRow = 3) and (Page.UpCol = 2) and (Page.UpRow = 3),
      'clicking a cell runs the mouse handlers at that cell, on a tab not shown');
    Bridge.PressCell('Grid', 0, 27);
    Check((Page.UpCol = 0) and (Page.UpRow = 27), 'a row out of view is scrolled to and clicked');
    Check(Page.Grid.Align = alClient, 'the grid keeps its alignment after a click');
    Bridge.SetIndex('Grid', 4);
    Check((Bridge.Index('Grid') = 4) and (Page.Grid.Row = 4), 'selecting a row selects it');
    Bridge.SetIndex('Grid', 0);
    Check(Bridge.Index('Grid') = 4, 'the title row is not selected');
    Bridge.SetIndex('Tabs', 1);
    Check((Bridge.Index('Tabs') = 1) and (Page.Tabs.PageIndex = 1), 'a page control shows a page');
    Bridge.SetIndex('Tabs', 0);

    Check(Bridge.RowCount('Files') = 41, 'a list view gives its items as rows, with a title row');
    Check((Bridge.Cell('Files', 0, 0) = 'File') and (Bridge.Cell('Files', 1, 0) = 'From'),
      'a list view''s title row holds its column titles');
    Check((Bridge.Cell('Files', 0, 3) = 'f3.bsp') and (Bridge.Cell('Files', 1, 3) = '2026-04-01'),
      'a list view row reads its caption and subitems');
    Check(Bridge.Cell('Files', 5, 3) = '', 'a list view cell out of range reads as empty');
    Bridge.SetItemChecked('Files', 2, True);
    Check(Page.Files.Items[2].Checked and Bridge.ItemChecked('Files', 2) and (Page.FileChecks >= 1),
      'checking a list view item runs OnItemChecked');
    Bridge.Popup('Files', 3);
    Check(Page.Popped = 'f3.bsp', 'a context menu opens at the item, on a tab not shown');
    Bridge.Popup('Files', 37);
    Check(Page.Popped = 'f37.bsp', 'a context menu opens at an item scrolled out of view');
    Bridge.Popup('Files', 99);
    Check(Page.Popped = 'f37.bsp', 'a row out of range opens nothing');
    Bridge.GetItems('Menu', Names);
    Check(Names.CommaText = 'Refresh', 'a pop-up menu lists its items');
    Check(Bridge.Text('Refresh') = 'Refresh', 'a menu item reads its caption, for a button');
    Bridge.Press('Refresh');
    Check(Page.Refreshed = 'f37.bsp', 'pressing a menu item runs it, for the item the menu opened at');
    Check(Page.Tabs.PageIndex = 0, 'opening a menu leaves the shown tab');

    Page.Changes := 0;
    Check(SameDate(Bridge.Day('Day'), EncodeDate(2026, 12, 23)), 'a date edit reads its day');
    Bridge.SetDay('Day', EncodeDate(2027, 1, 2));
    Check(SameDate(Page.Day.Date, EncodeDate(2027, 1, 2)) and (Page.Changes >= 1),
      'setting a date edit''s day runs OnChange');
    Check(SameDate(Bridge.Day('JDDay'), EncodeDate(2026, 12, 23)),
      'a Julian day picker reads its day');
    Page.Changes := 0;
    Bridge.SetDay('JDDay', EncodeDate(2026, 1, 1));
    Check((Abs(Page.JDDay.JD - 2461041.5) < 1e-6) and (Page.Changes = 1),
      'setting a Julian day picker''s day runs OnChange');
    Bridge.SetDay('JDDay', EncodeDate(2026, 1, 1));
    Check(Page.Changes = 1, 'setting the same day runs nothing');

    Check((Bridge.Position('Months') = 2) and (Bridge.Minimum('Months') = 2) and
      (Bridge.Maximum('Months') = 12), 'an up-down arrow gives its position and range');
    Bridge.SetPosition('Months', 6);
    Check((Page.Months.Position = 6) and (Bridge.Position('Months') = 6),
      'setting an up-down arrow''s position moves it');

    Page.Changes := 0;
    Bridge.SetText('Days', '9');
    Check((Page.Days.Value = 9) and (Page.Changes >= 1) and (Bridge.Text('Days') = '9'),
      'setting a spin field on a tab not shown sets its value and runs OnChange');
    Before := Page.Changes;
    Bridge.SetText('Days', '9');
    Bridge.SetText('Days', 'nine');
    Check((Page.Days.Value = 9) and (Page.Changes = Before),
      'the same or an unreadable number leaves a spin field');

    Check(Bridge.Color('Swatch') = $0000FF, 'a color swatch reads its color, as a TColor');
    Check(Bridge.Color('Edit') = -1, 'a control without a swatch reads as no color');
    Bridge.Press('Swatch');
    Check((Page.SwatchClicks = 1) and (Bridge.Color('Swatch') = $FF0000),
      'clicking a color swatch runs its mouse handler inside it, on a tab not shown');

    Bridge.Hold('Pad', True);
    Check(Page.PadEvents = 'd', 'holding a control runs only its mouse down, inside it');
    Bridge.Hold('Pad', False);
    Check(Page.PadEvents = 'du', 'letting it go runs its mouse up');
    Page.Pad.Enabled := False;
    Bridge.Hold('Pad', True);
    Bridge.Hold('Pad', False);
    Check(Page.PadEvents = 'du', 'a disabled control is not held');
    Page.Pad.Enabled := True;
    Bridge.Hold('Edit', True);
    Bridge.Hold('Nothing', True);

    // A layout whose content changes size refits its window through here.
    Bridge.Fit(580, 500);
    Bridge.OnFit := @Page.Fitted_;
    Bridge.Fit(580, 500);
    Bridge.Fit(0, 500);
    Bridge.Fit(580, 0);
    Check(Page.Fitted = '580x500 ', 'fitting passes on a real size, and nothing without a handler');

    Bridge.Close;
    Check(Page.Closes = 1, 'Escape in the SwiftUI view closes the window');
  finally
    Names.Free;
    Bridge.Free;
  end;

  // A form's own controls, moved into a panel that is then hidden.
  Owned := TForm.CreateNew(nil);
  Holder := TPanel.Create(Owned);
  Holder.Parent := Owned;
  Box := TCheckBox.Create(Owned);
  Box.Name := 'Box';
  Box.Parent := Holder;
  Holder.Visible := False;
  Other := TSetupControls.Create(Owned);
  try
    Check(Other.Find('Box') = Box, 'a form''s own controls are found through the form');
    Check(not Other.Shown('Box'), 'without its page named, a hidden holder hides them');
    Other.Page := Holder;
    Check(Other.Shown('Box') and Other.Enabled('Box'),
      'with the holder as the page, its controls are shown and available');
    Box.Enabled := False;
    Check(not Other.Enabled('Box'), 'a disabled control in the holder is disabled');
    Box.Enabled := True;
  finally
    Other.Free;
  end;
  Holder.Visible := True;
  // LCL queues a resize of a shown or hidden control; freeing its form with
  // the call still queued fails as the program ends.
  Application.ProcessMessages;

  if NSClassFromString(NSStr('CDCNativeSetup')) = nil then
  begin
    Check(not NativeSetupLinked, 'without the Swift object the SwiftUI windows are not linked');
    Check(ShowNativeSetup(Form, Page, 'datetime') = nil, 'without the Swift object there is no SwiftUI view');
    Check(Page.Visible, 'without the Swift object the Lazarus page stays');
    Form.Free;
    Owned.Free;
    WriteLn('PASS: without the Swift object Setup windows keep their Lazarus pages');
    Exit;
  end;

  Check(NativeSetupLinked, 'with the Swift object the SwiftUI windows are linked');
  Check(ShowNativeSetup(Form, Page, 'no such layout') = nil, 'an unknown layout is refused');
  Check(Page.Visible, 'a refused layout leaves the page');
  Form.Caption := 'Chart, coordinates';
  Setup := ShowNativeSetup(Form, Page, 'datetime', 'Date & Time');
  Check(Setup <> nil, 'with the Swift object the Date / time layout exists');
  // Cocoa reads the caption back from the window, where the doubled
  // ampersand shows as one.
  Check(String(NSView(Form.Handle).window.title.UTF8String) = 'Date & Time',
    'a title names the window and shows its ampersand');
  Check(not Page.Visible, 'the Lazarus page is hidden behind it');
  Check((Form.ClientWidth > 400) and (Form.ClientHeight > 300), 'the window takes the layout''s size');
  Form.Show;
  Application.ProcessMessages;
  Check(NSView(Form.Handle).subviews.count > 0, 'the SwiftUI view is in the window');
  Form.Hide;
  Form.Caption := 'Chart, coordinates';
  Form.Show;
  Application.ProcessMessages;
  Check(String(NSView(Form.Handle).window.title.UTF8String) = 'Date & Time',
    'the title stays when the form sets its caption again');
  Before := Page.Presses;
  Setup.Reload;
  Check(Page.Presses = Before, 'reloading reads the page without acting on it');
  Setup.Controls.Close;
  Application.ProcessMessages;
  Check(not Form.Visible, 'closing from the SwiftUI view closes the window');
  Form.Free;
  Setup := ShowNativeSetup(Owned, Holder, 'datetime', '', Owned);
  Check((Setup <> nil) and (Setup.Controls.Find('Box') = Box) and Setup.Controls.Shown('Box'),
    'a layout over a form''s own controls finds and shows them');
  Check(not Holder.Visible, 'the holder is hidden behind it, not the form');
  Application.ProcessMessages;
  Owned.Free;
  WriteLn('PASS: ', Checks, ' native setup checks');
end.
