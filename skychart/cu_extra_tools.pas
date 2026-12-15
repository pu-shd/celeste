// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_extra_tools;

{ Customize Extra Tools (ExtraTools.swift): on macOS, Celeste calls its object
  bar and its left and right bars Extra Tools, and customizes them in a native
  sheet in the style of Customize Toolbar.

  The sheet offers what the Toolbar Editor offers: the actions with a hint, the
  controls Celeste registers with the editor, and a divider. Each item goes in one
  bar only, and not if the main toolbar has it. Done sends the bars back as
  Toolbar Editor lines (icon;name), which Celeste lays out and saves as the
  editor's OK does, so skychart.ini stays the one record of the layout. }

{$mode objfpc}{$H+}
{$ifdef LCLCocoa}{$modeswitch objectivec1}{$endif}

interface

uses
  Classes, SysUtils, Controls, ActnList
  {$ifdef LCLCocoa}, CocoaAll, ImgList{$endif};

type
  { Lines (icon;name) of the top, left and right Extra Tools bars. }
  TExtraToolsApplyEvent = procedure(Top, Left, Right: TStrings) of object;

{ The item name of a Toolbar Editor line (icon;name), or '' without one. }
function ExtraToolsLineName(const Line: string): string;

{ The Toolbar Editor line for Name: the line Lines has for it, which keeps its
  icon, else one from Icons (name=icon); '' if neither knows it. }
function ExtraToolsLine(const Name: string; Lines, Icons: TStrings): string;

{ Main bar lines as the macOS toolbar's default lays them out. It leaves out new
  chart, open, save and print, which the File menu and their shortcuts cover;
  advanced search, Now and Redo, which the Edit and Chart menus cover; and
  Cascade and Tile Vertically, which window tabs replace. A space sets the
  search field apart, and no two spaces meet or start or end the bar. }
procedure ThinMacMainBar(Lines: TStrings);

{$ifdef LCLCocoa}
type
  TExtraToolsCustomizer = class
  private
    FTools: NSObject;
    FTarget: NSObject;
    FIcons: TStringList;
    FLines: TStringList;
    FOnApply: TExtraToolsApplyEvent;
  public
    destructor Destroy; override;
    { What the sheet offers: the actions of Lists the Toolbar Editor offers, then
      Controls with their editor labels and icons, then a divider. }
    procedure SetCatalog(const Lists: array of TActionList; const Controls: array of TControl;
      const Labels: array of string; const Icons: array of Integer; const DividerLabel: string;
      Images: TCustomImageList);
    function HasCatalog: Boolean;
    { Show the sheet on Window with bar Bar (0 top, 1 left, 2 right) chosen.
      Bars and Defaults are the three bars' lines and default lines; MainBar the
      main toolbar's lines. }
    procedure Open(Window: NSWindow; Bar: Integer; const Titles: array of string;
      const Bars, Defaults: array of TStrings; MainBar: TStrings);
    { Done in the sheet, with each bar's item names. }
    procedure Apply(const Names: array of TStrings);
    property OnApply: TExtraToolsApplyEvent read FOnApply write FOnApply;
    { The CDCExtraTools, for tests. }
    property Tools: NSObject read FTools;
  end;

{ The customizer, or nil without the Swift object. }
function CreateExtraToolsCustomizer: TExtraToolsCustomizer;
{$endif}

implementation

uses
  Math {$ifdef LCLCocoa}, cu_window_toolbar{$endif};

const
  DividerName = 'Divider';
  DividerIcon = 100;
  MacOmittedMainItems: array[0..8] of string = ('FileNew1', 'FileOpen1', 'FileSaveAs1', 'Print1',
    'Search1', 'TimeReset', 'Redo', 'Cascade1', 'TileVertical1');
  { A space goes before this item in the macOS default bar. }
  MacSpacedMainItem = 'quicksearch';

function ExtraToolsLineName(const Line: string): string;
var
  p: Integer;
begin
  p := Pos(';', Line);
  if p > 0 then
    Result := Copy(Line, p + 1, MaxInt)
  else
    Result := '';
end;

function ExtraToolsLine(const Name: string; Lines, Icons: TStrings): string;
var
  i: Integer;
begin
  Result := '';
  if Name = '' then
    Exit;
  if Name = DividerName then
    Exit(IntToStr(DividerIcon) + ';' + DividerName);
  if Lines <> nil then
    for i := 0 to Lines.Count - 1 do
      if ExtraToolsLineName(Lines[i]) = Name then
        Exit(Lines[i]);
  if (Icons <> nil) and (Icons.IndexOfName(Name) >= 0) then
    Result := Icons.Values[Name] + ';' + Name;
end;

procedure ThinMacMainBar(Lines: TStrings);
var
  i, j: Integer;
  Name: string;
begin
  for i := Lines.Count - 1 downto 0 do
  begin
    Name := ExtraToolsLineName(Lines[i]);
    for j := Low(MacOmittedMainItems) to High(MacOmittedMainItems) do
      if Name = MacOmittedMainItems[j] then
      begin
        Lines.Delete(i);
        Break;
      end;
  end;
  for i := Lines.Count - 1 downto 1 do
    if (ExtraToolsLineName(Lines[i]) = MacSpacedMainItem) and
      (ExtraToolsLineName(Lines[i - 1]) <> DividerName) then
      Lines.Insert(i, IntToStr(DividerIcon) + ';' + DividerName);
  // One space between groups, and none first or last.
  for i := Lines.Count - 1 downto 1 do
    if (ExtraToolsLineName(Lines[i]) = DividerName) and
      (ExtraToolsLineName(Lines[i - 1]) = DividerName) then
      Lines.Delete(i);
  while (Lines.Count > 0) and (ExtraToolsLineName(Lines[0]) = DividerName) do
    Lines.Delete(0);
  while (Lines.Count > 0) and (ExtraToolsLineName(Lines[Lines.Count - 1]) = DividerName) do
    Lines.Delete(Lines.Count - 1);
end;

{$ifdef LCLCocoa}
type
  TCelesteExtraToolsActions = objcprotocol external name 'CDCExtraToolsActions'
    (NSObjectProtocol)
    procedure apply(Bars: NSArray); message 'apply:';
  end;

  TCelesteExtraTools = objcclass external name 'CDCExtraTools' (NSObject)
    class function makeWithActions(Actions: TCelesteExtraToolsActions): TCelesteExtraTools;
      message 'makeWithActions:';
    procedure beginCatalog; message 'beginCatalog';
    procedure addTool_label_help_icon_png(Name, ALabel, Help: NSString; Icon: NSInteger;
      Png: NSData); message 'addTool:label:help:icon:png:';
    procedure commitCatalog; message 'commitCatalog';
    function hasCatalog: ObjCBOOL; message 'hasCatalog';
    procedure setBar_title_names_defaults(Index: NSInteger; Title: NSString;
      Names, Defaults: NSArray); message 'setBar:title:names:defaults:';
    procedure setElsewhere(Names: NSArray); message 'setElsewhere:';
    procedure showIn_bar(Window: NSWindow; Bar: NSInteger); message 'showIn:bar:';
  end;
  TCelesteExtraToolsClass = class of TCelesteExtraTools;

  TExtraToolsTarget = objcclass(NSObject, TCelesteExtraToolsActions)
  public
    Owner: TExtraToolsCustomizer;
    procedure apply(Bars: NSArray); message 'apply:';
  end;

procedure TExtraToolsTarget.apply(Bars: NSArray);
var
  Lists: array[0..2] of TStringList;
  Names: NSArray;
  i, j: Integer;
begin
  if Owner = nil then
    Exit;
  for i := 0 to 2 do
    Lists[i] := TStringList.Create;
  try
    for i := 0 to Min(Integer(Bars.count), 3) - 1 do
    begin
      Names := NSArray(Bars.objectAtIndex(i));
      for j := 0 to Integer(Names.count) - 1 do
        Lists[i].Add(NSString(Names.objectAtIndex(j)).UTF8String);
    end;
    Owner.Apply([Lists[0], Lists[1], Lists[2]]);
  finally
    for i := 0 to 2 do
      Lists[i].Free;
  end;
end;

function NamesOf(Lines: TStrings): NSMutableArray;
var
  i: Integer;
  Name: string;
begin
  Result := NSMutableArray.array_;
  if Lines = nil then
    Exit;
  for i := 0 to Lines.Count - 1 do
  begin
    Name := ExtraToolsLineName(Lines[i]);
    if Name <> '' then
      Result.addObject(NativeStr(Name));
  end;
end;

function CreateExtraToolsCustomizer: TExtraToolsCustomizer;
var
  ToolsClass: TCelesteExtraToolsClass;
  Target: TExtraToolsTarget;
begin
  Result := nil;
  // Native tools reuse these units without linking the Swift object.
  ToolsClass := TCelesteExtraToolsClass(NSClassFromString(NativeStr('CDCExtraTools')));
  if ToolsClass = nil then
    Exit;
  Result := TExtraToolsCustomizer.Create;
  Result.FIcons := TStringList.Create;
  Result.FLines := TStringList.Create;
  Target := TExtraToolsTarget.alloc.init;
  Target.Owner := Result;
  Result.FTarget := Target;
  Result.FTools := ToolsClass.makeWithActions(TCelesteExtraToolsActions(Target));
  Result.FTools.retain;
end;

destructor TExtraToolsCustomizer.Destroy;
begin
  if FTarget <> nil then
  begin
    TExtraToolsTarget(FTarget).Owner := nil;
    FTarget.release;
  end;
  if FTools <> nil then
    FTools.release;
  FIcons.Free;
  FLines.Free;
  inherited Destroy;
end;

procedure TExtraToolsCustomizer.SetCatalog(const Lists: array of TActionList;
  const Controls: array of TControl; const Labels: array of string;
  const Icons: array of Integer; const DividerLabel: string; Images: TCustomImageList);
var
  Sheet: TCelesteExtraTools;
  Item: TNativeItem;
  i, j, Icon: Integer;
  Caption: string;
begin
  Sheet := TCelesteExtraTools(FTools);
  FIcons.Clear;
  Sheet.beginCatalog;
  for i := 0 to High(Lists) do
    if Lists[i] <> nil then
      for j := 0 to Lists[i].ActionCount - 1 do
        if (Lists[i].Actions[j] is TCustomAction) and
          ReadNativeAction(TCustomAction(Lists[i].Actions[j]), Item) and
          (FIcons.IndexOfName(Item.Name) < 0) then
        begin
          FIcons.Values[Item.Name] := IntToStr(Item.ImageIndex);
          Sheet.addTool_label_help_icon_png(NativeStr(Item.Name), NativeStr(Item.Caption),
            NativeStr(Item.Hint), Item.ImageIndex, NativeIconPNG(Images, Item.ImageIndex));
        end;
  for i := 0 to High(Controls) do
  begin
    if (Controls[i] = nil) or (i > High(Icons)) then
      Continue;
    Icon := Icons[i];
    Caption := Controls[i].Name;
    if i <= High(Labels) then
      Caption := Labels[i];
    FIcons.Values[Controls[i].Name] := IntToStr(Icon);
    Sheet.addTool_label_help_icon_png(NativeStr(Controls[i].Name), NativeStr(Caption),
      NativeStr(Caption), Icon, NativeIconPNG(Images, Icon));
  end;
  Sheet.addTool_label_help_icon_png(NativeStr(DividerName), NativeStr(DividerLabel),
    NativeStr(DividerLabel), DividerIcon, NativeIconPNG(Images, DividerIcon));
  Sheet.commitCatalog;
end;

function TExtraToolsCustomizer.HasCatalog: Boolean;
begin
  Result := TCelesteExtraTools(FTools).hasCatalog;
end;

procedure TExtraToolsCustomizer.Open(Window: NSWindow; Bar: Integer;
  const Titles: array of string; const Bars, Defaults: array of TStrings; MainBar: TStrings);
var
  Sheet: TCelesteExtraTools;
  i: Integer;
  Title: string;
begin
  if Window = nil then
    Exit;
  Sheet := TCelesteExtraTools(FTools);
  FLines.Clear;
  for i := 0 to 2 do
  begin
    Title := '';
    if i <= High(Titles) then
      Title := Titles[i];
    if (i <= High(Bars)) and (Bars[i] <> nil) then
      FLines.AddStrings(Bars[i]);
    if (i <= High(Bars)) and (i <= High(Defaults)) then
      Sheet.setBar_title_names_defaults(i, NativeStr(Title), NamesOf(Bars[i]),
        NamesOf(Defaults[i]));
  end;
  for i := 0 to High(Defaults) do
    if Defaults[i] <> nil then
      FLines.AddStrings(Defaults[i]);
  Sheet.setElsewhere(NamesOf(MainBar));
  Sheet.showIn_bar(Window, Bar);
end;

procedure TExtraToolsCustomizer.Apply(const Names: array of TStrings);
var
  Lines: array[0..2] of TStringList;
  i, j: Integer;
  Line: string;
begin
  for i := 0 to 2 do
    Lines[i] := TStringList.Create;
  try
    for i := 0 to Min(High(Names), 2) do
      for j := 0 to Names[i].Count - 1 do
      begin
        Line := ExtraToolsLine(Names[i][j], FLines, FIcons);
        if Line <> '' then
          Lines[i].Add(Line);
      end;
    if Assigned(FOnApply) then
      FOnApply(Lines[0], Lines[1], Lines[2]);
  finally
    for i := 0 to 2 do
      Lines[i].Free;
  end;
end;
{$endif}

end.
