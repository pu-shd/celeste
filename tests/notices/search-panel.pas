// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program SearchPanelTest;

{ Edit > Advanced search as a native Find panel (cu_search_panel,
  AdvancedSearch.swift), with a stand-in for Celeste's search window:
  - the panel is a floating panel that stays open after a search;
  - its pop-up menu lists the kinds in groups and starts at the last kind;
  - a catalog kind shows a number field and a catalog pop-up whose prefix
    replaces the catalog typed, and Find searches for what was typed;
  - a name kind shows a list the filter narrows, and Find searches for the
    chosen name by its place in Celeste's list;
  - comets are filtered by Celeste, starting from its filter;
  - an online kind shows the servers and sources, and passes the choice;
  - a miss is said in the panel; a find clears it; Object Info, on the left,
    asks for details, and is unavailable while no object is typed or chosen;
  - without the Swift object there is no panel, and Celeste keeps its own
    search window. }

{$mode objfpc}{$H+}
{$modeswitch objectivec1}

uses Interfaces, Classes, Forms, SysUtils, CocoaAll, cu_window_toolbar, cu_search_panel;

type
  TSearchTesting = objcclass external name 'CDCAdvancedSearch' (NSWindowController)
    function kindPopUp: NSPopUpButton; message 'kindPopUp';
    function catalogPopUp: NSPopUpButton; message 'catalogPopUp';
    function idField: NSTextField; message 'idField';
    function filterField: NSSearchField; message 'filterField';
    function onlineField: NSTextField; message 'onlineField';
    function serverPopUp: NSPopUpButton; message 'serverPopUp';
    function sourceControl: NSSegmentedControl; message 'sourceControl';
    function messageLabel: NSTextField; message 'messageLabel';
    function kind: NSInteger; message 'kind';
    function message_: NSString; message 'message';
    function searchCount: NSInteger; message 'searchCount';
    function shownNames: NSArray; message 'shownNames';
    procedure selectKind(AKind: NSInteger); message 'selectKind:';
    procedure insertCatalog(Catalog: NSString); message 'insertCatalog:';
    procedure filterChanged(Sender: id); message 'filterChanged:';
    procedure selectNameAt(Row: NSInteger); message 'selectNameAt:';
    procedure find(Sender: id); message 'find:';
    procedure findInfo(Sender: id); message 'findInfo:';
    function infoButton: NSButton; message 'infoButton';
    function findButton: NSButton; message 'findButton';
    procedure updateButtons; message 'updateButtons';
  end;

  { Kinds: 0 Nebula (catalog), 1 Star name (list), 2 Comet (filtered),
    3 Online. }
  TFakeSource = class(TSearchPanelSource)
  public
    Kind, Index, GotServer, GotSource: Integer;
    Text, LastFilter, Answer: string;
    Info: Boolean;
    Finds: Integer;
    procedure GetKindTitles(List: TStrings); override;
    function KindOrder: TSearchKindOrder; override;
    function CurrentKind: Integer; override;
    function KindStyle(AKind: Integer): Integer; override;
    procedure GetCatalogs(AKind: Integer; List: TStrings); override;
    procedure GetNames(AKind: Integer; const Filter: string; List: TStrings); override;
    function KindFilter(AKind: Integer): string; override;
    procedure GetServers(List: TStrings); override;
    procedure GetSources(List: TStrings); override;
    function Server: Integer; override;
    function Source: Integer; override;
    function Find(AKind: Integer; const AText: string; AIndex, AServer, ASource: Integer;
      AInfo: Boolean): string; override;
  end;

var
  Checks: Integer = 0;

procedure Check(Ok: Boolean; const What: string);
begin
  if not Ok then
  begin
    WriteLn('FAILED: ', What);
    Halt(1);
  end;
  Inc(Checks);
end;

procedure Settle(Seconds: Double = 0.3);
var
  Until_: TDateTime;
