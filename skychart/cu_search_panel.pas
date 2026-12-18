// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_search_panel;

{ Edit > Advanced search as a native macOS Find panel (AdvancedSearch.swift).

  The panel floats over the charts and stays open. A pop-up menu picks the
  kind of object and the panel shows that kind's fields: a catalog number with
  a catalog pop-up, a list of names with a filter, or a name looked up online
  with its server and source. Find centers the chart on the object; Object
  Info, available once an object is typed or chosen, shows its details too. When the object is not found the panel says why.

  A TSearchPanelSource gives the panel Celeste's kinds and lists and runs the
  search; cu_search_source.pas is the one built on the Lazarus search window.
  Without the Swift object (native tools that reuse these units) there is no
  panel, and Celeste keeps its own search window. }

{$mode objfpc}{$H+}
{$ifdef LCLCocoa}{$modeswitch objectivec1}{$endif}

interface

uses
  Classes, SysUtils, Types {$ifdef LCLCocoa}, CocoaAll{$endif};

const
  { How a kind is searched (AdvancedSearch.Style). }
  ssCatalog = 0;       // a catalog number typed in a field
  ssList = 1;          // a name chosen in a list the panel filters
  ssFilteredList = 2;  // a name chosen in a list the source filters
  ssOnline = 3;        // a name looked up online
  { A separator in the kind order. }
  SearchKindSeparator = -1;

