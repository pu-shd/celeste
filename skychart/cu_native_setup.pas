// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_native_setup;

{ A Setup window laid out with SwiftUI on macOS (macos/NativeSetup.swift).

  The Lazarus page stays and does the work, hidden: the SwiftUI view reads
  and sets its controls by name through TSetupControls, so every rule the
  page has (date rollover, time zones, which fields are enabled, Apply)
  stays the same, and Linux and upstream keep the page as it is. Setting a
  value runs the control's own change handler, as a click or keystroke
  would. TLiveSettings (cu_live_settings) then applies the change to the
  chart, as it does for the Lazarus page.

  Without the Swift object (native tools that reuse these units) the
  Lazarus page shows as before. }

{$mode objfpc}{$H+}
{$ifdef LCLCocoa}{$modeswitch objectivec1}{$endif}

interface

uses
  Classes, SysUtils, Controls, Forms {$ifdef LCLCocoa}, CocoaAll{$endif};

resourcestring
  { Names of Setup windows on macOS, in Mac title case and named for what
    they set. }
  rsChartFeatures = 'Chart Features';
  rsCoordinates = 'Coordinates';
  rsDateAndTime = 'Date & Time';
  { Date & Time with the calendar's setting, which moves there. }
  rsDateTimeAndCalendar = 'Date, Time, & Calendar';
  { Setup > General's two pages left on macOS, each a window of its own. }
  rsTelescopeSettings = 'Telescope Settings';
  rsSAMPSettings = 'SAMP Settings';
  { Telescope > Connect telescope, and its window, on macOS. }
  rsTelescopeConnection = 'Telescope Connection';
  rsHandpad = 'Handpad';
  rsHandpadNote = 'Once connected, a mount that can move each axis is moved from here.';
  { Update > Install object catalog, and its window, on macOS. }
  rsManageObjectCatalog = 'Manage Object Catalog';
  rsRemoveCatalogQ = 'Remove “%s”?';
  rsRemoveCatalogNote = 'Its files are deleted from your Mac. You can install it again at any time.';
  rsAlsoRemoves = 'This also removes %s, which share its files.';
  rsInstallFirst = 'Install “%s” first.';
  rsNeedsCatalog = '“%s” needs the “%s” catalog, which isn''t installed.';

type
  TSetupFitEvent = procedure(Width, Height: Integer) of object;

  { Reads and sets the controls owned by Root, found by name. An unknown
    name reads as empty or zero and is ignored when set. }
  TSetupControls = class
  private
    FRoot: TComponent;
    FPage: TControl;
    FOnClose: TNotifyEvent;
    FOnFit: TSetupFitEvent;
  public
    constructor Create(Root: TComponent; OnClose: TNotifyEvent = nil);
    function Find(const Name: string): TComponent;
    { Text of an edit or pop-up, a control's published Text (an angle
      field, as 010d30m00s), or a label's, check box's or menu item's
      caption. }
    function Text(const Name: string): string;
    procedure SetText(const Name, Value: string);
    function Checked(const Name: string): Boolean;
    procedure SetChecked(const Name: string; Value: Boolean);
    { Selected item of a pop-up, radio group or list, the selected row of a
      string grid, or the page a page control shows. }
    function Index(const Name: string): Integer;
    procedure SetIndex(const Name: string; Value: Integer);
    { Items of a pop-up, radio group, check group or list, the column
      titles of a string grid, or the captions of a pop-up menu's items. }
    procedure GetItems(const Name: string; List: TStrings);
    { A string grid's rows, counting its title row, and its cells. A list
      view reads the same way: row 0 holds its column titles, and each item
      is a row after it, its caption then its subitems. }
    function RowCount(const Name: string): Integer;
    function Cell(const Name: string; Col, Row: Integer): string;
    { Sets a cell as typing does: the grid's OnValidateEntry may change the
      value, then OnSetEditText runs. }
    procedure SetCell(const Name: string; Col, Row: Integer; const Value: string);
    { Clicks a cell: the grid's mouse handlers run at the cell, as a click
      runs them, so the page toggles, chooses or downloads as it would. }
    procedure PressCell(const Name: string; Col, Row: Integer);
    { The pick list of a string grid's column. }
    procedure GetPickList(const Name: string; Col: Integer; List: TStrings);
    { The picture an image shows, in the graphic's own file format (BMP for
      a bitmap), or empty when there is none. }
    function Picture(const Name: string): TBytes;
    { A check group's or check list's item, or a list view's item (0 for
      the first item), whose OnItemChecked runs as for a click. }
    function ItemChecked(const Name: string; Item: Integer): Boolean;
    procedure SetItemChecked(const Name: string; Item: Integer; Value: Boolean);
    { A slider's or up-down arrow's position and range. }
    function Position(const Name: string): Integer;
    procedure SetPosition(const Name: string; Value: Integer);
    function Minimum(const Name: string): Integer;
    function Maximum(const Name: string): Integer;
    { Whether the control and every parent is enabled, and visible. }
    function Enabled(const Name: string): Boolean;
    function Shown(const Name: string): Boolean;
    { Clicks a button, a menu item, as a pop-up menu's items, or a color
      swatch (a shape), whose mouse handlers run at its middle as a click
      runs them, so the page opens its color dialog. }
    procedure Press(const Name: string);
    { A color swatch's color: a shape's brush, as a TColor; -1 for none. }
    function Color(const Name: string): Integer;
    { Holds a control down, or lets it go: its mouse down, or its mouse up,
      runs at its middle, as a press held on it runs them. Telescope
      Connection's handpad moves the mount while an arrow is held. }
    procedure Hold(const Name: string; Down: Boolean);
    { The day a date field shows, as a TDateTime: a date edit's Date, or a
      Julian day picker's JD. Setting it runs the field's OnChange. }
    function Day(const Name: string): TDateTime;
    procedure SetDay(const Name: string; Value: TDateTime);
    { Opens a list view's context menu at Row (1 for its first item), as a
      right click does: the page's OnContextPopup runs at the item, so its
      menu items then act on that item. The menu itself does not show. }
    procedure Popup(const Name: string; Row: Integer);
    { An up-down arrow's click: Up for the upper arrow. }
    procedure Step(const Name: string; Up: Boolean);
    procedure Close;
    { Sizes the window's content to Width by Height, as the layout's
      content grows or shrinks. }
    procedure Fit(Width, Height: Integer);
    property Root: TComponent read FRoot;
    property OnFit: TSetupFitEvent read FOnFit write FOnFit;
    { The hidden control holding the page, where Enabled and Shown stop
      looking at parents; Root itself when it is a control. }
    property Page: TControl read FPage write FPage;
  private
    procedure SetNumber(C: TComponent; const Value: string);
    procedure SetSpinValue(C: TComponent; const Value: string);
  end;

{$ifdef LCLCocoa}
type
  TNativeSetup = class
  private
    FHost: NSObject;
    FTarget: NSObject;
    FControls: TSetupControls;
    FForm: TCustomForm;
    { Set for a layout shown in a panel of the window (ShowNativePanel). }
    FPanel: TWinControl;
    FOldShow: TNotifyEvent;
    FTitle: string;
    procedure FormShow(Sender: TObject);
    procedure CloseForm(Sender: TObject);
    procedure FitForm(Width, Height: Integer);
    procedure Place;
    procedure MakeKey(Data: PtrInt);
  public
    destructor Destroy; override;
    { Reads every control again, after the page changed them. }
    procedure Reload;
    property Controls: TSetupControls read FControls;
    { The CDCNativeSetup, for tests. }
    property Host: NSObject read FHost;
  end;

{ True when the Swift object, with the SwiftUI Setup windows, is linked. }
function NativeSetupLinked: Boolean;

{ Shows Form's Page (a frame or panel) as the SwiftUI layout named Layout,
  e.g. 'datetime'. Returns nil, leaving the Lazarus page, without the Swift
  object or that layout. A Title, when given, names the window each time it
  shows, over the caption the form sets itself. The layout names the
  controls Root owns, the Page by default; a form's own controls, in a panel
  made to hold them, are owned by the form. The result is freed with the
  form. }
function ShowNativeSetup(Form: TCustomForm; Page: TWinControl; const Layout: string;
  const Title: string = ''; Root: TComponent = nil): TNativeSetup;

{ Shows the SwiftUI layout named Layout in Panel, a part of Form, beside the
  form's other controls, which stay. The layout names the controls Form owns.
  The panel takes the layout's width; its height is the window's. Returns
  nil, leaving the panel empty, without the Swift object or that layout. The
  result is freed with the form. }
function ShowNativePanel(Form: TCustomForm; Panel: TWinControl;
  const Layout: string): TNativeSetup;

{ The controls Root owns, for SwiftUI content shown outside a Lazarus
  window, such as a pane of the Settings window. Page is where Enabled and
  Shown stop looking at parents. Nothing closes or resizes a window through
  them. The caller keeps Controls, and releases the result, a
  CDCSetupControls, when it frees them. }
function NativeSetupTarget(Root: TComponent; Page: TControl;
  out Controls: TSetupControls): NSObject;
{$endif}

implementation

uses
  Types, Math, TypInfo, Graphics, StdCtrls, ExtCtrls, ComCtrls, CheckLst, Buttons, Grids,
  GroupedEdit, Menus, EditBtn, Spin
  {$ifdef LCLCocoa}, cu_window_toolbar{$endif};

type
  { Reaches a field's OnExit, which TWinControl keeps protected. }
  TExitAccess = class(TWinControl);
  { Reaches a control's mouse handlers, which TControl keeps protected. }
  TMouseAccess = class(TControl);

constructor TSetupControls.Create(Root: TComponent; OnClose: TNotifyEvent);
begin
  inherited Create;
  FRoot := Root;
  if Root is TControl then
    FPage := TControl(Root);
  FOnClose := OnClose;
end;

function TSetupControls.Find(const Name: string): TComponent;
begin
  Result := nil;
  if (FRoot <> nil) and (Name <> '') then
    Result := FRoot.FindComponent(Name);
end;

function TSetupControls.Text(const Name: string): string;
var
  C: TComponent;
begin
  C := Find(Name);
  if C is TCustomEdit then
    Result := TCustomEdit(C).Text
  else if C is TCustomComboBox then
    Result := TCustomComboBox(C).Text
  else if (C is TControl) and IsPublishedProp(C, 'Text') then
    Result := GetStrProp(C, 'Text')
  else if C is TControl then
    Result := TControl(C).Caption
  else if C is TMenuItem then
    Result := TMenuItem(C).Caption
  else
    Result := '';
end;

procedure TSetupControls.SetText(const Name, Value: string);
var
  C: TComponent;
begin
  C := Find(Name);
  if C is TCustomFloatSpinEdit then
    SetSpinValue(C, Value)
  else if C is TCustomEdit then
  begin
    // Setting the text runs OnChange, as typing does. The SwiftUI field
    // hands its text over when editing ends, as leaving a field does, so
    // OnExit runs too: some pages, like Observatory's latitude, act then.
    if TCustomEdit(C).Text <> Value then
    begin
      TCustomEdit(C).Text := Value;
      if Assigned(TExitAccess(C).OnExit) then
        TExitAccess(C).OnExit(C);
    end;
  end
  else if C is TCustomComboBox then
  begin
    if TCustomComboBox(C).Text <> Value then
    begin
      TCustomComboBox(C).Text := Value;
      if Assigned(TComboBox(C).OnChange) then
        TComboBox(C).OnChange(C);
    end;
  end
  else if C is TCustomAbstractGroupedEdit then
  begin
    // A folder or file field: its inner edit runs OnChange.
    if TControl(C).Caption <> Value then
      TControl(C).Caption := Value;
  end
  else if (C <> nil) and IsPublishedProp(C, 'Value') and
    (PropType(C, 'Value') = tkFloat) then
    SetNumber(C, Value);
end;

procedure TSetupControls.SetSpinValue(C: TComponent; const Value: string);
var
  Spin: TCustomFloatSpinEdit;
  Number: Double;
  Point: TFormatSettings;
begin
  Spin := TCustomFloatSpinEdit(C);
  // A spin field reads its Value from its text only through its handle,
  // which a field on the hidden page may lack, so set Value itself. That
  // runs OnChange only with a handle; the page's handler reads Value, so
  // running it here as well is harmless.
  Point := DefaultFormatSettings;
  Point.DecimalSeparator := '.';
  if not TryStrToFloat(Trim(Value), Number, Point) or SameValue(Spin.Value, Number) then
    Exit;
  Spin.Value := Number;
  if Assigned(TFloatSpinEdit(Spin).OnChange) then
    TFloatSpinEdit(Spin).OnChange(Spin);
end;

procedure TSetupControls.SetNumber(C: TComponent; const Value: string);
var
  Number: Double;
  Point: TFormatSettings;
  Handler: TMethod;
begin
  // A control that holds a number, such as Celeste's angle field TRaDec:
  // the SwiftUI view sends a decimal, and setting Value runs no handler, so
  // its OnChange runs here, as typing in it does.
  Point := DefaultFormatSettings;
  Point.DecimalSeparator := '.';
  if not TryStrToFloat(Trim(Value), Number, Point) then
    Exit;
  if GetFloatProp(C, 'Value') = Number then
    Exit;
  SetFloatProp(C, 'Value', Number);
  if IsPublishedProp(C, 'OnChange') then
  begin
    Handler := GetMethodProp(C, 'OnChange');
    if Handler.Code <> nil then
      TNotifyEvent(Handler)(C);
  end;
end;

function TSetupControls.Picture(const Name: string): TBytes;
var
  C: TComponent;
  Source: TObject;
  Stream: TBytesStream;
begin
  Result := nil;
  C := Find(Name);
  // TImage and Celeste's TZoomImage both publish Picture.
  if (C = nil) or not IsPublishedProp(C, 'Picture') then
    Exit;
  Source := GetObjectProp(C, 'Picture');
  if not (Source is TPicture) or (TPicture(Source).Graphic = nil) or
    TPicture(Source).Graphic.Empty then
    Exit;
  Stream := TBytesStream.Create;
  try
    TPicture(Source).Graphic.SaveToStream(Stream);
    Result := Copy(Stream.Bytes, 0, Stream.Size);
  finally
    Stream.Free;
  end;
end;

function TSetupControls.Checked(const Name: string): Boolean;
var
  C: TComponent;
begin
  C := Find(Name);
  Result := (C is TCustomCheckBox) and (TCustomCheckBox(C).State = cbChecked);
end;

procedure TSetupControls.SetChecked(const Name: string; Value: Boolean);
var
  C: TComponent;
begin
  C := Find(Name);
  // Changing Checked runs OnClick and OnChange, as a click does.
  if (C is TCustomCheckBox) and (Checked(Name) <> Value) then
    if Value then
      TCustomCheckBox(C).State := cbChecked
    else
      TCustomCheckBox(C).State := cbUnchecked;
end;

function TSetupControls.Index(const Name: string): Integer;
var
  C: TComponent;
begin
  C := Find(Name);
  if C is TCustomComboBox then
  begin
    Result := TCustomComboBox(C).ItemIndex;
    // A pop-up whose text was set to one of its items shows that item.
    if Result < 0 then
      Result := TCustomComboBox(C).Items.IndexOf(TCustomComboBox(C).Text);
  end
  else if C is TCustomRadioGroup then
    Result := TCustomRadioGroup(C).ItemIndex
  else if C is TCustomListBox then
    Result := TCustomListBox(C).ItemIndex
  else if C is TCustomStringGrid then
    Result := TCustomStringGrid(C).Selection.Top
  else if C is TCustomTabControl then
    Result := TCustomTabControl(C).PageIndex
  else
    Result := -1;
end;

procedure TSetupControls.SetIndex(const Name: string; Value: Integer);
var
  C: TComponent;
begin
  C := Find(Name);
  if Index(Name) = Value then
    Exit;
  // Setting ItemIndex runs no handler in a pop-up or list, so run the one
  // a click runs.
  if C is TCustomComboBox then
  begin
    TCustomComboBox(C).ItemIndex := Value;
    if Assigned(TComboBox(C).OnSelect) then
      TComboBox(C).OnSelect(C);
    if Assigned(TComboBox(C).OnChange) then
      TComboBox(C).OnChange(C);
  end
  else if C is TCustomRadioGroup then
    // A radio group runs OnClick itself when ItemIndex changes.
    TCustomRadioGroup(C).ItemIndex := Value
  else if C is TCustomListBox then
  begin
    TCustomListBox(C).ItemIndex := Value;
    if Assigned(TListBox(C).OnClick) then
      TListBox(C).OnClick(C);
  end
  else if (C is TStringGrid) and (Value >= TStringGrid(C).FixedRows) and
    (Value < TStringGrid(C).RowCount) then
  begin
    // The page's buttons act on the selection's top row, or on Row.
    TStringGrid(C).Row := Value;
    TStringGrid(C).Selection := Rect(0, Value, 0, Value);
  end
  else if C is TPageControl then
    // A page control runs OnChange itself when the page changes.
    TPageControl(C).PageIndex := Value;
end;

procedure TSetupControls.GetItems(const Name: string; List: TStrings);
var
  C: TComponent;
  Col: Integer;
begin
  List.Clear;
  C := Find(Name);
  if C is TCustomComboBox then
    List.Assign(TCustomComboBox(C).Items)
  else if C is TCustomRadioGroup then
    List.Assign(TCustomRadioGroup(C).Items)
  else if C is TCustomCheckGroup then
    List.Assign(TCustomCheckGroup(C).Items)
  else if C is TCustomListBox then
    List.Assign(TCustomListBox(C).Items)
  else if C is TStringGrid then
    for Col := 0 to TStringGrid(C).Columns.Count - 1 do
      List.Add(TStringGrid(C).Columns[Col].Title.Caption)
  else if C is TPopupMenu then
    for Col := 0 to TPopupMenu(C).Items.Count - 1 do
      List.Add(TPopupMenu(C).Items[Col].Caption);
end;

function TSetupControls.RowCount(const Name: string): Integer;
var
  C: TComponent;
begin
  C := Find(Name);
  if C is TCustomStringGrid then
    Result := TCustomStringGrid(C).RowCount
  else if C is TCustomListView then
    Result := TCustomListView(C).Items.Count + 1
  else
    Result := 0;
end;

function ListViewCell(View: TListView; Col, Row: Integer): string;
var
  Item: TListItem;
begin
  Result := '';
  if (Col < 0) or (Row < 0) or (Row > View.Items.Count) then
    Exit;
  if Row = 0 then
  begin
    if Col < View.Columns.Count then
      Result := View.Columns[Col].Caption;
    Exit;
  end;
  Item := View.Items[Row - 1];
  if Col = 0 then
    Result := Item.Caption
  else if Col <= Item.SubItems.Count then
    Result := Item.SubItems[Col - 1];
end;

{ A grid's cell. A grid with Columns shows each column's title in its title
  row, which the cells there do not hold, as in Pictures' archive grid. }
function GridCell(Grid: TStringGrid; Col, Row: Integer): string;
begin
  Result := Grid.Cells[Col, Row];
  if (Result = '') and (Row < Grid.FixedRows) and Grid.Columns.Enabled and
    (Col >= Grid.FixedCols) and (Col - Grid.FixedCols < Grid.Columns.Count) then
    Result := Grid.Columns[Col - Grid.FixedCols].Title.Caption;
end;

function TSetupControls.Cell(const Name: string; Col, Row: Integer): string;
var
  C: TComponent;
begin
  C := Find(Name);
  Result := '';
  if (C is TCustomStringGrid) and (Col >= 0) and (Col < TCustomStringGrid(C).ColCount) and
    (Row >= 0) and (Row < TCustomStringGrid(C).RowCount) then
    Result := GridCell(TStringGrid(C), Col, Row)
  else if C is TListView then
    Result := ListViewCell(TListView(C), Col, Row);
end;

{ Some pages read a grid's cells into their settings only as they draw
  them: Pictures' archive grid does. Behind the SwiftUI view the page is
  hidden and never draws, so a changed row is drawn on a bitmap, off
  screen, for the page to read. }
procedure DrawHiddenRow(Grid: TStringGrid; Row: Integer);
var
  Bitmap: TBitmap;
  Col: Integer;
  Box: TRect;
begin
  if Grid.IsVisible or not Assigned(Grid.OnDrawCell) or Grid.Canvas.HandleAllocated then
    Exit;
  Bitmap := TBitmap.Create;
  try
    Bitmap.SetSize(Max(Grid.Width, 1), Max(Grid.DefaultRowHeight, 1));
    Grid.Canvas.Handle := Bitmap.Canvas.Handle;
    try
      for Col := 0 to Grid.ColCount - 1 do
      begin
        Box := Rect(0, 0, Max(Grid.ColWidths[Col], 1), Bitmap.Height);
        Grid.OnDrawCell(Grid, Col, Row, Box, []);
      end;
    finally
      Grid.Canvas.Handle := 0;
    end;
  finally
    Bitmap.Free;
  end;
end;

procedure TSetupControls.SetCell(const Name: string; Col, Row: Integer; const Value: string);
var
  C: TComponent;
  Grid: TStringGrid;
  Old, New: string;
begin
  C := Find(Name);
  if not (C is TStringGrid) then
    Exit;
  Grid := TStringGrid(C);
  if (Col < Grid.FixedCols) or (Col >= Grid.ColCount) or (Row < Grid.FixedRows) or
    (Row >= Grid.RowCount) then
    Exit;
  Old := Grid.Cells[Col, Row];
  New := Value;
  if Old = New then
    Exit;
  if Assigned(Grid.OnValidateEntry) then
    Grid.OnValidateEntry(Grid, Col, Row, Old, New);
  // A value the page refuses leaves the cell as it was.
  if New = Old then
    Exit;
  Grid.Cells[Col, Row] := New;
  if Assigned(Grid.OnSetEditText) then
    Grid.OnSetEditText(Grid, Col, Row, New);
  // The SwiftUI field hands its text over when editing ends, so editing
  // ends here too: some pages, like Update's online pictures, keep their
  // cells then.
  if Assigned(Grid.OnEditingDone) then
    Grid.OnEditingDone(Grid);
  DrawHiddenRow(Grid, Row);
end;

procedure TSetupControls.PressCell(const Name: string; Col, Row: Integer);
var
  C: TComponent;
  Grid: TStringGrid;
  Box: TRect;
  X, Y: Integer;
begin
  C := Find(Name);
  if not (C is TStringGrid) then
    Exit;
  Grid := TStringGrid(C);
  if (Col < 0) or (Col >= Grid.ColCount) or (Row < Grid.FixedRows) or
    (Row >= Grid.RowCount) then
    Exit;
  // The handlers find the cell from the point, so the row must be in view.
  if (Row < Grid.TopRow) or (Row >= Grid.TopRow + Max(Grid.VisibleRowCount, 1)) then
    Grid.TopRow := Row;
  Box := Grid.CellRect(Col, Row);
  X := (Box.Left + Box.Right) div 2;
  Y := (Box.Top + Box.Bottom) div 2;
  if Assigned(Grid.OnMouseDown) then
    Grid.OnMouseDown(Grid, mbLeft, [], X, Y);
  if Assigned(Grid.OnMouseUp) then
    Grid.OnMouseUp(Grid, mbLeft, [], X, Y);
  DrawHiddenRow(Grid, Row);
end;

procedure TSetupControls.GetPickList(const Name: string; Col: Integer; List: TStrings);
var
  C: TComponent;
  Grid: TStringGrid;
begin
  List.Clear;
  C := Find(Name);
  if not (C is TStringGrid) then
    Exit;
  Grid := TStringGrid(C);
  // Columns start after the fixed column.
  if (Col >= Grid.FixedCols) and (Col - Grid.FixedCols < Grid.Columns.Count) then
    List.Assign(Grid.Columns[Col - Grid.FixedCols].PickList);
end;

function TSetupControls.ItemChecked(const Name: string; Item: Integer): Boolean;
var
  C: TComponent;
begin
  C := Find(Name);
  Result := False;
  if (C is TCustomCheckGroup) and (Item >= 0) and (Item < TCustomCheckGroup(C).Items.Count) then
    Result := TCustomCheckGroup(C).Checked[Item]
  else if (C is TCustomCheckListBox) and (Item >= 0) and (Item < TCustomCheckListBox(C).Count) then
    Result := TCustomCheckListBox(C).Checked[Item]
  else if (C is TCustomListView) and (Item >= 0) and (Item < TCustomListView(C).Items.Count) then
    Result := TCustomListView(C).Items[Item].Checked;
end;

procedure TSetupControls.SetItemChecked(const Name: string; Item: Integer; Value: Boolean);
var
  C: TComponent;
begin
  C := Find(Name);
  if ItemChecked(Name, Item) = Value then
    Exit;
  if (C is TCustomCheckGroup) and (Item >= 0) and (Item < TCustomCheckGroup(C).Items.Count) then
  begin
    TCustomCheckGroup(C).Checked[Item] := Value;
    if Assigned(TCheckGroup(C).OnItemClick) then
      TCheckGroup(C).OnItemClick(C, Item);
  end
  else if (C is TCustomCheckListBox) and (Item >= 0) and (Item < TCustomCheckListBox(C).Count) then
  begin
    TCustomCheckListBox(C).Checked[Item] := Value;
    if Assigned(TCheckListBox(C).OnItemClick) then
      TCheckListBox(C).OnItemClick(C, Item);
  end
  else if (C is TListView) and (Item >= 0) and (Item < TListView(C).Items.Count) then
  begin
    // Setting Checked runs OnItemChecked only once the list has a handle,
    // which a list on a hidden page may not; the page's handler reads every
    // item, so running it again is harmless.
    TListView(C).Items[Item].Checked := Value;
    if Assigned(TListView(C).OnItemChecked) then
      TListView(C).OnItemChecked(C, TListView(C).Items[Item]);
  end;
end;

function TSetupControls.Position(const Name: string): Integer;
var
  C: TComponent;
begin
  C := Find(Name);
  if C is TCustomTrackBar then
    Result := TCustomTrackBar(C).Position
  else if C is TCustomUpDown then
    Result := TUpDown(C).Position
  else
    Result := 0;
end;

procedure TSetupControls.SetPosition(const Name: string; Value: Integer);
var
  C: TComponent;
begin
  C := Find(Name);
  // Changing Position runs OnChange.
  if (C is TCustomTrackBar) and (TCustomTrackBar(C).Position <> Value) then
    TCustomTrackBar(C).Position := Value
  // An up-down arrow shows its position in the field it is tied to.
  else if (C is TCustomUpDown) and (TUpDown(C).Position <> Value) then
    TUpDown(C).Position := Value;
end;

function TSetupControls.Minimum(const Name: string): Integer;
var
  C: TComponent;
begin
  C := Find(Name);
  if C is TCustomTrackBar then
    Result := TCustomTrackBar(C).Min
  else if C is TCustomUpDown then
    Result := TUpDown(C).Min
  else
    Result := 0;
end;

function TSetupControls.Maximum(const Name: string): Integer;
var
  C: TComponent;
begin
  C := Find(Name);
  if C is TCustomTrackBar then
    Result := TCustomTrackBar(C).Max
  else if C is TCustomUpDown then
    Result := TUpDown(C).Max
  else
    Result := 0;
end;

function TSetupControls.Enabled(const Name: string): Boolean;
var
  C: TComponent;
  Control: TControl;
begin
  C := Find(Name);
  Result := C is TControl;
  if not Result then
    Exit;
  Control := TControl(C);
  // The page itself is hidden behind the SwiftUI view, so stop at it.
  while (Control <> nil) and (Control <> FPage) do
  begin
    if not Control.Enabled then
      Exit(False);
    Control := Control.Parent;
  end;
end;

function TSetupControls.Shown(const Name: string): Boolean;
var
  C: TComponent;
  Control: TControl;
begin
  C := Find(Name);
  Result := C is TControl;
  if not Result then
    Exit;
  Control := TControl(C);
  while (Control <> nil) and (Control <> FPage) and not (Control is TTabSheet) do
  begin
    if not Control.Visible then
      Exit(False);
    Control := Control.Parent;
  end;
end;

procedure TSetupControls.Press(const Name: string);
var
  C: TComponent;
begin
  C := Find(Name);
  if (C is TCustomButton) and Enabled(Name) then
    TCustomButton(C).Click
  else if (C is TCustomSpeedButton) and Enabled(Name) then
    TCustomSpeedButton(C).Click
  else if (C is TMenuItem) and TMenuItem(C).Enabled then
    TMenuItem(C).Click
  else if (C is TShape) and Enabled(Name) then
    with TShape(C) do
    begin
      if Assigned(OnMouseDown) then
        OnMouseDown(C, mbLeft, [], Width div 2, Height div 2);
      if Assigned(OnMouseUp) then
        OnMouseUp(C, mbLeft, [], Width div 2, Height div 2);
    end;
end;

procedure TSetupControls.Hold(const Name: string; Down: Boolean);
var
  C: TComponent;
  Control: TMouseAccess;
begin
  C := Find(Name);
  if not (C is TControl) or not Enabled(Name) then
    Exit;
  Control := TMouseAccess(C);
  if Down and Assigned(Control.OnMouseDown) then
    Control.OnMouseDown(C, mbLeft, [], Control.Width div 2, Control.Height div 2)
  else if not Down and Assigned(Control.OnMouseUp) then
    Control.OnMouseUp(C, mbLeft, [], Control.Width div 2, Control.Height div 2);
end;

function TSetupControls.Color(const Name: string): Integer;
var
  C: TComponent;
begin
  C := Find(Name);
  if C is TShape then
    Result := ColorToRGB(TShape(C).Brush.Color)
  else
    Result := -1;
end;

const
  { Julian day of TDateTime 0, 30 December 1899 at 0h. }
  DateTimeJD = 2415018.5;

function TSetupControls.Day(const Name: string): TDateTime;
var
  C: TComponent;
begin
  C := Find(Name);
  Result := 0;
  if C = nil then
    Exit;
  // Celeste's TJDDatePicker publishes JD.
  if IsPublishedProp(C, 'JD') and (PropType(C, 'JD') = tkFloat) then
    Result := GetFloatProp(C, 'JD') - DateTimeJD
  else if C is TDateEdit then
    Result := TDateEdit(C).Date;
end;

procedure TSetupControls.SetDay(const Name: string; Value: TDateTime);
var
  C: TComponent;
  Handler: TMethod;
begin
  C := Find(Name);
  if (C = nil) or (Day(Name) = Value) then
    Exit;
  if IsPublishedProp(C, 'JD') and (PropType(C, 'JD') = tkFloat) then
    SetFloatProp(C, 'JD', Value + DateTimeJD)
  else if C is TDateEdit then
    TDateEdit(C).Date := Value
  else
    Exit;
  // Picking a day runs OnChange; setting the property may not.
  if IsPublishedProp(C, 'OnChange') then
  begin
    Handler := GetMethodProp(C, 'OnChange');
    if Handler.Code <> nil then
      TNotifyEvent(Handler)(C);
  end;
end;

procedure TSetupControls.Popup(const Name: string; Row: Integer);
var
  C: TComponent;
  View: TListView;
  Item: TListItem;
  X, Y: Integer;
  Handled: Boolean;
begin
  C := Find(Name);
  if not (C is TListView) then
    Exit;
  View := TListView(C);
  if (Row < 1) or (Row > View.Items.Count) or not Assigned(View.OnContextPopup) then
    Exit;
  // The handler finds the item under the point with GetItemAt, which needs
  // the list's handle and the item in view. On Cocoa an item's DisplayRect
  // is not in GetItemAt's coordinates, so look for the point with
  // GetItemAt itself, down the middle of the list.
  View.HandleNeeded;
  Item := View.Items[Row - 1];
  Item.MakeVisible(False);
  X := Max(View.ClientWidth div 2, 1);
  Y := 0;
  while (Y < View.ClientHeight) and (View.GetItemAt(X, Y) <> Item) do
    Inc(Y, 2);
  if Y >= View.ClientHeight then
    Exit;
  Handled := False;
  View.OnContextPopup(View, Point(X, Y), Handled);
end;

procedure TSetupControls.Step(const Name: string; Up: Boolean);
var
  C: TComponent;
begin
  C := Find(Name);
  if (C is TCustomUpDown) and Enabled(Name) and Assigned(TUpDown(C).OnClick) then
    if Up then
      TUpDown(C).OnClick(C, btNext)
    else
      TUpDown(C).OnClick(C, btPrev);
end;

procedure TSetupControls.Close;
begin
  if Assigned(FOnClose) then
    FOnClose(Self);
end;

procedure TSetupControls.Fit(Width, Height: Integer);
begin
  if Assigned(FOnFit) and (Width > 0) and (Height > 0) then
    FOnFit(Width, Height);
end;

{$ifdef LCLCocoa}
type
  TCelesteSetupControls = objcprotocol external name 'CDCSetupControls' (NSObjectProtocol)
    function textOf(Name: NSString): NSString; message 'textOf:';
    procedure setText_of(Value, Name: NSString); message 'setText:of:';
    function checkedOf(Name: NSString): ObjCBOOL; message 'checkedOf:';
    procedure setChecked_of(Value: ObjCBOOL; Name: NSString); message 'setChecked:of:';
    function indexOf(Name: NSString): NSInteger; message 'indexOf:';
    procedure setIndex_of(Value: NSInteger; Name: NSString); message 'setIndex:of:';
    function itemsOf(Name: NSString): NSArray; message 'itemsOf:';
    function pictureOf(Name: NSString): NSData; message 'pictureOf:';
    function itemCheckedOf_at(Name: NSString; Item: NSInteger): ObjCBOOL; message 'itemCheckedOf:at:';
    procedure setItemChecked_of_at(Value: ObjCBOOL; Name: NSString; Item: NSInteger);
      message 'setItemChecked:of:at:';
    function positionOf(Name: NSString): NSInteger; message 'positionOf:';
    procedure setPosition_of(Value: NSInteger; Name: NSString); message 'setPosition:of:';
    function minimumOf(Name: NSString): NSInteger; message 'minimumOf:';
    function maximumOf(Name: NSString): NSInteger; message 'maximumOf:';
    function enabledOf(Name: NSString): ObjCBOOL; message 'enabledOf:';
    function shownOf(Name: NSString): ObjCBOOL; message 'shownOf:';
    procedure press(Name: NSString); message 'press:';
    procedure step_up(Name: NSString; Up: ObjCBOOL); message 'step:up:';
    procedure closeWindow; message 'closeWindow';
    function rowsOf(Name: NSString): NSInteger; message 'rowsOf:';
    function cellOf_column_row(Name: NSString; Col, Row: NSInteger): NSString;
      message 'cellOf:column:row:';
    procedure setCell_of_column_row(Value, Name: NSString; Col, Row: NSInteger);
      message 'setCell:of:column:row:';
    procedure pressCell_column_row(Name: NSString; Col, Row: NSInteger);
      message 'pressCell:column:row:';
    function pickListOf_column(Name: NSString; Col: NSInteger): NSArray;
      message 'pickListOf:column:';
    function dayOf(Name: NSString): Double; message 'dayOf:';
    procedure setDay_of(Value: Double; Name: NSString); message 'setDay:of:';
    procedure popup_row(Name: NSString; Row: NSInteger); message 'popup:row:';
    function colorOf(Name: NSString): NSInteger; message 'colorOf:';
    procedure hold_down(Name: NSString; Down: ObjCBOOL); message 'hold:down:';
    procedure fitWidth_height(Width, Height: Double); message 'fitWidth:height:';
  end;

  TCelesteNativeSetup = objcclass external name 'CDCNativeSetup' (NSObject)
    class function hostLayout_controls(Layout: NSString; Controls: TCelesteSetupControls): TCelesteNativeSetup;
      message 'hostLayout:controls:';
    function view: NSView; message 'view';
    function fittingSize: NSSize; message 'fittingSize';
    procedure reload; message 'reload';
    procedure detach; message 'detach';
  end;
  TCelesteNativeSetupClass = class of TCelesteNativeSetup;

  TSetupControlsTarget = objcclass(NSObject, TCelesteSetupControls)
  public
    Controls: TSetupControls;
    function textOf(Name: NSString): NSString;
    procedure setText_of(Value, Name: NSString);
    function checkedOf(Name: NSString): ObjCBOOL;
    procedure setChecked_of(Value: ObjCBOOL; Name: NSString);
    function indexOf(Name: NSString): NSInteger;
    procedure setIndex_of(Value: NSInteger; Name: NSString);
    function itemsOf(Name: NSString): NSArray;
    function pictureOf(Name: NSString): NSData;
    function itemCheckedOf_at(Name: NSString; Item: NSInteger): ObjCBOOL;
    procedure setItemChecked_of_at(Value: ObjCBOOL; Name: NSString; Item: NSInteger);
    function positionOf(Name: NSString): NSInteger;
    procedure setPosition_of(Value: NSInteger; Name: NSString);
    function minimumOf(Name: NSString): NSInteger;
    function maximumOf(Name: NSString): NSInteger;
    function enabledOf(Name: NSString): ObjCBOOL;
    function shownOf(Name: NSString): ObjCBOOL;
    procedure press(Name: NSString);
    procedure step_up(Name: NSString; Up: ObjCBOOL);
    procedure closeWindow;
    function rowsOf(Name: NSString): NSInteger;
    function cellOf_column_row(Name: NSString; Col, Row: NSInteger): NSString;
    procedure setCell_of_column_row(Value, Name: NSString; Col, Row: NSInteger);
    procedure pressCell_column_row(Name: NSString; Col, Row: NSInteger);
    function pickListOf_column(Name: NSString; Col: NSInteger): NSArray;
    function dayOf(Name: NSString): Double;
    procedure setDay_of(Value: Double; Name: NSString);
    procedure popup_row(Name: NSString; Row: NSInteger);
    function colorOf(Name: NSString): NSInteger;
    procedure hold_down(Name: NSString; Down: ObjCBOOL);
    procedure fitWidth_height(Width, Height: Double);
  end;

function UTF8Of(S: NSString): string;
begin
  if S = nil then
    Result := ''
  else
    Result := StrPas(S.UTF8String);
end;

{ An exception must not unwind through SwiftUI's frames: each call logs it
  and answers with nothing. }
procedure LogError(E: Exception);
begin
  WriteLn(StdErr, 'Setup window: ', E.Message);
end;

function TSetupControlsTarget.textOf(Name: NSString): NSString;
begin
  try
    Result := NativeStr(Controls.Text(UTF8Of(Name)));
  except
    on E: Exception do
    begin
      LogError(E);
      Result := NativeStr('');
    end;
  end;
end;

procedure TSetupControlsTarget.setText_of(Value, Name: NSString);
begin
  try
    Controls.SetText(UTF8Of(Name), UTF8Of(Value));
  except
    on E: Exception do LogError(E);
  end;
end;

function TSetupControlsTarget.checkedOf(Name: NSString): ObjCBOOL;
begin
  try
    Result := Controls.Checked(UTF8Of(Name));
  except
    on E: Exception do
    begin
      LogError(E);
      Result := False;
    end;
  end;
end;

procedure TSetupControlsTarget.setChecked_of(Value: ObjCBOOL; Name: NSString);
begin
  try
    Controls.SetChecked(UTF8Of(Name), Value);
  except
    on E: Exception do LogError(E);
  end;
end;

function TSetupControlsTarget.indexOf(Name: NSString): NSInteger;
begin
  try
    Result := Controls.Index(UTF8Of(Name));
  except
    on E: Exception do
    begin
      LogError(E);
      Result := -1;
    end;
  end;
end;

procedure TSetupControlsTarget.setIndex_of(Value: NSInteger; Name: NSString);
begin
  try
    Controls.SetIndex(UTF8Of(Name), Value);
  except
    on E: Exception do LogError(E);
  end;
end;

function TSetupControlsTarget.itemsOf(Name: NSString): NSArray;
var
  List: TStringList;
  Items: NSMutableArray;
  I: Integer;
begin
  Items := NSMutableArray.array_;
  List := TStringList.Create;
  try
    try
      Controls.GetItems(UTF8Of(Name), List);
      for I := 0 to List.Count - 1 do
        Items.addObject(NativeStr(List[I]));
    except
      on E: Exception do LogError(E);
    end;
  finally
    List.Free;
  end;
  Result := Items;
end;

function TSetupControlsTarget.pictureOf(Name: NSString): NSData;
var
  Bytes: TBytes;
begin
  Result := NSData.data;
  try
    Bytes := Controls.Picture(UTF8Of(Name));
    if Length(Bytes) > 0 then
      Result := NSData.dataWithBytes_length(@Bytes[0], Length(Bytes));
  except
    on E: Exception do LogError(E);
  end;
end;

function TSetupControlsTarget.itemCheckedOf_at(Name: NSString; Item: NSInteger): ObjCBOOL;
begin
  try
    Result := Controls.ItemChecked(UTF8Of(Name), Item);
  except
    on E: Exception do
    begin
      LogError(E);
      Result := False;
    end;
  end;
end;

procedure TSetupControlsTarget.setItemChecked_of_at(Value: ObjCBOOL; Name: NSString; Item: NSInteger);
begin
  try
    Controls.SetItemChecked(UTF8Of(Name), Item, Value);
  except
    on E: Exception do LogError(E);
  end;
end;

function TSetupControlsTarget.positionOf(Name: NSString): NSInteger;
begin
  try
    Result := Controls.Position(UTF8Of(Name));
  except
    on E: Exception do
    begin
      LogError(E);
      Result := 0;
    end;
  end;
end;

procedure TSetupControlsTarget.setPosition_of(Value: NSInteger; Name: NSString);
begin
  try
    Controls.SetPosition(UTF8Of(Name), Value);
  except
    on E: Exception do LogError(E);
  end;
end;

function TSetupControlsTarget.minimumOf(Name: NSString): NSInteger;
begin
  try
    Result := Controls.Minimum(UTF8Of(Name));
  except
    on E: Exception do
    begin
      LogError(E);
      Result := 0;
    end;
  end;
end;

function TSetupControlsTarget.maximumOf(Name: NSString): NSInteger;
begin
  try
    Result := Controls.Maximum(UTF8Of(Name));
  except
    on E: Exception do
    begin
      LogError(E);
      Result := 0;
    end;
  end;
end;

function TSetupControlsTarget.enabledOf(Name: NSString): ObjCBOOL;
begin
  try
    Result := Controls.Enabled(UTF8Of(Name));
  except
    on E: Exception do
    begin
      LogError(E);
      Result := False;
    end;
  end;
end;

function TSetupControlsTarget.shownOf(Name: NSString): ObjCBOOL;
begin
  try
    Result := Controls.Shown(UTF8Of(Name));
  except
    on E: Exception do
    begin
      LogError(E);
      Result := False;
    end;
  end;
end;

procedure TSetupControlsTarget.press(Name: NSString);
begin
  try
    Controls.Press(UTF8Of(Name));
  except
    on E: Exception do LogError(E);
  end;
end;

procedure TSetupControlsTarget.step_up(Name: NSString; Up: ObjCBOOL);
begin
  try
    Controls.Step(UTF8Of(Name), Up);
  except
    on E: Exception do LogError(E);
  end;
end;

procedure TSetupControlsTarget.closeWindow;
begin
  try
    Controls.Close;
  except
    on E: Exception do LogError(E);
  end;
end;

function TSetupControlsTarget.rowsOf(Name: NSString): NSInteger;
begin
  Result := 0;
  try
    Result := Controls.RowCount(UTF8Of(Name));
  except
    on E: Exception do LogError(E);
  end;
end;

function TSetupControlsTarget.cellOf_column_row(Name: NSString; Col, Row: NSInteger): NSString;
begin
  Result := NativeStr('');
  try
    Result := NativeStr(Controls.Cell(UTF8Of(Name), Col, Row));
  except
    on E: Exception do LogError(E);
  end;
end;

procedure TSetupControlsTarget.setCell_of_column_row(Value, Name: NSString; Col, Row: NSInteger);
begin
  try
    Controls.SetCell(UTF8Of(Name), Col, Row, UTF8Of(Value));
  except
    on E: Exception do LogError(E);
  end;
end;

procedure TSetupControlsTarget.pressCell_column_row(Name: NSString; Col, Row: NSInteger);
begin
  try
    Controls.PressCell(UTF8Of(Name), Col, Row);
  except
    on E: Exception do LogError(E);
  end;
end;

function TSetupControlsTarget.pickListOf_column(Name: NSString; Col: NSInteger): NSArray;
var
  List: TStringList;
  Items: NSMutableArray;
  I: Integer;
begin
  Items := NSMutableArray.array_;
  List := TStringList.Create;
  try
    try
      Controls.GetPickList(UTF8Of(Name), Col, List);
      for I := 0 to List.Count - 1 do
        Items.addObject(NativeStr(List[I]));
    except
      on E: Exception do LogError(E);
    end;
  finally
    List.Free;
  end;
  Result := Items;
end;

function TSetupControlsTarget.dayOf(Name: NSString): Double;
begin
  Result := 0;
  try
    Result := Controls.Day(UTF8Of(Name));
  except
    on E: Exception do LogError(E);
  end;
end;

procedure TSetupControlsTarget.setDay_of(Value: Double; Name: NSString);
begin
  try
    Controls.SetDay(UTF8Of(Name), Value);
  except
    on E: Exception do LogError(E);
  end;
end;

procedure TSetupControlsTarget.hold_down(Name: NSString; Down: ObjCBOOL);
begin
  try
    Controls.Hold(UTF8Of(Name), Down);
  except
    on E: Exception do LogError(E);
  end;
end;

procedure TSetupControlsTarget.fitWidth_height(Width, Height: Double);
begin
  try
    Controls.Fit(Round(Width), Round(Height));
  except
    on E: Exception do LogError(E);
  end;
end;

function TSetupControlsTarget.colorOf(Name: NSString): NSInteger;
begin
  Result := -1;
  try
    Result := Controls.Color(UTF8Of(Name));
  except
    on E: Exception do LogError(E);
  end;
end;

procedure TSetupControlsTarget.popup_row(Name: NSString; Row: NSInteger);
begin
  try
    Controls.Popup(UTF8Of(Name), Row);
  except
    on E: Exception do LogError(E);
  end;
end;

type
  { Frees the TNativeSetup with its form. }
  TNativeSetupOwner = class(TComponent)
  public
    Setup: TNativeSetup;
    destructor Destroy; override;
  end;

destructor TNativeSetupOwner.Destroy;
begin
  Setup.Free;
  inherited Destroy;
end;

procedure TNativeSetup.CloseForm(Sender: TObject);
begin
  FForm.Close;
end;

// Lazarus sizes the view the layout sits in, so the form is resized rather
// than its Cocoa window; the window keeps its top-left corner.
procedure TNativeSetup.FitForm(Width, Height: Integer);
begin
  // A panel keeps the window's height and takes the layout's width.
  if FPanel <> nil then
  begin
    if FPanel.Width <> Width then
      FPanel.Width := Width;
    Exit;
  end;
  if FForm.ClientWidth <> Width then
    FForm.ClientWidth := Width;
  if FForm.ClientHeight <> Height then
    FForm.ClientHeight := Height;
end;

destructor TNativeSetup.Destroy;
begin
  Application.RemoveAsyncCalls(Self);
  if FHost <> nil then
  begin
    TCelesteNativeSetup(FHost).detach;
    TCelesteNativeSetup(FHost).view.removeFromSuperview;
    FHost.release;
  end;
  if FTarget <> nil then
    FTarget.release;
  FControls.Free;
  inherited Destroy;
end;

procedure TNativeSetup.Reload;
begin
  if FHost <> nil then
    TCelesteNativeSetup(FHost).reload;
end;

procedure TNativeSetup.Place;
var
  Content, View: NSView;
begin
  if FHost = nil then
    Exit;
  // Showing a form modally can give it a new Cocoa window, which loses the
  // view, so the view is put in the form's current one each time.
  if FPanel <> nil then
    Content := NSView(FPanel.Handle)
  else
    Content := NSView(FForm.Handle);
  View := TCelesteNativeSetup(FHost).view;
  if View.superview <> Content then
  begin
    View.removeFromSuperview;
    View.setFrame(Content.bounds);
    View.setAutoresizingMask(NSViewWidthSizable or NSViewHeightSizable);
    Content.addSubview(View);
  end;
end;

// True when enough of the window's title bar is on a screen to drag it.
function TitleBarOnScreen(Window: NSWindow): Boolean;
var
  Frame, Area: NSRect;
  I: Integer;
  Width, Height: Double;
begin
  Result := False;
  Frame := Window.frame;
  for I := 0 to Integer(NSScreen.screens.count) - 1 do
  begin
    Area := NSScreen(NSScreen.screens.objectAtIndex(I)).visibleFrame;
    Width := Min(Frame.origin.x + Frame.size.width, Area.origin.x + Area.size.width) -
      Max(Frame.origin.x, Area.origin.x);
    // The title bar is the top 28 points of the frame.
    Height := Min(Frame.origin.y + Frame.size.height, Area.origin.y + Area.size.height) -
      Max(Frame.origin.y + Frame.size.height - 28, Area.origin.y);
    if (Width >= 80) and (Height >= 20) then
      Exit(True);
  end;
end;

procedure TNativeSetup.MakeKey(Data: PtrInt);
var
  Window: NSWindow;
  Screen: NSScreen;
  Frame, Area: NSRect;
begin
  if not (FForm.Visible and FForm.HandleAllocated) then
    Exit;
  Window := NSView(FForm.Handle).window;
  if Window = nil then
    Exit;
  // LCL places a form near the active form, and with chart tabs that can be
  // the main form parked off screen. A key window nobody can see still takes
  // the menu bar, so the window is centred on the main screen.
  Screen := NSScreen.mainScreen;
  if (Screen <> nil) and not TitleBarOnScreen(Window) then
  begin
    Frame := Window.frame;
    Area := Screen.visibleFrame;
    Frame.size.width := Min(Frame.size.width, Area.size.width);
    Frame.size.height := Min(Frame.size.height, Area.size.height);
    Frame.origin.x := Area.origin.x + (Area.size.width - Frame.size.width) / 2;
    Frame.origin.y := Area.origin.y + (Area.size.height - Frame.size.height) / 2;
    Window.setFrame_display(Frame, True);
  end;
  if not Window.isKeyWindow then
    Window.makeKeyAndOrderFront(nil);
end;

procedure TNativeSetup.FormShow(Sender: TObject);
begin
  if Assigned(FOldShow) then
    FOldShow(Sender);
  // A language change sets the form's own caption again.
  if FTitle <> '' then
    FForm.Caption := FTitle;
  Place;
  // With its Lazarus page hidden the form has no control to focus, and LCL
  // then leaves the chart key, so keys would go to the chart behind it.
  // The window is made key once it is on screen.
  Application.QueueAsyncCall(@MakeKey, 0);
  // The page loaded the chart's settings into its controls; show them.
  Reload;
end;

function NativeSetupLinked: Boolean;
begin
  Result := NSClassFromString(NSSTR('CDCNativeSetup')) <> nil;
end;

function ShowNativeSetup(Form: TCustomForm; Page: TWinControl; const Layout: string;
  const Title: string; Root: TComponent): TNativeSetup;
var
  HostClass: TCelesteNativeSetupClass;
  Host: TCelesteNativeSetup;
  Target: TSetupControlsTarget;
  Setup: TNativeSetup;
  Size: NSSize;
  Owner: TNativeSetupOwner;
begin
  Result := nil;
  HostClass := TCelesteNativeSetupClass(NSClassFromString(NSSTR('CDCNativeSetup')));
  if HostClass = nil then
  begin
    WriteLn(StdErr, 'Setup window: no CDCNativeSetup class; keeping the Lazarus page');
    Exit;
  end;
  Setup := TNativeSetup.Create;
  Setup.FForm := Form;
  if Root = nil then
    Root := Page;
  Setup.FControls := TSetupControls.Create(Root, @Setup.CloseForm);
  Setup.FControls.Page := Page;
  Setup.FControls.OnFit := @Setup.FitForm;
  Target := TSetupControlsTarget.alloc.init;
  Target.Controls := Setup.FControls;
  Setup.FTarget := Target;
  Host := HostClass.hostLayout_controls(NativeStr(Layout), Target);
  if Host = nil then
  begin
    WriteLn(StdErr, 'Setup window: no SwiftUI layout named ', Layout);
    Setup.Free;
    Exit;
  end;
  Host.retain;
  Setup.FHost := Host;
  Result := Setup;
  Owner := TNativeSetupOwner.Create(Form);
  Owner.Setup := Result;
  // The page and its bottom bar stay, hidden, and keep doing the work.
  Page.Visible := False;
  Size := Host.fittingSize;
  Form.ClientWidth := Round(Size.width);
  Form.ClientHeight := Round(Size.height);
  Form.HandleNeeded;
  Result.Place;
  // Cocoa reads an ampersand in a window title as a menu accelerator and
  // drops it, so "Date & Time" doubles its own to show it.
  Result.FTitle := StringReplace(Title, '&', '&&', [rfReplaceAll]);
  if Title <> '' then
    Form.Caption := Result.FTitle;
  Result.FOldShow := TForm(Form).OnShow;
  TForm(Form).OnShow := @Result.FormShow;
end;

function NativeSetupTarget(Root: TComponent; Page: TControl;
  out Controls: TSetupControls): NSObject;
var
  Target: TSetupControlsTarget;
begin
  Controls := TSetupControls.Create(Root, nil);
  Controls.Page := Page;
  Target := TSetupControlsTarget.alloc.init;
  Target.Controls := Controls;
  Result := Target;
end;

function ShowNativePanel(Form: TCustomForm; Panel: TWinControl;
  const Layout: string): TNativeSetup;
var
  HostClass: TCelesteNativeSetupClass;
  Host: TCelesteNativeSetup;
  Target: TSetupControlsTarget;
  Setup: TNativeSetup;
  Owner: TNativeSetupOwner;
begin
  Result := nil;
  HostClass := TCelesteNativeSetupClass(NSClassFromString(NSSTR('CDCNativeSetup')));
  if HostClass = nil then
    Exit;
  Setup := TNativeSetup.Create;
  Setup.FForm := Form;
  Setup.FPanel := Panel;
  Setup.FControls := TSetupControls.Create(Form, @Setup.CloseForm);
  Setup.FControls.OnFit := @Setup.FitForm;
  Target := TSetupControlsTarget.alloc.init;
  Target.Controls := Setup.FControls;
  Setup.FTarget := Target;
  Host := HostClass.hostLayout_controls(NativeStr(Layout), Target);
  if Host = nil then
  begin
    WriteLn(StdErr, 'Window panel: no SwiftUI layout named ', Layout);
    Setup.Free;
    Exit;
  end;
  Host.retain;
  Setup.FHost := Host;
  Result := Setup;
  Owner := TNativeSetupOwner.Create(Form);
  Owner.Setup := Result;
  Panel.Width := Round(Host.fittingSize.width);
  Panel.HandleNeeded;
  Result.Place;
  Result.FOldShow := TForm(Form).OnShow;
  TForm(Form).OnShow := @Result.FormShow;
end;
{$endif}
end.
