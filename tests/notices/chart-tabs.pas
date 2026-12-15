// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program ChartTabsTest;

{ Charts use macOS window tabs (cu_chart_tabs, ChartTabs.swift):
  - two Lazarus forms adopted as chart windows share one system tab group;
  - the tab bar's + button (newWindowForTab:) asks Celeste for a new chart,
    but only from a chart window;
  - selecting a chart window shows its tab;
  - the hidden main window takes a tab's whole frame, so the saved window
    size does not shrink by the tab bar's height at every launch;
  - a chart window leaves its tab group before Lazarus frees it, because
    freeing a tabbed form resizes its scroll view after its scroll bars
    are gone (an access violation when Celeste quit after closing a chart);
  - the shared toolbars move between chart windows without resizing either
    chart: a resize redraws the chart, adds an undo step and lets a hidden
    chart write the status bar, all on a plain tab switch;
  - keys typed in a chart window reach the chart, as the main window's key
    preview did, unless a text field is being edited;
  - a chart window knows where its tab stands, so charts save in tab order;
  - the Window menu is laid out as Safari's: Minimize and Zoom first, then
    what AppKit adds (Fill, Center, Move & Resize, Full Screen Tile), the tab
    commands, Arrange Tabs By, Bring All to Front, no doubled separators; Arrange Tabs By orders tabs by name or by opening order and
    keeps the selected tab;
  - AppKit's window commands appear once however often a tab is selected:
    selecting a tab installs the menu again, and making the same menu the
    Window menu again had AppKit add Fill, Center, Move & Resize, Full Screen
    Tile and Bring All to Front's alternates once more, a copy per tab;
  - a window's proxy icon stands for its chart's file, and a window with no
    file has none: Lazarus gave every window the app bundle as its proxy, so
    dragging the title icon moved Celeste itself and Command-clicking it
    showed the app's folders;
  - closing a chart asks first, as Mac apps ask before closing an unsaved
    document: Save (Return), Cancel (Escape) and Don't Save (Command-D);
  - without the Swift object every call does nothing. }

{$mode objfpc}{$H+}
{$modeswitch objectivec1}

uses Interfaces, Classes, Controls, Forms, ExtCtrls, StdCtrls, Menus, LCLType, SysUtils,
  CocoaAll, cu_chart_tabs;

type
  TRequests = class
    Count: Integer;
    LastKey: Word;
    Resizes: Integer;
    procedure NewTab;
    procedure KeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure Resized(Sender: TObject);
  end;

type
  TMenuProbe = objcclass(NSObject)
    procedure probe(Timer: NSTimer); message 'probe:';
  end;

var
  Checks: Integer = 0;
  Probed: NSMenu = nil;
  OpenedTitles: string = '';
  MergeThenArrange: Boolean = False;
  DoubledSeparator: Boolean = False;
  Requests: TRequests;
  First, Second, Third, Other: TForm;

procedure TRequests.NewTab;
begin
  Inc(Count);
end;

procedure TRequests.KeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  LastKey := Key;
end;

procedure TRequests.Resized(Sender: TObject);
begin
  if GetEnvironmentVariable('CHART_TABS_DEBUG') <> '' then
    WriteLn(TControl(Sender).Parent.Caption, ' ', TControl(Sender).Left, ',', TControl(Sender).Top, ' ',
      TControl(Sender).Width, 'x', TControl(Sender).Height);
  Inc(Resizes);
end;

procedure Check(Condition: Boolean; const Description: string);
begin
  if not Condition then
  begin
    WriteLn(StdErr, 'FAIL: ', Description);
    Halt(1);
  end;
  Inc(Checks);
end;

procedure CheckProxy;
var
  Path: string;
  Url: NSURL;
