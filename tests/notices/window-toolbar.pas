// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program WindowToolbarTest;

{ The main bar as a native window toolbar (cu_window_toolbar, WindowToolbar.swift):
  - the Lazarus bar is read left to right: action buttons with their labels,
    tooltips and icons, spaces for dividers, and the SwiftUI controls; a control
    the native toolbar cannot show keeps the Lazarus bar;
  - every chart window gets the same items, and changes to the bar reach them;
  - a native button shows its action's Enabled and Checked, even when they change
    elsewhere, and runs the action through the Lazarus button's mouse handlers,
    with the modifier keys; a right-click opens the button's menu;
  - the main bar waits in the hidden container while the native toolbar shows it,
    and comes back when the toolbar goes, keeping its shown or hidden state;
  - a panel of clickable images is one group item whose segments run the images;
  - Customize Toolbar offers the actions the Toolbar Editor offers and the
    controls, with Celeste's default bar as the default set, and a customized
    toolbar comes back as Toolbar Editor lines, in every chart window;
  - without the Swift object, the main bar stays a Lazarus bar. }

{$mode objfpc}{$H+}
{$modeswitch objectivec1}

uses Interfaces, Classes, Controls, Forms, ExtCtrls, ComCtrls, ActnList, SysUtils,
  CocoaAll, cu_chart_tabs, cu_swift_toolbar, cu_window_toolbar;

type
  TCelesteWindowToolbarTesting = objcclass external name 'CDCWindowToolbar' (NSObject)
    function itemNamesIn(Window: NSWindow): NSArray; message 'itemNamesIn:';
    function click_in(Name: NSString; Window: NSWindow): ObjCBOOL; message 'click:in:';
    function rightClick_in(Name: NSString; Window: NSWindow): ObjCBOOL;
      message 'rightClick:in:';
    function shownState_in(Name: NSString; Window: NSWindow): NSInteger;
      message 'shownState:in:';
    function isShownIn(Window: NSWindow): ObjCBOOL; message 'isShownIn:';
    function showsLabelsIn(Window: NSWindow): ObjCBOOL; message 'showsLabelsIn:';
    function allowedNamesIn(Window: NSWindow): NSArray; message 'allowedNamesIn:';
    function defaultSetNames: NSArray; message 'defaultSetNames';
    function isCustomizableIn(Window: NSWindow): ObjCBOOL; message 'isCustomizableIn:';
    procedure insert_at_in(Identifier: NSString; Index: NSInteger; Window: NSWindow);
      message 'insert:at:in:';
    procedure removeAt_in(Index: NSInteger; Window: NSWindow); message 'removeAt:in:';
  end;

  TRecorder = class
    Runs, Downs, Ups, Lines: string;
    Charts: TList;
    function IsChart(Form: TCustomForm): Boolean;
    procedure Execute(Sender: TObject);
    procedure Customized(List: TStrings);
    procedure MouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState;
      X, Y: Integer);
    procedure MouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState;
      X, Y: Integer);
  end;

var
  Checks: Integer = 0;
  Recorder: TRecorder;

function ShiftText(Shift: TShiftState): string;
begin
  Result := '';
  if ssShift in Shift then Result := Result + 'S';
  if ssCtrl in Shift then Result := Result + 'C';
  if ssAlt in Shift then Result := Result + 'A';
  if ssMeta in Shift then Result := Result + 'M';
end;

function ButtonText(Button: TMouseButton): string;
begin
  if Button = mbRight then Result := 'right' else Result := 'left';
end;

function TRecorder.IsChart(Form: TCustomForm): Boolean;
begin
  Result := Charts.IndexOf(Form) >= 0;
end;

procedure TRecorder.Execute(Sender: TObject);
begin
  Runs := Runs + TComponent(Sender).Name + ';';
end;

procedure TRecorder.Customized(List: TStrings);
begin
  List.Delimiter := ',';
  List.StrictDelimiter := True;
  Lines := List.DelimitedText;
end;

procedure TRecorder.MouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
begin
  Downs := Downs + ButtonText(Button) + ShiftText(Shift) + ';';
end;

procedure TRecorder.MouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
begin
  Ups := Ups + ButtonText(Button) + ';';