begin
  Until_ := Now + Seconds / 86400;
  repeat
    Application.ProcessMessages;
    NSRunLoop.currentRunLoop.runUntilDate(NSDate.dateWithTimeIntervalSinceNow(0.02));
  until Now >= Until_;
end;

function S(Value: NSString): string;
begin
  if Value = nil then
    Result := ''
  else
    Result := StrPas(Value.UTF8String);
end;

function Joined(Items: NSArray): string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to Integer(Items.count) - 1 do
  begin
    if I > 0 then
      Result := Result + ',';
    Result := Result + S(NSString(Items.objectAtIndex(I)));
  end;
end;

procedure TFakeSource.GetKindTitles(List: TStrings);
begin
  List.CommaText := '"Nebulae","Star Common Name","Comets","Online NED, Simbad, Vizier"';
end;

function TFakeSource.KindOrder: TSearchKindOrder;
begin
  Result := nil;
  SetLength(Result, 6);
  Result[0] := 0;
  Result[1] := SearchKindSeparator;
  Result[2] := 1;
  Result[3] := 2;
  Result[4] := SearchKindSeparator;
  Result[5] := 3;
end;

function TFakeSource.CurrentKind: Integer;
begin
  Result := 1;
end;

function TFakeSource.KindStyle(AKind: Integer): Integer;
begin
  case AKind of
    0: Result := ssCatalog;
    1: Result := ssList;
    2: Result := ssFilteredList;
  else
    Result := ssOnline;
  end;
end;

procedure TFakeSource.GetCatalogs(AKind: Integer; List: TStrings);
begin
  List.CommaText := 'M,NGC,IC';
end;

procedure TFakeSource.GetNames(AKind: Integer; const Filter: string; List: TStrings);
begin
  if AKind = 1 then
    List.CommaText := 'Sirius,Vega,Betelgeuse,"Véga Minor"'
  else
  begin
    LastFilter := Filter;
    if Filter = 'C/2026' then
      List.CommaText := '"C/2026 A1 (Test)","C/2026 B2 (Other)"'
    else
      List.CommaText := '"P/1 Halley"';
  end;
end;

function TFakeSource.KindFilter(AKind: Integer): string;
begin
  if AKind = 2 then
    Result := 'C/2026'
  else
    Result := '';
end;

procedure TFakeSource.GetServers(List: TStrings);
begin
  List.CommaText := '"CDS Strasbourg","Harvard"';
end;

procedure TFakeSource.GetSources(List: TStrings);
begin
  List.CommaText := 'NED,Simbad,Vizier,All';
end;

function TFakeSource.Server: Integer;
begin
  Result := 1;
end;

function TFakeSource.Source: Integer;
begin
  Result := 2;
end;

function TFakeSource.Find(AKind: Integer; const AText: string; AIndex, AServer, ASource: Integer;
  AInfo: Boolean): string;
begin
  Inc(Finds);
  Kind := AKind;
  Text := AText;
  Index := AIndex;
  GotServer := AServer;
  GotSource := ASource;
  Info := AInfo;
  Result := Answer;
end;

var
  Source: TFakeSource;
  Search: TSearchPanel;
  Panel: TSearchTesting;
  Window: NSWindow;
  Menu: NSMenu;
  Bounds: TRect;
  Before: Integer;
