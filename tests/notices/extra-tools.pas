// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program ExtraToolsTest;

{ Customize Extra Tools (cu_extra_tools, ExtraTools.swift), the native sheet for
  the object, left and right bars on macOS:
  - Toolbar Editor lines keep their icons, and the macOS main bar default leaves
    out new chart, open, save, print, Cascade, Tile Vertically, Redo, advanced
    search and Now, with a space before the search field;
  - the sheet offers the editor's actions (not those without a hint), the
    registered controls and a divider, and opens on the bar asked for;
  - an item goes in one bar only, and not if the main toolbar has it; dividers
    can repeat;
  - adding, removing, moving and the default set change only the chosen bar, and
    nothing reaches Celeste before Done; Cancel sends nothing;
  - Done sends every bar back as editor lines;
  - without the Swift object there is no sheet, and the Toolbar Editor stays. }

{$mode objfpc}{$H+}
{$modeswitch objectivec1}

uses Interfaces, Classes, Controls, Forms, ExtCtrls, ActnList, SysUtils, CocoaAll,
  cu_chart_tabs, cu_window_toolbar, cu_extra_tools;

type
  TExtraToolsTesting = objcclass external name 'CDCExtraTools' (NSObject)
    function isShown: ObjCBOOL; message 'isShown';
    function selectedBar: NSInteger; message 'selectedBar';
    function paletteNames: NSArray; message 'paletteNames';
    function barNames(Index: NSInteger): NSArray; message 'barNames:';
    function defaultNames(Index: NSInteger): NSArray; message 'defaultNames:';
    function isAvailable(Name: NSString): ObjCBOOL; message 'isAvailable:';
    procedure insert_at(Name: NSString; Index: NSInteger); message 'insert:at:';
    procedure removeAt(Index: NSInteger); message 'removeAt:';
    procedure moveFrom_to(From, ATo: NSInteger); message 'moveFrom:to:';
    procedure selectBar(Index: NSInteger); message 'selectBar:';
    procedure useDefaults; message 'useDefaults';
    procedure done; message 'done';
    procedure cancel; message 'cancel';
  end;

  TRecorder = class
    Applied: string;
    Runs: Integer;
    procedure Apply(Top, Left, Right: TStrings);
    procedure Execute(Sender: TObject);
  end;

var
  Checks: Integer = 0;
  Recorder: TRecorder;

procedure Check(Ok: Boolean; const What: string);
begin
  if not Ok then
  begin
    WriteLn('FAILED: ', What);
    Halt(1);
  end;
  Inc(Checks);
end;

function Joined(Lines: TStrings): string;
var
  i: Integer;
begin
  Result := '';
  for i := 0 to Lines.Count - 1 do
  begin
    if i > 0 then
      Result := Result + ',';
    Result := Result + Lines[i];
  end;
end;

procedure TRecorder.Apply(Top, Left, Right: TStrings);
begin
  Inc(Runs);
  Applied := Joined(Top) + '|' + Joined(Left) + '|' + Joined(Right);
end;

procedure TRecorder.Execute(Sender: TObject);
begin
end;

function Names(List: NSArray): string;
var
  i: Integer;
begin
  Result := '';
  for i := 0 to Integer(List.count) - 1 do
  begin
    if i > 0 then
      Result := Result + ' ';
    Result := Result + NSString(List.objectAtIndex(i)).UTF8String;
  end;
end;

procedure Settle;
var
  i: Integer;
begin
  for i := 1 to 20 do
  begin
    Application.ProcessMessages;
    NSRunLoop.currentRunLoop.runUntilDate(NSDate.dateWithTimeIntervalSinceNow(0.02));
  end;
end;

function Lines(const Items: array of string): TStringList;
var
  i: Integer;
begin
  Result := TStringList.Create;
  for i := 0 to High(Items) do
    Result.Add(Items[i]);
end;

var
  Main: TForm;
  Actions: TActionList;
  FOV: TPanel;
  Customizer: TExtraToolsCustomizer;
  Tools: TExtraToolsTesting;
  Top, Left, Right, TopDefault, LeftDefault, RightDefault, MainBar, Icons, Thin: TStringList;

procedure AddAction(const AName, Hint: string; Image: Integer);
var
  Action: TAction;
begin
  Action := TAction.Create(Actions);
  Action.Name := AName;
  Action.Caption := AName;
  Action.Hint := Hint;
  Action.ImageIndex := Image;
  Action.ActionList := Actions;
  Action.OnExecute := @Recorder.Execute;
end;