end;

procedure Check(Ok: Boolean; const What: string);
begin
  if not Ok then
  begin
    WriteLn('FAILED: ', What);
    Halt(1);
  end;
  Inc(Checks);
end;

procedure Settle;
var
  i: Integer;
begin
  for i := 1 to 10 do
  begin
    Application.ProcessMessages;
    Sleep(10);
  end;
end;

function Names(Toolbar: NSObject; Form: TCustomForm): string;
var
  List: NSArray;
  i: Integer;
begin
  Result := '';
  List := TCelesteWindowToolbarTesting(Toolbar).itemNamesIn(FormWindow(Form));
  for i := 0 to List.count - 1 do
    Result := Result + NSString(List.objectAtIndex(i)).UTF8String + ' ';
  Result := Trim(Result);
end;

function Joined(List: NSArray): string;
var
  i: Integer;
begin
  Result := '';
  for i := 0 to Integer(List.count) - 1 do
  begin
    if Result <> '' then
      Result := Result + ' ';
    Result := Result + NSString(List.objectAtIndex(i)).UTF8String;
  end;
end;

function Shown(Toolbar: NSObject; Form: TCustomForm; const Name: string): Integer;
begin
  Result := TCelesteWindowToolbarTesting(Toolbar).shownState_in(NSStr(Name), FormWindow(Form));
end;

var
  Main, Second: TForm;
  Top, Panel, Parking, Mag, Stars: TPanel;
  LessStar: TImage;
  Icons: TStringList;
  Bar: TToolBar;
  Actions: TActionList;
  Calendar, ShowMark, Slew, Zoom, Sun, Internal, Track: TAction;
  Defaults: TStringList;
  Item: TNativeItem;
  Divider, ZoomButton: TToolButton;
  Swift: TSwiftToolbarControls;
  Native: TNativeMainToolbar;
  Items: TNativeItems;
  Linked: Boolean;
  Expected: string;

function AddAction(const AName, Caption, Hint: string; Image: Integer): TAction;
begin
  Result := TAction.Create(Actions);
  Result.Name := AName;
  Result.Caption := Caption;
  Result.Hint := Hint;
  Result.ImageIndex := Image;
  Result.ActionList := Actions;
  Result.OnExecute := @Recorder.Execute;
end;

function AddImage(Owner: TPanel; const AName, AHint: string): TImage;
begin
  Result := TImage.Create(Owner);
  Result.Name := AName;
  Result.Hint := AHint;
  Result.OnClick := @Recorder.Execute;
  Result.Parent := Owner;
end;

function AddButton(Action: TAction; Left: Integer): TToolButton;
begin
  Result := TToolButton.Create(Bar);
  Result.Parent := Bar;
  Result.Action := Action;
  Result.Left := Left;
  Result.OnMouseDown := @Recorder.MouseDown;
  Result.OnMouseUp := @Recorder.MouseUp;
end;