begin
  Check(FormWindow(Other).representedURL = nil,
    'a window stands for no file, not the app bundle');
  Path := GetTempDir + 'chart-tabs-proxy.cdc3';
  with TStringList.Create do
  try
    Add('[chart]');
    SaveToFile(Path);
  finally
    Free;
  end;
  SetChartWindowFile(First, Path);
  Url := FormWindow(First).representedURL;
  Check((Url <> nil) and (ExpandFileName(Url.path.UTF8String) = ExpandFileName(Path)),
    'a chart window''s proxy icon stands for its file');
  Check(FormWindow(Second).representedURL = nil, 'another chart keeps no proxy');
  SetChartWindowFile(First, Path + '.missing');
  Check(FormWindow(First).representedURL = nil, 'a missing file leaves no proxy');
  SetChartWindowFile(First, Path);
  SetChartWindowFile(First, '');
  Check(FormWindow(First).representedURL = nil, 'an unsaved chart has no proxy');
  DeleteFile(Path);
end;

procedure CheckSaveAlert;
var
  Alert: NSAlert;
  Buttons: NSArray;
  function Title(i: Integer): string;
  begin
    Result := NSButton(Buttons.objectAtIndex(i)).title.UTF8String;
  end;
  function Key(i: Integer): string;
  begin
    Result := NSButton(Buttons.objectAtIndex(i)).keyEquivalent.UTF8String;
  end;