begin
  Application.Initialize;
  Source := TFakeSource.Create;
  Search := CreateSearchPanel(Source);
  if NSClassFromString(NSStr('CDCAdvancedSearch')) = nil then
  begin
    Check(Search = nil, 'without the Swift object there is no search panel');
    WriteLn('PASS: without the Swift object Celeste keeps its search window');
    Halt(0);
  end;
  Check(Search <> nil, 'with the Swift object the search panel exists');
  Panel := TSearchTesting(Search.Panel);

  Search.Show('Advanced search');
  Settle;
  Window := Panel.window;
  Check(Search.Shown and Window.isVisible, 'Advanced search shows the panel');
  Check(Window.isKindOfClass(NSPanel) and NSPanel(Window).isFloatingPanel,
    'the panel floats over the charts');
  Check(S(Window.title) = 'Advanced search', 'the panel has the menu item''s title');
  Bounds := Search.Bounds;
  Check((Bounds.Right > Bounds.Left) and (Bounds.Bottom > Bounds.Top),
    'the panel reports its place on screen');

  // Kinds, grouped, starting at the last kind.
  Menu := Panel.kindPopUp.menu;
  Check(Menu.numberOfItems = 6, Format('the kind menu has 4 kinds and 2 separators, not %d',
    [Integer(Menu.numberOfItems)]));
  Check(NSMenuItem(Menu.itemAtIndex(1)).isSeparatorItem and
    NSMenuItem(Menu.itemAtIndex(4)).isSeparatorItem, 'separators group the kinds');
  Check(S(NSMenuItem(Menu.itemAtIndex(5)).title) = 'Online NED, Simbad, Vizier',
    'the kinds have Celeste''s titles');
  Check((Panel.kind = 1) and (S(Panel.kindPopUp.titleOfSelectedItem) = 'Star Common Name'),
    'the panel starts at the last kind');

  // A name list, filtered by the panel; Find passes the name's place.
  Check(Joined(Panel.shownNames) = 'Sirius,Vega,Betelgeuse,Véga Minor', 'the list shows the names: ' + Joined(Panel.shownNames));
  Check(Window.firstResponder.isKindOfClass(NSTextView) and
    (Pointer(NSTextView(Window.firstResponder).delegate) = Pointer(Panel.filterField)),
    'typing goes to the filter');
  Check(Panel.infoButton.isEnabled, 'Object Info is available with a name chosen');
  Panel.filterField.setStringValue(NSStr('zzz'));
  Panel.filterChanged(nil);
  Check((Panel.shownNames.count = 0) and not Panel.infoButton.isEnabled,
    'Object Info is unavailable when the filter leaves no name');
  Panel.filterField.setStringValue(NSStr('vega'));
  Panel.filterChanged(nil);
  Check(Joined(Panel.shownNames) = 'Vega,Véga Minor',
    'the filter keeps matching names, ignoring case and accents: ' + Joined(Panel.shownNames));
  Panel.selectNameAt(1);
  Source.Answer := '';
  Panel.find(nil);
  Check((Source.Finds = 1) and (Source.Kind = 1) and (Source.Index = 3) and
    (Source.Text = 'Véga Minor') and not Source.Info,
    Format('Find searches for the chosen name: kind %d, index %d, %s',
    [Source.Kind, Source.Index, Source.Text]));
  Check(Search.Shown, 'the panel stays open after a find');
  Check(S(Panel.message_) = '', 'a find says nothing');

  // A catalog kind: number field and catalog pop-up.
  Panel.selectKind(0);
  Check(Panel.kind = 0, 'choosing a kind shows it');
  // Object Info: on the left, unavailable without an object.
  Check(S(Panel.infoButton.title) = 'Object Info', 'the details button is Object Info');
  Check(Panel.infoButton.frame.origin.x < Panel.findButton.frame.origin.x - 50,
    'Object Info sits on the left, apart from Find');
  Check(not Panel.infoButton.isEnabled, 'Object Info is unavailable with no number typed');
  Before := Source.Finds;
  Panel.findInfo(nil);
  Check((Source.Finds = Before) and (S(Panel.message_) = ''),
    'with no object Object Info neither searches nor shows a message');
  Panel.idField.setStringValue(NSStr('  '));
  Panel.updateButtons;
  Check(not Panel.infoButton.isEnabled, 'spaces are no object');
  Check(Panel.catalogPopUp.numberOfItems = 4, 'the catalog pop-up lists the catalogs');
  Check(not Panel.catalogPopUp.isHidden and not Panel.idField.isHiddenOrHasHiddenAncestor,
    'the catalog fields are shown');
  Check(Panel.filterField.isHiddenOrHasHiddenAncestor, 'the name list is hidden');
  Panel.idField.setStringValue(NSStr('31'));
  Panel.insertCatalog(NSStr('M'));
  Check(S(Panel.idField.stringValue) = 'M31', 'a catalog goes in front of the number');
  Check(Panel.infoButton.isEnabled, 'Object Info is available once a number is typed');
  Panel.insertCatalog(NSStr('NGC'));
  Check(S(Panel.idField.stringValue) = 'NGC31', 'a catalog replaces the catalog typed');
  Panel.idField.setStringValue(NSStr('NGC 7000'));
  Source.Answer := 'NGC 7000 Not found! Maybe the catalog is not installed.';
  Panel.find(nil);
  Check((Source.Kind = 0) and (Source.Text = 'NGC 7000') and (Source.Index = -1),
    'Find searches for the catalog number typed');
  Check(S(Panel.message_) = Source.Answer, 'a miss is said in the panel');
  Check(S(Panel.messageLabel.stringValue) = Source.Answer, 'the panel shows the miss');
  Check(not Panel.messageLabel.isHiddenOrHasHiddenAncestor, 'the miss is visible');
  Source.Answer := '';
  Panel.findInfo(nil);
  Check(Source.Info and (Source.Text = 'NGC 7000'), 'Object Info asks for the details');
  Check(Panel.messageLabel.isHiddenOrHasHiddenAncestor, 'a find clears the miss');

  // Comets: Celeste filters, starting from its filter.
  Panel.selectKind(2);
  Check((S(Panel.filterField.stringValue) = 'C/2026') and (Source.LastFilter = 'C/2026'),
    'comets start from Celeste''s filter');
  Check(Joined(Panel.shownNames) = 'C/2026 A1 (Test),C/2026 B2 (Other)', 'the comets are listed');
  Panel.filterField.setStringValue(NSStr('P/'));
  Panel.filterChanged(nil);
  Check((Source.LastFilter = 'P/') and (Joined(Panel.shownNames) = 'P/1 Halley'),
    'a new filter asks Celeste again');
  Panel.find(nil);
  Check((Source.Kind = 2) and (Source.Index = 0) and (Source.Text = 'P/1 Halley'),
    'Find searches for the chosen comet');

  // Online: server and source.
  Panel.selectKind(3);
  Check(not Panel.infoButton.isEnabled, 'Object Info is unavailable with no name to look up');
  Check((Panel.serverPopUp.numberOfItems = 2) and (Panel.serverPopUp.indexOfSelectedItem = 1),
    'the servers are listed with Celeste''s choice');
  Check((Panel.sourceControl.segmentCount = 4) and (Panel.sourceControl.selectedSegment = 2),
    'the sources are listed with Celeste''s choice');
  Panel.onlineField.setStringValue(NSStr('Crab Nebula'));
  Panel.serverPopUp.selectItemAtIndex(0);
  Panel.sourceControl.setSelectedSegment(1);
  Source.Answer := 'Crab Nebula not found';
  Panel.find(nil);
  Check((Source.Kind = 3) and (Source.Text = 'Crab Nebula') and (Source.GotServer = 0) and
    (Source.GotSource = 1), 'an online search passes the server and source');
  Check(S(Panel.message_) = 'Crab Nebula not found', 'an online miss is said in the panel');

  Search.Close;
  Settle;
  Check(not Search.Shown, 'the panel closes');
  Search.Show('Advanced search');
  Settle;
  Check(Search.Shown and (Panel.kind = 1), 'shown again, the panel starts from Celeste''s kind');
  Search.Free;
  Source.Free;
  WriteLn('PASS: ', Checks, ' search panel checks');
end.