begin
  Check(NativeLabel('&Calendar...') = 'Calendar', 'labels drop accelerators and "..."');
  Check(NativeLabel('Zoom'#$E2#$80#$A6) = 'Zoom', 'labels drop the ellipsis character');
  Check(NativeLabel('Sun && Moon') = 'Sun & Moon', 'labels keep a literal ampersand');
  Check(ShiftFromModifiers((1 shl 17) or (1 shl 20)) = [ssShift, ssMeta],
    'Shift and Command become ssShift and ssMeta');
  Check(ShiftFromModifiers((1 shl 18) or (1 shl 19)) = [ssCtrl, ssAlt],
    'Control and Option become ssCtrl and ssAlt');

  Application.Initialize;
  Linked := NSClassFromString(NSStr('CDCWindowToolbar')) <> nil;
  Recorder := TRecorder.Create;
  Recorder.Charts := TList.Create;
  Main := TForm.CreateNew(nil);
  Main.SetBounds(60, 60, 900, 400);
  Recorder.Charts.Add(Main);
  Actions := TActionList.Create(Main);
  Calendar := AddAction('Calendar', '&Calendar...', 'Calendar|Show the calendar', 75);
  ShowMark := AddAction('ShowMark', 'Show mark', 'Finder rectangle', 69);
  Slew := AddAction('Slew', 'Slew', 'Slew the telescope', 50);
  Zoom := AddAction('zoomplus', 'Zoom in', 'Zoom in', 6);
  // Not on the bar: offered by Customize Toolbar, or, without a hint, not at all.
  Sun := AddAction('Sun', 'Sun', 'Show the Sun', 12);
  Internal := AddAction('SetFOV1', 'FOV 1', '', 3);
  Track := AddAction('Track', 'Track', '', 9);
  ShowMark.Checked := True;
  Slew.Enabled := False;
  Check(not ReadNativeAction(Internal, Item), 'actions without a hint are for internal use');
  Check(ReadNativeAction(Track, Item) and (Item.Hint = 'Track'),
    'Track is offered without a hint, as in the Toolbar Editor');
  Icons := TStringList.Create;
  Icons.Values['Calendar'] := '75';
  Check(NativeConfigLine('Calendar', Icons) = '75;Calendar', 'an item becomes an editor line');
  Check(NativeConfigLine('Divider', Icons) = '100;Divider', 'a space becomes a divider line');
  Check(NativeConfigLine('Unknown', Icons) = '', 'an unknown item gives no line');
  Icons.Free;

  Top := TPanel.Create(Main);
  Top.Parent := Main;
  Top.Align := alTop;
  Top.Height := 60;
  Panel := TPanel.Create(Main);
  Panel.Parent := Top;
  Panel.Align := alBottom;
  Panel.Height := 30;
  Bar := TToolBar.Create(Main);
  Bar.Parent := Panel;
  Bar.Align := alClient;
  Parking := TPanel.Create(Main);
  Parking.Parent := Main;
  Parking.Visible := False;

  AddButton(Calendar, 0);
  Divider := TToolButton.Create(Bar);
  Divider.Parent := Bar;
  Divider.Style := tbsDivider;
  Divider.Left := 40;
  Swift := CreateSwiftToolbarControls(Bar, 'quicksearch', 'TimeValPanel', 'TimeU',
    'Search', 'Search', 'Time', 'Time units', 300, 84, 130, 28);
  if Swift <> nil then
  begin
    Swift.SearchHost.Left := 60;
    Swift.TimeStepHost.Left := 400;
    Swift.TimeUnitHost.Left := 500;
  end;
  AddButton(ShowMark, 700);
  AddButton(Slew, 740);
  Main.Show;
  Settle;

  Check(ReadNativeItems(Bar, 'quicksearch', 'TimeValPanel', 'TimeU', Items),
    'a bar of actions, dividers and SwiftUI controls reads');
  if Swift <> nil then
  begin
    Check(Length(Items) = 7, 'seven items read, got ' + IntToStr(Length(Items)));
    Check((Items[2].Kind = nikSearch) and (Items[2].Width = 300), 'the search box keeps its width');
    Check((Items[3].Kind = nikTimeStep) and (Items[4].Kind = nikTimeUnit),
      'the time step and unit follow');
  end
  else
    Check(Length(Items) = 4, 'four items read, got ' + IntToStr(Length(Items)));
  Check((Items[0].Kind = nikAction) and (Items[0].Name = 'Calendar') and
    (Items[0].Caption = 'Calendar') and (Items[0].Hint = 'Calendar') and
    (Items[0].ImageIndex = 75), 'an action keeps its name, label, tooltip and icon');
  Check(Items[1].Kind = nikSpace, 'a divider becomes a space');
  Check(Items[High(Items)].Name = 'Slew', 'items keep the bar order');

  // An empty panel stands for a control only Lazarus can show.
  Mag := TPanel.Create(Main);
  Mag.Name := 'OtherPanel';
  Mag.Parent := Bar;
  // At the end, as the Toolbar Editor adds controls.
  Mag.Left := 10000;
  Check(not ReadNativeItems(Bar, 'quicksearch', 'TimeValPanel', 'TimeU', Items),
    'a Lazarus-only control cannot be shown natively');
  Check(Items[High(Items)].Name = 'Slew',
    'reading stops at the control the native toolbar cannot show');
  Mag.Visible := False;

  // A panel of clickable images, as the magnitude panel, gives one item per image.
  Stars := TPanel.Create(Main);
  Stars.Name := 'StarPanel';
  Stars.Parent := Bar;
  Stars.Left := 10000;
  AddImage(Stars, 'MoreStar', 'More stars|Show more stars');
  LessStar := AddImage(Stars, 'LessStar', 'Fewer stars');
  Icons := TStringList.Create;
  Icons.Values['MoreStar'] := '52';
  Check(IsImagePanel(Stars) and not IsImagePanel(Mag), 'only image panels are image panels');
  Check(ReadNativeItems(Bar, 'quicksearch', 'TimeValPanel', 'TimeU', Items, Icons),
    'a panel of clickable images can be shown natively');
  Check((Items[High(Items) - 1].Name = 'MoreStar') and
    (Items[High(Items) - 1].Kind = nikAction) and
    (Items[High(Items) - 1].Caption = 'More stars') and
    (Items[High(Items) - 1].ImageIndex = 52), 'an image keeps its name, label and icon');
  Check((Items[High(Items)].Name = 'LessStar') and (Items[High(Items)].ImageIndex = -1),
    'an image without an icon index has none');
  Check((Items[High(Items)].Group = 'StarPanel') and
    (Items[High(Items)].GroupLabel = 'StarPanel'), 'images keep their panel as their group');
  LessStar.OnClick := nil;
  Check(not IsImagePanel(Stars), 'an image that cannot be clicked is Lazarus-only');
  LessStar.OnClick := @Recorder.Execute;
  Icons.Free;
  Stars.Visible := False;

  Native := CreateNativeMainToolbar(Bar, Panel, Parking, nil, 'quicksearch', 'TimeValPanel',
    'TimeU', 'Search', 'Time', 'Units', @Recorder.IsChart);
  if not Linked then
  begin
    Check(Native = nil, 'without the Swift object there is no native toolbar');
    Check(Panel.Parent = Top, 'without the Swift object the main bar stays in place');
    WriteLn('PASS: without the Swift object the main bar stays a Lazarus bar');
    Halt(0);
  end;
  Native.Free;

  Native := CreateNativeMainToolbar(Bar, Panel, Parking, Swift.Model, 'quicksearch',
    'TimeValPanel', 'TimeU', 'Search', 'Time', 'Units', @Recorder.IsChart);
  Check(Native <> nil, 'with the Swift object the native toolbar exists');
  Native.Sync(True, False);
  Settle;
  Check(Native.Active, 'the native toolbar takes the main bar');
  Check(Panel.Parent = Parking, 'the Lazarus main bar waits in the hidden container');
  Expected := 'action.Calendar NSToolbarSpaceItem control.search control.timeStep ' +
    'control.timeUnit action.ShowMark action.Slew';
  Check(Names(Native.Toolbar, Main) = Expected,
    'the window toolbar has the bar''s items: ' + Names(Native.Toolbar, Main));
  Check(TCelesteWindowToolbarTesting(Native.Toolbar).isShownIn(FormWindow(Main)),
    'the toolbar shows');
  Check(not TCelesteWindowToolbarTesting(Native.Toolbar).showsLabelsIn(FormWindow(Main)),
    'icons only, as the bar shows no captions');

  Check(Shown(Native.Toolbar, Main, 'Calendar') = 1, 'an enabled action shows enabled');
  Check(Shown(Native.Toolbar, Main, 'ShowMark') = 3, 'a checked action shows on');
  Check(Shown(Native.Toolbar, Main, 'Slew') = 0, 'a disabled action shows disabled');
  ShowMark.Checked := False;
  Slew.Enabled := True;
  Check(Shown(Native.Toolbar, Main, 'ShowMark') = 1,
    'a button follows its action when it changes elsewhere');
  Check(Shown(Native.Toolbar, Main, 'Slew') = 1, 'an action enabled elsewhere shows enabled');
  Slew.Enabled := False;
  Shown(Native.Toolbar, Main, 'Slew');

  Check(TCelesteWindowToolbarTesting(Native.Toolbar).click_in(NSStr('Calendar'),
    FormWindow(Main)), 'the Calendar button can be clicked');
  Check(Recorder.Runs = 'Calendar;', 'a click runs the action: ' + Recorder.Runs);
  Check(Recorder.Downs = 'left;', 'a click reaches the button''s mouse-down handler');
  Check(not TCelesteWindowToolbarTesting(Native.Toolbar).click_in(NSStr('Slew'),
    FormWindow(Main)), 'a disabled button cannot be clicked');
  Native.Perform('Slew', []);
  Check(Recorder.Runs = 'Calendar;', 'a disabled action does not run');
  Native.Perform('Calendar', [ssShift, ssMeta]);
  Check(Recorder.Downs = 'left;leftSM;', 'the handler sees the modifier keys: ' +
    Recorder.Downs);
  Recorder.Ups := '';
  Check(TCelesteWindowToolbarTesting(Native.Toolbar).rightClick_in(NSStr('Calendar'),
    FormWindow(Main)), 'the Calendar button takes a right-click');
  Check(Recorder.Ups = 'right;', 'a right-click opens the button''s menu: ' + Recorder.Ups);

  Native.Sync(False, True);
  Check(not TCelesteWindowToolbarTesting(Native.Toolbar).isShownIn(FormWindow(Main)),
    'hiding the main bar hides the toolbar');
  Check(TCelesteWindowToolbarTesting(Native.Toolbar).showsLabelsIn(FormWindow(Main)),
    'bar captions become toolbar labels');
  Check(Panel.Visible, 'the Lazarus bar keeps its shown state for the settings file');
  Native.Sync(True, False);

  Second := TForm.CreateNew(nil);
  Second.SetBounds(120, 120, 900, 400);
  Second.Show;
  Settle;
  Recorder.Charts.Add(Second);
  Native.Sync(True, False);
  Settle;
  Check(Names(Native.Toolbar, Second) = Expected, 'a new chart window gets the same toolbar');

  ZoomButton := AddButton(Zoom, 10000);
  Divider.Visible := False;
  Native.Sync(True, False);
  Settle;
  Expected := 'action.Calendar control.search control.timeStep control.timeUnit ' +
    'action.ShowMark action.Slew action.zoomplus';
  Check(Names(Native.Toolbar, Main) = Expected, 'changes to the bar reach the toolbar: ' +
    Names(Native.Toolbar, Main));
  Check(Names(Native.Toolbar, Second) = Expected, 'changes reach every chart window');

  Native.ImageIcons.Values['MoreStar'] := '52';
  Stars.Visible := True;
  Native.Sync(True, False);
  Settle;
  // The image panel was added to the bar before the zoom button.
  Check(Names(Native.Toolbar, Main) = 'action.Calendar control.search control.timeStep ' +
    'control.timeUnit action.ShowMark action.Slew group.StarPanel action.zoomplus',
    'images in a panel become toolbar buttons: ' + Names(Native.Toolbar, Main));
  Check(Shown(Native.Toolbar, Main, 'MoreStar') = 1, 'an image button shows enabled');
  Recorder.Runs := '';
  Check(TCelesteWindowToolbarTesting(Native.Toolbar).click_in(NSStr('MoreStar'),
    FormWindow(Main)), 'an image button can be clicked');
  Check(Recorder.Runs = 'MoreStar;', 'a click runs the image''s click handler: ' +
    Recorder.Runs);
  LessStar.Enabled := False;
  Check(Shown(Native.Toolbar, Main, 'LessStar') = 0, 'a disabled image shows disabled');
  Native.Perform('LessStar', []);
  Check(Recorder.Runs = 'MoreStar;', 'a disabled image does not run');
  LessStar.Enabled := True;
  Stars.Visible := False;
  Native.Sync(True, False);
  Settle;

  Check(not TCelesteWindowToolbarTesting(Native.Toolbar).isCustomizableIn(FormWindow(Main)),
    'without a catalog the toolbar cannot be customized');
  Native.OnCustomized := @Recorder.Customized;
  Native.PanelLabels.Values['StarPanel'] := 'Stars and nebulae';
  Defaults := TStringList.Create;
  Defaults.Add('75;Calendar');
  Defaults.Add('100;Divider');
  Defaults.Add('6;zoomplus');
  Defaults.Add('1;Missing');
  Native.SetCatalog([Actions], [Swift.SearchHost, Swift.TimeStepHost, Swift.TimeUnitHost,
    Stars], [102, 103, 104, 99], Defaults);
  Defaults.Free;
  Settle;
  Check(TCelesteWindowToolbarTesting(Native.Toolbar).isCustomizableIn(FormWindow(Main)),
    'with a catalog the toolbar can be customized');
  Check(Native.CanCustomize, 'the Customize Toolbar menu item is available');
  Check(Joined(TCelesteWindowToolbarTesting(Native.Toolbar).allowedNamesIn(FormWindow(Main))) =
    'action.Calendar action.ShowMark action.Slew action.zoomplus action.Sun action.Track ' +
    'control.search control.timeStep control.timeUnit group.StarPanel NSToolbarSpaceItem',
    'Customize Toolbar offers the editor''s actions and the controls: ' +
    Joined(TCelesteWindowToolbarTesting(Native.Toolbar).allowedNamesIn(FormWindow(Main))));
  Check(Joined(TCelesteWindowToolbarTesting(Native.Toolbar).defaultSetNames) =
    'action.Calendar NSToolbarSpaceItem action.zoomplus',
    'the default set is Celeste''s default bar: ' +
    Joined(TCelesteWindowToolbarTesting(Native.Toolbar).defaultSetNames));
  Check(Names(Native.Toolbar, Main) = Expected, 'a catalog leaves the toolbar as it is');

  TCelesteWindowToolbarTesting(Native.Toolbar).insert_at_in(NSStr('action.Sun'), 1,
    FormWindow(Main));
  Settle;
  Check(Recorder.Lines = '75;Calendar,12;Sun,102;quicksearch,103;TimeValPanel,104;TimeU,' +
    '69;ShowMark,50;Slew,6;zoomplus', 'an added item comes back as editor lines: ' +
    Recorder.Lines);
  Check(Shown(Native.Toolbar, Main, 'Sun') = 1,
    'an added action shows its state before Celeste lays out the bar');
  Check(Names(Native.Toolbar, Second) = Names(Native.Toolbar, Main),
    'a customization reaches every chart window: ' + Names(Native.Toolbar, Second));
  TCelesteWindowToolbarTesting(Native.Toolbar).insert_at_in(NSStr('group.StarPanel'), 0,
    FormWindow(Second));
  TCelesteWindowToolbarTesting(Native.Toolbar).removeAt_in(2, FormWindow(Second));
  Settle;
  Check(Recorder.Lines = '99;StarPanel,75;Calendar,102;quicksearch,103;TimeValPanel,' +
    '104;TimeU,69;ShowMark,50;Slew,6;zoomplus',
    'a group and a removal come back from any window: ' + Recorder.Lines);
  Recorder.Lines := '';
  Native.Sync(True, False);
  Settle;
  Check(Names(Native.Toolbar, Main) = Expected,
    'the Lazarus bar stays the source of the toolbar: ' + Names(Native.Toolbar, Main));
  Check(Recorder.Lines = '', 'laying out the bar again is not a customization');

  Mag.Visible := True;
  Native.Sync(True, False);
  Settle;
  Check(not Native.Active, 'a Lazarus-only control gives the main bar back');
  Check(Panel.Parent = Top, 'the Lazarus main bar returns to its place');
  Check(FormWindow(Main).toolbar = nil, 'the chart window loses the native toolbar');
  Check(FormWindow(Second).toolbar = nil, 'every chart window loses the native toolbar');
  Mag.Visible := False;
  Native.Sync(True, False);
  Settle;
  Check(Native.Active and (Names(Native.Toolbar, Main) = Expected),
    'without that control the native toolbar comes back');

  Native.Free;
  Settle;
  Check(FormWindow(Main).toolbar = nil, 'freeing the native toolbar removes it');
  Check(Panel.Parent = Top, 'freeing the native toolbar gives the main bar back');
  ZoomButton.Free;
  Swift.Free;
  Second.Free;
  Main.Free;
  Recorder.Charts.Free;
  Recorder.Free;
  WriteLn('PASS: ', Checks, ' window toolbar checks');
end.