begin
  Alert := SaveChartAlert('Chart_2');
  Buttons := Alert.buttons;
  Check(Pos('"Chart_2"', string(Alert.messageText.UTF8String)) > 0,
    'the save alert names the chart');
  Check((Buttons.count = 3) and (Title(0) = 'Save') and (Title(1) = 'Cancel') and
    (Title(2) = 'Don''t Save'), 'the save alert offers Save, Cancel and Don''t Save');
  Check((Key(0) = #13) and (Key(1) = #27), 'Return saves and Escape cancels');
  Check((Key(2) = 'd') and (NSButton(Buttons.objectAtIndex(2)).keyEquivalentModifierMask and
    NSCommandKeyMask <> 0), 'Command-D answers Don''t Save');
end;

function MakeForm(const Title: string): TForm;
begin
  Result := TForm.CreateNew(nil);
  Result.Caption := Title;
  Result.SetBounds(100, 100, 480, 320);
  Result.Show;
  Application.ProcessMessages;
end;

procedure Settle;
var
  i: Integer;
begin
  for i := 1 to 20 do
  begin
    Application.ProcessMessages;
    Sleep(10);
  end;
end;

function SameFrame(A, B: NSWindow): Boolean;
begin
  Result := (A.frame.origin.x = B.frame.origin.x) and (A.frame.origin.y = B.frame.origin.y) and
    (A.frame.size.width = B.frame.size.width) and (A.frame.size.height = B.frame.size.height);
end;

function SelectedWindow(Window: NSWindow): NSObject;
var
  Group: NSObject;
begin
  Result := nil;
  Group := NSObject(Window.performSelector(objcselector('tabGroup')));
  if Group <> nil then
    Result := NSObject(Group.performSelector(objcselector('selectedWindow')));
end;

function ActionName(Item: NSMenuItem): string;
begin
  Result := '';
  if Item.action <> nil then
    Result := NSStringFromSelector(Item.action).UTF8String;
end;

function NoDoubledSeparator(Menu: NSMenu): Boolean;
var
  i: Integer;
  AfterSeparator: Boolean;
  Item: NSMenuItem;
begin
  Result := True;
  AfterSeparator := True;
  for i := 0 to Menu.numberOfItems - 1 do
  begin
    Item := Menu.itemAtIndex(i);
    if Item.isHidden then
      Continue;
    if Item.isSeparatorItem and AfterSeparator then
      Exit(False);
    AfterSeparator := Item.isSeparatorItem;
  end;
end;

procedure TMenuProbe.probe(Timer: NSTimer);
var
  i: Integer;
begin
  // Runs while the menu is open, after AppKit has added its items.
  for i := 0 to Probed.numberOfItems - 1 do
  begin
    OpenedTitles := OpenedTitles + '|' + Probed.itemAtIndex(i).title.UTF8String;
    if (ActionName(Probed.itemAtIndex(i)) = 'mergeAllWindows:') and
      (i + 1 < Probed.numberOfItems) then
      MergeThenArrange := Probed.itemAtIndex(i + 1).title.isEqualToString(NSSTR('Arrange Tabs By'));
  end;
  OpenedTitles := OpenedTitles + '|';
  DoubledSeparator := not NoDoubledSeparator(Probed);
  Probed.cancelTracking;
end;

function Occurrences(const Part, Text: string): Integer;
var
  At: Integer;
begin
  Result := 0;
  At := Pos(Part, Text);
  while At > 0 do
  begin
    Inc(Result);
    At := Pos(Part, Text, At + 1);
  end;
end;

function CountTitled(Menu: NSMenu; const Title: string): Integer;
var
  i: Integer;
begin
  Result := 0;
  for i := 0 to Menu.numberOfItems - 1 do
    if Menu.itemAtIndex(i).title.UTF8String = Title then
      Inc(Result);
end;

procedure CheckWindowMenu;
var
  Menu: TMainMenu;
  WindowItem, Item: TMenuItem;
  Sub: NSMenu;
  Count: Integer;
  Arrange: NSMenuItem;
  Probe: TMenuProbe;
  Timer: NSTimer;
  Version: NSOperatingSystemVersion;
  Tab: TForm;
  Tabs: array[0..2] of TForm;

  procedure OpenMenu;
  begin
    OpenedTitles := '';
    Timer := NSTimer.timerWithTimeInterval_target_selector_userInfo_repeats(1.0, Probe,
      objcselector('probe:'), nil, False);
    NSRunLoop.currentRunLoop.addTimer_forMode(Timer, NSRunLoopCommonModes);
    Sub.popUpMenuPositioningItem_atLocation_inView(nil, NSMakePoint(100, 100),
      FormWindow(First).contentView);
    Settle;
  end;

  procedure AddItem(const Caption: string; Visible: Boolean = True);
  begin
    Item := TMenuItem.Create(Menu);
    Item.Caption := Caption;
    Item.Visible := Visible;
    WindowItem.Add(Item);
  end;

begin
  Menu := TMainMenu.Create(Other);
  WindowItem := TMenuItem.Create(Menu);
  WindowItem.Caption := 'Window';
  Menu.Items.Add(WindowItem);
  // As in Celeste: its own items, then a separator, hidden items and another.
  AddItem('Sync chart');
  AddItem('Lock chart');
  AddItem('-');
  AddItem('Cascade', False);
  AddItem('-');
  Other.Menu := Menu;
  Settle;
  NSApp.setMainMenu(NSMenu(Menu.Handle));
  Check(WindowItem.HandleAllocated, 'the Window menu has a handle');
  InstallChartWindowMenu(WindowItem);
  Sub := NSMenuItem(WindowItem.Handle).submenu;
  Check(NSApp.windowsMenu = Sub, 'Celeste''s Window menu is the application''s Window menu');
  Check((ActionName(Sub.itemAtIndex(0)) = 'performMiniaturize:') and
    Sub.itemAtIndex(0).keyEquivalent.isEqualToString(NSSTR('m')), 'Minimize (Command-M) comes first');
  Check(ActionName(Sub.itemAtIndex(1)) = 'performZoom:', 'Zoom follows Minimize');
  Check(CountTitled(Sub, 'Bring All to Front') = 1, 'the menu has Bring All to Front');
  Check(ActionName(Sub.itemAtIndex(Sub.numberOfItems - 1)) = 'arrangeInFront:',
    'Bring All to Front comes last before the window list');
  Arrange := Sub.itemWithTitle(NSSTR('Arrange Tabs By'));
  Check((Arrange <> nil) and (Arrange.submenu <> nil) and (Arrange.submenu.numberOfItems = 2),
    'Arrange Tabs By offers Name and Opening Order');
  Check(NoDoubledSeparator(Sub), 'hidden items leave no doubled separator');
  Check((ActionName(Sub.itemWithTitle(NSSTR('Show Next Tab'))) = 'selectNextTab:') and
    (Sub.itemWithTitle(NSSTR('Show Next Tab')).keyEquivalentModifierMask = NSControlKeyMask),
    'Show Next Tab is Control-Tab');
  Count := Sub.numberOfItems;
  InstallChartWindowMenu(WindowItem);
  Check(Sub.numberOfItems = Count, 'installing the menu again adds nothing');
  Check(not NSUserDefaults.standardUserDefaults.boolForKey(NSSTR('NSFullScreenMenuItemEverywhere')),
    'full screen stays in the View menu');

  // AppKit adds its items while the menu opens.
  NSApp.activateIgnoringOtherApps(True);
  SelectChartWindow(First);
  Settle;
  Probed := Sub;
  Probe := TMenuProbe.alloc.init;
  OpenMenu;
  WriteLn('Window menu: ', OpenedTitles);
  Check((Pos('|Show Previous Tab|Show Next Tab|Move Tab to New Window|Merge All Windows|Arrange Tabs By|',
    OpenedTitles) > 0) and (CountTitled(Sub, 'Show Next Tab') = 1), 'the tab commands come once, then Arrange Tabs By');
  Check(MergeThenArrange, 'Arrange Tabs By follows Merge All Windows');
  Check(not DoubledSeparator, 'the open menu has no doubled separator');
  Check(Pos('|Enter Full Screen|', OpenedTitles) = 0, 'the Window menu has no full-screen command');
  Version.majorVersion := 15;
  Version.minorVersion := 0;
  Version.patchVersion := 0;
  if NSProcessInfo.processInfo.isOperatingSystemAtLeastVersion(Version) then
    Check((Pos('|Fill|', OpenedTitles) > 0) and (Pos('|Center|', OpenedTitles) > 0) and
      (Pos('|Move & Resize|', OpenedTitles) > 0) and (Pos('|Full Screen Tile|', OpenedTitles) > 0),
      'AppKit adds Fill, Center, Move & Resize and Full Screen Tile');

  // Selecting each tab sets the main menu and installs the Window menu again.
  Tabs[0] := Second;
  Tabs[1] := First;
  Tabs[2] := Third;
  for Tab in Tabs do
  begin
    SelectChartWindow(Tab);
    Settle;
    NSApp.setMainMenu(NSMenu(Menu.Handle));
    InstallChartWindowMenu(WindowItem);
  end;
  SelectChartWindow(First);
  Settle;
  OpenMenu;
  WriteLn('Window menu after tab switches: ', OpenedTitles);
  Check((Occurrences('|Fill|', OpenedTitles) <= 1) and (Occurrences('|Center|', OpenedTitles) <= 1) and
    (Occurrences('|Move & Resize|', OpenedTitles) <= 1) and
    (Occurrences('|Full Screen Tile|', OpenedTitles) <= 1) and
    (Occurrences('|Arrange in Front|', OpenedTitles) <= 1) and
    (Occurrences('|Bring All to Front|', OpenedTitles) = 1),
    'after tab switches the window commands still appear once');
  Probe.release;
end;

function ChartIn(Form: TForm): TPanel;
begin
  Result := TPanel.Create(Form);
  Result.Parent := Form;
  Result.Align := alClient;
end;

procedure CheckChrome;
var
  A, B: TForm;
  ChartA, ChartB: TPanel;
  Top, Left: TPanel;
  Chrome: array[0..1] of TControl;
  i: Integer;
begin
  A := MakeForm('Chart_A');
  B := MakeForm('Chart_B');
  ChartA := ChartIn(A);
  ChartB := ChartIn(B);
  Top := TPanel.Create(nil);
  Top.Height := 40;
  Top.Align := alTop;
  Left := TPanel.Create(nil);
  Left.Width := 30;
  Left.Align := alLeft;
  Chrome[0] := Top;
  Chrome[1] := Left;
  MoveChartChrome(Chrome, A, nil, ChartA);
  Settle;
  Check((ChartA.Width = A.ClientWidth - 30) and (ChartA.Height = A.ClientHeight - 40),
    'the chart fills what the toolbars leave free');
  MoveChartChrome(Chrome, B, ChartA, ChartB);
  Settle;
  Check((ChartB.Width = B.ClientWidth - 30) and (ChartB.Height = B.ClientHeight - 40),
    'the chart of the new tab makes room for the toolbars');
  ChartA.OnResize := @Requests.Resized;
  ChartB.OnResize := @Requests.Resized;
  for i := 1 to 3 do
  begin
    MoveChartChrome(Chrome, A, ChartB, ChartA);
    Settle;
    MoveChartChrome(Chrome, B, ChartA, ChartB);
    Settle;
  end;
  Check(Requests.Resizes = 0, 'switching tabs resizes no chart (' + IntToStr(Requests.Resizes) + ')');
  Check(ChartA.Width = A.ClientWidth - 30, 'the chart left behind keeps its size');
  // A window resize still reaches the chart that has the toolbars.
  B.Width := B.Width + 50;
  Settle;
  Check((Requests.Resizes = 1) and (ChartB.Width = B.ClientWidth - 30),
    'resizing the window resizes its chart');
  B.Width := B.Width - 50;
  Settle;
  Requests.Resizes := 0;
  MoveChartChrome(Chrome, A, ChartB, ChartA);
  Settle;
  Check(Requests.Resizes = 0, 'the chart left in a background tab keeps its size');
  Check(Top.Parent = A, 'the toolbars moved into the window');
  ChartA.OnResize := nil;
  ChartB.OnResize := nil;
  Top.Parent := nil;
  Left.Parent := nil;
  Top.Free;
  Left.Free;
  A.Free;
  B.Free;
end;

procedure PostKey(Window: NSWindow; Code: Word; const Chars: string);
var
  Event: NSEvent;
  Text: NSString;
begin
  Text := NSString.stringWithUTF8String(PChar(Chars));
  Event := NSEvent.keyEventWithType_location_modifierFlags_timestamp_windowNumber_context_characters_charactersIgnoringModifiers_isARepeat_keyCode(
    NSKeyDown, NSZeroPoint, 0, 0, Window.windowNumber, nil, Text, Text, False, Code);
  NSApp.postEvent_atStart(Event, False);
  Settle;
end;

procedure CheckKeys;
var
  K: TForm;
  Edit: TEdit;
  Window: NSWindow;
begin
  K := MakeForm('Chart_K');
  ChartIn(K);
  Edit := TEdit.Create(K);
  Edit.Parent := K;
  Edit.Align := alTop;
  WireChartKeys(K, @Requests.KeyDown);
  Window := FormWindow(K);
  NSApp.activateIgnoringOtherApps(True);
  Window.makeKeyAndOrderFront(nil);
  Window.makeFirstResponder(nil);
  Settle;
  Check(not ChartWindowEditingText(K), 'no text is edited in a chart window at first');
  Requests.LastKey := 0;
  PostKey(Window, 123, #$EF#$9C#$82); // left arrow
  Check(Requests.LastKey = VK_LEFT, 'an arrow key typed in a chart window reaches the chart (' +
    IntToStr(Requests.LastKey) + ')');
  Edit.SetFocus;
  Settle;
  Check(ChartWindowEditingText(K), 'a text field being edited keeps its keys');
  K.Free;
end;

begin
  Application.Initialize;
  Requests := TRequests.Create;
  CheckChrome;
  CheckKeys;
  SetChartTabRequest(@Requests.NewTab);
  First := MakeForm('Chart_1');
  Second := MakeForm('Chart_2');
  Other := MakeForm('Settings');
  Check(FormWindow(First) <> nil, 'a shown form has a window');
  CheckProxy;
  CheckSaveAlert;
  if not ChartTabsAvailable then
  begin
    AdoptChartWindow(First, nil);
    AdoptChartWindow(Second, First);
    SelectChartWindow(First);
    Check(ChartTabCount(First) = 1, 'without Swift a chart window stays alone');
    Check(Requests.Count = 0, 'without Swift nothing asks for a tab');
    Check(ChartTabPosition(Second) = 0, 'without Swift every chart window stands first');
    WriteLn('PASS: without the Swift object chart windows stay untabbed');
    Halt(0);
  end;

  AdoptChartWindow(First, nil);
  AdoptChartWindow(Second, First);
  Settle;
  Check(ChartTabCount(First) = 2, 'the first chart window has two tabs');
  Check(ChartTabCount(Second) = 2, 'the second chart window is in the same group');
  Check(ChartTabCount(Other) = 1, 'another window is not a chart tab');
  Check(NSString(FormWindow(First).performSelector(objcselector('tabbingIdentifier'))).isEqualToString(
    NSSTR('io.github.pu-shd.celeste.chart')), 'chart windows share the chart identifier');

  Check(FormWindow(Second).respondsToSelector(objcselector('newWindowForTab:')),
    'chart windows answer the + button');
  FormWindow(Second).performSelector_withObject(objcselector('newWindowForTab:'), nil);
  Check(Requests.Count = 1, 'the + button asks for one new chart');
  FormWindow(Other).performSelector_withObject(objcselector('newWindowForTab:'), nil);
  Check(Requests.Count = 1, 'a window that is not a chart tab asks for nothing');

  SelectChartWindow(First);
  Settle;
  Check(SelectedWindow(FormWindow(First)) = FormWindow(First), 'selecting the first chart shows its tab');
  SelectChartWindow(Second);
  Settle;
  Check(SelectedWindow(FormWindow(First)) = FormWindow(Second), 'selecting the second chart shows its tab');

  // LCL bounds exclude the tab bar, so copying them would lose its height.
  MatchWindowFrame(Other, Second);
  Settle;
  Check(SameFrame(FormWindow(Other), FormWindow(Second)), 'a matched window takes the tab''s whole frame');
  Check(Other.Height >= Second.Height, 'the untabbed window keeps the tab bar''s height as content');

  Third := MakeForm('Chart_3');
  AdoptChartWindow(Third, First);
  Settle;
  Check(ChartTabCount(First) = 3, 'a third chart window joins the group');
  Check((ChartTabPosition(First) = 0) and (ChartTabPosition(Second) = 1) and
    (ChartTabPosition(Third) = 2), 'each chart window knows where its tab stands');
  Check(NSArray(FormWindow(First).performSelector(objcselector('tabbedWindows'))).lastObject =
    FormWindow(Third), 'a new chart window is the last tab');
  First.Caption := 'Chart_9';
  SelectChartWindow(Second);
  Settle;
  ArrangeChartTabsByName(First);
  Settle;
  Check((ChartTabPosition(Second) = 0) and (ChartTabPosition(Third) = 1) and
    (ChartTabPosition(First) = 2), 'Arrange Tabs By Name orders the tabs by name');
  Check(SelectedWindow(FormWindow(First)) = FormWindow(Second), 'arranging keeps the selected tab');
  ArrangeChartTabsByOpeningOrder(Third);
  Settle;
  Check((ChartTabPosition(First) = 0) and (ChartTabPosition(Second) = 1) and
    (ChartTabPosition(Third) = 2), 'Arrange Tabs By Opening Order restores the opening order');
  Check(SelectedWindow(FormWindow(First)) = FormWindow(Second), 'the selected tab stays selected');
  First.Caption := 'Chart_1';
  CheckWindowMenu;
  if GetEnvironmentVariable('CHART_TABS_FREE_TABBED') = '' then
  begin
    DetachChartWindow(Third);
    Settle;
    Check(ChartTabCount(First) = 2, 'a detached chart window leaves the group');
    Check(not FormWindow(Third).isVisible, 'a detached chart window is hidden');
  end;
  Third.Release;
  Settle;
  Check(ChartTabCount(First) = 2, 'freeing a chart window leaves the other tabs');

  Second.Close;
  Settle;
  Check(ChartTabCount(First) = 1, 'closing a chart window removes its tab');

  WriteLn('PASS: ', Checks, ' chart tab checks');
end.