type
  TSearchKindOrder = array of Integer;

  TSearchPanelSource = class
  public
    { The kinds' titles; a kind is its index. }
    procedure GetKindTitles(List: TStrings); virtual; abstract;
    { The kinds in menu order, with SearchKindSeparator between groups. }
    function KindOrder: TSearchKindOrder; virtual; abstract;
    function CurrentKind: Integer; virtual; abstract;
    function KindStyle(Kind: Integer): Integer; virtual; abstract;
    procedure GetCatalogs(Kind: Integer; List: TStrings); virtual; abstract;
    { The names of a list kind; Filter applies to ssFilteredList kinds only. }
    procedure GetNames(Kind: Integer; const Filter: string; List: TStrings); virtual; abstract;
    function KindFilter(Kind: Integer): string; virtual; abstract;
    procedure GetServers(List: TStrings); virtual; abstract;
    procedure GetSources(List: TStrings); virtual; abstract;
    function Server: Integer; virtual; abstract;
    function Source: Integer; virtual; abstract;
    { Search; Index is the place in GetNames of a list kind, else -1. Returns
      why the object was not found, or '' when it was. }
    function Find(Kind: Integer; const Text: string; Index, AServer, ASource: Integer;
      Info: Boolean): string; virtual; abstract;
  end;

{$ifdef LCLCocoa}
type
  TSearchPanel = class
  private
    FPanel: NSObject;
    FTarget: NSObject;
    function GetShown: Boolean;
    function GetBounds: TRect;
  public
    destructor Destroy; override;
    { Bring the panel forward, titled Title. }
    procedure Show(const Title: string);
    procedure Close;
    property Shown: Boolean read GetShown;
    { The panel's frame in LCL screen coordinates. }
    property Bounds: TRect read GetBounds;
    { The CDCAdvancedSearch, for tests. }
    property Panel: NSObject read FPanel;
  end;

{ The panel searching with Source (not owned), or nil without the Swift object. }
function CreateSearchPanel(Source: TSearchPanelSource): TSearchPanel;
{$endif}

implementation

{$ifdef LCLCocoa}
uses
  cu_window_toolbar;

type
  TCelesteSearchSource = objcprotocol external name 'CDCAdvancedSearchSource' (NSObjectProtocol)
    function searchKindTitles: NSArray; message 'searchKindTitles';
    function searchKindOrder: NSArray; message 'searchKindOrder';
    function currentSearchKind: NSInteger; message 'currentSearchKind';
    function styleForKind(Kind: NSInteger): NSInteger; message 'styleForKind:';
    function catalogsForKind(Kind: NSInteger): NSArray; message 'catalogsForKind:';
    function namesForKind_filter(Kind: NSInteger; Filter: NSString): NSArray;
      message 'namesForKind:filter:';
    function filterForKind(Kind: NSInteger): NSString; message 'filterForKind:';
    function onlineServers: NSArray; message 'onlineServers';
    function onlineSources: NSArray; message 'onlineSources';
    function onlineServer: NSInteger; message 'onlineServer';
    function onlineSource: NSInteger; message 'onlineSource';
    function findKind_text_index_server_source_info(Kind: NSInteger; Text: NSString;
      Index, AServer, ASource: NSInteger; Info: ObjCBOOL): NSString;
      message 'findKind:text:index:server:source:info:';
  end;

  TCelesteAdvancedSearch = objcclass external name 'CDCAdvancedSearch' (NSWindowController)
    class function makeWithSource(Source: TCelesteSearchSource): TCelesteAdvancedSearch;
      message 'makeWithSource:';
    procedure showWithTitle(Title: NSString); message 'showWithTitle:';
    procedure closePanel; message 'closePanel';
    function isShown: ObjCBOOL; message 'isShown';
    function panel: NSWindow; message 'panel';
  end;
  TCelesteAdvancedSearchClass = class of TCelesteAdvancedSearch;

  TSearchPanelTarget = objcclass(NSObject, TCelesteSearchSource)
  public
    Source: TSearchPanelSource;
    function searchKindTitles: NSArray;
    function searchKindOrder: NSArray;
    function currentSearchKind: NSInteger;
    function styleForKind(Kind: NSInteger): NSInteger;
    function catalogsForKind(Kind: NSInteger): NSArray;
    function namesForKind_filter(Kind: NSInteger; Filter: NSString): NSArray;
    function filterForKind(Kind: NSInteger): NSString;
    function onlineServers: NSArray;
    function onlineSources: NSArray;
    function onlineServer: NSInteger;
    function onlineSource: NSInteger;
    function findKind_text_index_server_source_info(Kind: NSInteger; Text: NSString;
      Index, AServer, ASource: NSInteger; Info: ObjCBOOL): NSString;
  end;

function UTF8Of(S: NSString): string;
begin
  if S = nil then
    Result := ''
  else
    Result := StrPas(S.UTF8String);
end;

function ArrayOf(List: TStrings): NSArray;
var
  Items: NSMutableArray;
  I: Integer;
begin
  Items := NSMutableArray.arrayWithCapacity(List.Count);
  for I := 0 to List.Count - 1 do
    Items.addObject(NativeStr(List[I]));
  Result := Items;
end;

{ An exception must not unwind through the panel's Objective-C frames: each
  call logs it and answers with nothing. }
procedure LogError(E: Exception);
begin
  WriteLn(StdErr, 'Advanced search: ', E.Message);
end;

type
  TStringsGetter = procedure(List: TStrings) of object;

function Strings(Get: TStringsGetter): NSArray;
var
  List: TStringList;
begin
  List := TStringList.Create;
  try
    try
      Get(List);
    except
      on E: Exception do
      begin
        LogError(E);
        List.Clear;
      end;
    end;
    Result := ArrayOf(List);
  finally
    List.Free;
  end;
end;

function TSearchPanelTarget.searchKindTitles: NSArray;
begin
  if Source = nil then
    Exit(NSArray.array_);
  Result := Strings(@Source.GetKindTitles);
end;

function TSearchPanelTarget.searchKindOrder: NSArray;
var
  Order: TSearchKindOrder;
  Items: NSMutableArray;
  I: Integer;
begin
  Items := NSMutableArray.array_;
  Result := Items;
  if Source = nil then
    Exit;
  try
    Order := Source.KindOrder;
  except
    on E: Exception do
    begin
      LogError(E);
      Exit;
    end;
  end;
  for I := 0 to High(Order) do
    Items.addObject(NSNumber.numberWithInteger(Order[I]));
end;

function TSearchPanelTarget.currentSearchKind: NSInteger;
begin
  Result := 0;
  if Source <> nil then
    try
      Result := Source.CurrentKind;
    except
      on E: Exception do
        LogError(E);
    end;
end;

function TSearchPanelTarget.styleForKind(Kind: NSInteger): NSInteger;
begin
  Result := ssCatalog;
  if Source <> nil then
    try
      Result := Source.KindStyle(Kind);
    except
      on E: Exception do
        LogError(E);
    end;
end;

function TSearchPanelTarget.catalogsForKind(Kind: NSInteger): NSArray;
var
  List: TStringList;
begin
  List := TStringList.Create;
  try
    if Source <> nil then
      try
        Source.GetCatalogs(Kind, List);
      except
        on E: Exception do
        begin
          LogError(E);
          List.Clear;
        end;
      end;
    Result := ArrayOf(List);
  finally
    List.Free;
  end;
end;

function TSearchPanelTarget.namesForKind_filter(Kind: NSInteger; Filter: NSString): NSArray;
var
  List: TStringList;
begin
  List := TStringList.Create;
  try
    if Source <> nil then
      try
        Source.GetNames(Kind, UTF8Of(Filter), List);
      except
        on E: Exception do
        begin
          LogError(E);
          List.Clear;
        end;
      end;
    Result := ArrayOf(List);
  finally
    List.Free;
  end;
end;

function TSearchPanelTarget.filterForKind(Kind: NSInteger): NSString;
var
  Text: string;
begin
  Text := '';
  if Source <> nil then
    try
      Text := Source.KindFilter(Kind);
    except
      on E: Exception do
        LogError(E);
    end;
  Result := NativeStr(Text);
end;

function TSearchPanelTarget.onlineServers: NSArray;
begin
  if Source = nil then
    Exit(NSArray.array_);
  Result := Strings(@Source.GetServers);
end;

function TSearchPanelTarget.onlineSources: NSArray;
begin
  if Source = nil then
    Exit(NSArray.array_);
  Result := Strings(@Source.GetSources);
end;

function TSearchPanelTarget.onlineServer: NSInteger;
begin
  Result := 0;
  if Source <> nil then
    try
      Result := Source.Server;
    except
      on E: Exception do
        LogError(E);
    end;
end;

function TSearchPanelTarget.onlineSource: NSInteger;
begin
  Result := 0;
  if Source <> nil then
    try
      Result := Source.Source;
    except
      on E: Exception do
        LogError(E);
    end;
end;

function TSearchPanelTarget.findKind_text_index_server_source_info(Kind: NSInteger;
  Text: NSString; Index, AServer, ASource: NSInteger; Info: ObjCBOOL): NSString;
var
  Message: string;
begin
  Message := '';
  if Source <> nil then
    try
      Message := Source.Find(Kind, UTF8Of(Text), Index, AServer, ASource, Info);
    except
      on E: Exception do
      begin
        LogError(E);
        Message := E.Message;
      end;
    end;
  Result := NativeStr(Message);
end;

function CreateSearchPanel(Source: TSearchPanelSource): TSearchPanel;
var
  PanelClass: TCelesteAdvancedSearchClass;
  Target: TSearchPanelTarget;
begin
  Result := nil;
  // Native tools reuse these units without linking the Swift object.
  PanelClass := TCelesteAdvancedSearchClass(NSClassFromString(NativeStr('CDCAdvancedSearch')));
  if PanelClass = nil then
    Exit;
  Result := TSearchPanel.Create;
  Target := TSearchPanelTarget.alloc.init;
  Target.Source := Source;
  Result.FTarget := Target;
  Result.FPanel := PanelClass.makeWithSource(TCelesteSearchSource(Target));
  Result.FPanel.retain;
end;

destructor TSearchPanel.Destroy;
begin
  if FPanel <> nil then
  begin
    TCelesteAdvancedSearch(FPanel).closePanel;
    FPanel.release;
  end;
  if FTarget <> nil then
  begin
    TSearchPanelTarget(FTarget).Source := nil;
    FTarget.release;
  end;
  inherited Destroy;
end;

procedure TSearchPanel.Show(const Title: string);
begin
  TCelesteAdvancedSearch(FPanel).showWithTitle(NativeStr(Title));
end;

procedure TSearchPanel.Close;
begin
  TCelesteAdvancedSearch(FPanel).closePanel;
end;

function TSearchPanel.GetShown: Boolean;
begin
  Result := TCelesteAdvancedSearch(FPanel).isShown;
end;

function TSearchPanel.GetBounds: TRect;
var
  Window: NSWindow;
  Frame: NSRect;
  Screens: NSArray;
  Height: Double;
begin
  Result := Rect(0, 0, 0, 0);
  Window := TCelesteAdvancedSearch(FPanel).panel;
  Screens := NSScreen.screens;
  if (Window = nil) or (Screens.count = 0) then
    Exit;
  Frame := Window.frame;
  // LCL counts from the top of the first screen, AppKit from its bottom.
  Height := NSScreen(Screens.objectAtIndex(0)).frame.size.height;
  Result.Left := Round(Frame.origin.x);
  Result.Top := Round(Height - Frame.origin.y - Frame.size.height);
  Result.Right := Result.Left + Round(Frame.size.width);
  Result.Bottom := Result.Top + Round(Frame.size.height);
end;
{$endif}

end.