begin
  Check(ExtraToolsLineName('13;ShowStars') = 'ShowStars', 'a line gives its item name');
  Check(ExtraToolsLineName('nothing') = '', 'a line without an icon gives no name');
  Top := Lines(['13;ShowStars', '100;Divider']);
  Icons := TStringList.Create;
  Icons.Values['ShowGrid'] := '19';
  Check(ExtraToolsLine('ShowStars', Top, Icons) = '13;ShowStars', 'a line keeps its icon');
  Check(ExtraToolsLine('ShowGrid', Top, Icons) = '19;ShowGrid', 'a new item gets its icon');
  Check(ExtraToolsLine('Divider', nil, nil) = '100;Divider', 'a divider is a divider line');
  Check(ExtraToolsLine('Unknown', Top, Icons) = '', 'an unknown item gives no line');
  Icons.Free;
  Top.Free;
  // The standard main bar (u_constant) becomes the macOS default.
  Thin := Lines(['0;FileNew1', '1;FileOpen1', '2;FileSaveAs1', '3;Print1',
    '82;ViewNightVision', '100;Divider', '4;Cascade1', '14;TileVertical1', '100;Divider',
    '19;Undo', '20;Redo', '6;zoomplus', '7;zoomminus', '8;ZoomBar', '99;MagPanel',
    '121;LockMagnitude', '102;quicksearch', '100;Divider', '76;Search1', '78;Position',
    '46;listobj', '98;Obslist', '75;Calendar', '94;PlanetInfo', '100;Divider', '43;TimeDec',
    '84;TimeReset', '44;TimeInc', '88;Animation', '103;TimeValPanel', '104;TimeU',
    '100;Divider', '48;TelescopeConnect', '51;TelescopeSync', '50;TelescopeSlew',
    '95;TelescopeAbortSlew']);
  ThinMacMainBar(Thin);
  Check(Joined(Thin) = '82;ViewNightVision,100;Divider,19;Undo,6;zoomplus,7;zoomminus,' +
    '8;ZoomBar,99;MagPanel,121;LockMagnitude,100;Divider,102;quicksearch,100;Divider,' +
    '78;Position,46;listobj,98;Obslist,75;Calendar,94;PlanetInfo,100;Divider,43;TimeDec,' +
    '44;TimeInc,88;Animation,103;TimeValPanel,104;TimeU,100;Divider,48;TelescopeConnect,' +
    '51;TelescopeSync,50;TelescopeSlew,95;TelescopeAbortSlew',
    'the macOS default leaves out new, open, save, print, Cascade, Tile Vertically, ' +
    'Redo, advanced search and Now, and spaces the search field apart: ' + Joined(Thin));
  Thin.Free;
  // Spaces never meet, start or end the bar, and none goes before a first search field.
  Thin := Lines(['102;quicksearch', '100;Divider', '4;Cascade1', '100;Divider',
    '6;zoomplus', '3;Print1', '100;Divider']);
  ThinMacMainBar(Thin);
  Check(Joined(Thin) = '102;quicksearch,100;Divider,6;zoomplus',
    'the macOS default keeps one space between groups and none at the ends: ' +
    Joined(Thin));
  Thin.Free;

  Application.Initialize;
  Recorder := TRecorder.Create;
  Customizer := CreateExtraToolsCustomizer;
  if NSClassFromString(NSStr('CDCExtraTools')) = nil then
  begin
    Check(Customizer = nil, 'without the Swift object there is no Extra Tools sheet');
    WriteLn('PASS: without the Swift object the Toolbar Editor edits Extra Tools');
    Halt(0);
  end;
  Check(Customizer <> nil, 'with the Swift object the Extra Tools sheet exists');
  Customizer.OnApply := @Recorder.Apply;
  Tools := TExtraToolsTesting(Customizer.Tools);

  Main := TForm.CreateNew(nil);
  Main.SetBounds(80, 80, 900, 600);
  Actions := TActionList.Create(Main);
  AddAction('ShowStars', 'Show stars', 13);
  AddAction('ShowGrid', 'Show the grid', 19);
  AddAction('Calendar', 'Calendar', 75);
  AddAction('ShowLines', 'Constellation lines', 17);
  AddAction('SetFOV1', '', 3);
  FOV := TPanel.Create(Main);
  FOV.Name := 'ToolBarFOV';
  Main.Show;
  Settle;

  Check(not Customizer.HasCatalog, 'no catalog before Celeste sends one');
  Customizer.SetCatalog([Actions], [FOV], ['FOV bar'], [32], 'Divider', nil);
  Check(Customizer.HasCatalog, 'the catalog arrives');
  Check(Names(Tools.paletteNames) = 'ShowStars ShowGrid Calendar ShowLines ToolBarFOV Divider',
    'the sheet offers the editor''s actions, the controls and a divider: ' +
    Names(Tools.paletteNames));

  Top := Lines(['13;ShowStars', '100;Divider', '17;ShowLines']);
  Left := Lines([]);
  Right := Lines(['32;ToolBarFOV']);
  TopDefault := Lines(['13;ShowStars', '19;ShowGrid']);
  LeftDefault := Lines(['19;ShowGrid', '75;Calendar', '100;Divider', '17;ShowLines']);
  RightDefault := Lines(['32;ToolBarFOV']);
  MainBar := Lines(['75;Calendar']);
  Customizer.Open(FormWindow(Main), 1, ['Top', 'Left', 'Right'], [Top, Left, Right],
    [TopDefault, LeftDefault, RightDefault], MainBar);
  Settle;
  Check(Tools.isShown, 'the sheet opens');
  Check(FormWindow(Main).attachedSheet <> nil, 'it is a sheet on the chart window');
  Check(Tools.selectedBar = 1, 'it opens on the bar asked for');
  Check(Names(Tools.barNames(0)) = 'ShowStars Divider ShowLines', 'it shows the top bar''s items');
  Check(Names(Tools.defaultNames(1)) = 'ShowGrid Calendar Divider ShowLines',
    'each bar has its default set');
  Check(not Tools.isAvailable(NSStr('Calendar')), 'an item of the main toolbar is not offered');
  Check(not Tools.isAvailable(NSStr('ShowStars')), 'an item of another bar is not offered');
  Check(Tools.isAvailable(NSStr('ShowGrid')) and Tools.isAvailable(NSStr('Divider')),
    'unused items and dividers are offered');

  Tools.insert_at(NSStr('ShowGrid'), -1);
  Tools.insert_at(NSStr('Calendar'), -1);
  Tools.insert_at(NSStr('ShowStars'), -1);
  Tools.insert_at(NSStr('Divider'), 0);
  Tools.insert_at(NSStr('Divider'), -1);
  Check(Names(Tools.barNames(1)) = 'Divider ShowGrid Divider',
    'items once, dividers as often as wanted: ' + Names(Tools.barNames(1)));
  Tools.moveFrom_to(0, -1);
  Tools.removeAt(1);
  Check(Names(Tools.barNames(1)) = 'ShowGrid Divider',
    'items move and go: ' + Names(Tools.barNames(1)));
  Tools.moveFrom_to(1, 0);
  Check(Names(Tools.barNames(1)) = 'Divider ShowGrid', 'an item moves before another');
  Check(Recorder.Runs = 0, 'nothing reaches Celeste before Done');

  Tools.selectBar(2);
  Tools.removeAt(0);
  Tools.useDefaults;
  Check(Names(Tools.barNames(2)) = 'ToolBarFOV', 'the default set comes back');
  Tools.selectBar(1);
  Tools.useDefaults;
  Check(Names(Tools.barNames(1)) = 'ShowGrid Divider',
    'the default set leaves out items used elsewhere: ' + Names(Tools.barNames(1)));
  Check(Names(Tools.barNames(0)) = 'ShowStars Divider ShowLines', 'other bars stay as they are');

  Tools.done;
  Settle;
  Check(not Tools.isShown and (FormWindow(Main).attachedSheet = nil), 'Done closes the sheet');
  Check(Recorder.Runs = 1, 'Done sends the bars once');
  Check(Recorder.Applied = '13;ShowStars,100;Divider,17;ShowLines|19;ShowGrid,100;Divider|' +
    '32;ToolBarFOV', 'Done sends every bar as editor lines: ' + Recorder.Applied);

  Customizer.Open(FormWindow(Main), 0, ['Top', 'Left', 'Right'], [Top, Left, Right],
    [TopDefault, LeftDefault, RightDefault], MainBar);
  Settle;
  Check(Tools.isShown and (Tools.selectedBar = 0), 'the sheet opens again, on the top bar');
  Check(Names(Tools.barNames(1)) = '', 'it starts from Celeste''s bars, not the last sheet');
  Tools.insert_at(NSStr('ShowGrid'), 0);
  Tools.cancel;
  Settle;
  Check(not Tools.isShown and (Recorder.Runs = 1), 'Cancel closes the sheet and sends nothing');

  Customizer.Free;
  Top.Free;
  Left.Free;
  Right.Free;
  TopDefault.Free;
  LeftDefault.Free;
  RightDefault.Free;
  MainBar.Free;
  Main.Free;
  Recorder.Free;
  WriteLn('PASS: ', Checks, ' extra tools checks');
end.
