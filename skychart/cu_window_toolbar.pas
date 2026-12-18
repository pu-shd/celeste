// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_window_toolbar;

{ The main bar as a native macOS window toolbar (WindowToolbar.swift).

  Celeste still lays out the main bar in its Lazarus toolbar, from the Toolbar
  Editor's configuration. ReadNativeItems reads that bar left to right, and every
  chart window gets an NSToolbar with the same items: action buttons, spaces for
  dividers, and the SwiftUI search box, time step and time unit. While it does,
  the Lazarus bar waits in a hidden container, so its buttons and actions stay as
  they are and its shown or hidden state is still saved. A bar with a control the
  native toolbar cannot show yet stays a Lazarus bar.

  Customize Toolbar offers the actions and controls of the Toolbar Editor that the
  native toolbar can show, with Celeste's default main bar as the default set. A
  customized toolbar comes back as Toolbar Editor lines (icon;name), which
  Celeste lays out and saves as the main bar.

  Each native button reads its action's Enabled and Checked when AppKit validates
  the toolbar, and runs the action through the Lazarus button's mouse handlers, so
  modifier keys and right-click menus work as on the Lazarus bar. }

{$mode objfpc}{$H+}
{$ifdef LCLCocoa}{$modeswitch objectivec1}{$endif}

interface

uses
  Classes, SysUtils, Controls, ComCtrls, ExtCtrls, Forms, ActnList
  {$ifdef LCLCocoa}, CocoaAll, ImgList, cu_close_key{$endif};

type
  { Item kinds, as WindowToolbar.Kind numbers them. }
  TNativeItemKind = (nikAction, nikSpace, nikSearch, nikTimeStep, nikTimeUnit);

  TNativeItem = record
    Kind: TNativeItemKind;
    { Action or image name for nikAction, control name for the controls. }
    Name: string;
    Caption: string;
    Hint: string;
    ImageIndex: Integer;
    Width: Integer;
    { For an image of a panel of clickable images: the panel's name and label. }
    Group: string;
    GroupLabel: string;
  end;
  TNativeItems = array of TNativeItem;

  { Lines (icon;name) of a customized main bar. }
  TNativeCustomizedEvent = procedure(Lines: TStrings) of object;

{ Read Bar's visible controls in the bar's order as native items. The Toolbar
  Editor rebuilds the bar in its configured order, so the order of Bar.Controls
  is that order; positions are not used, as a bar in the hidden container is not
  laid out. A panel of clickable images, such as the magnitude panel, gives one
  action item per image, named after the image, with its icon index from
  ImageIcons (name=index), if given, and the panel's name and label from
  PanelLabels (name=label) as its group. Buttons with
  an action become actions, dividers and separators spaces, and the controls
  named SearchName, StepName and UnitName the SwiftUI controls. Returns False,
  and the items before it, at the first control the native toolbar cannot show. }
function ReadNativeItems(Bar: TToolBar; const SearchName, StepName, UnitName: string;
  out Items: TNativeItems; ImageIcons: TStrings = nil; PanelLabels: TStrings = nil): Boolean;

{ Add Control's native items to Items, wherever the control is; False if the
  native toolbar cannot show it. }
function ReadNativeControl(C: TControl; const SearchName, StepName, UnitName: string;
  var Items: TNativeItems; ImageIcons: TStrings = nil; PanelLabels: TStrings = nil): Boolean;

{ An action as a native item, as the Toolbar Editor offers it; False for actions
  the editor leaves out (no hint), which are for Celeste's own use. }
function ReadNativeAction(Action: TCustomAction; out Item: TNativeItem): Boolean;

{ The Toolbar Editor line (icon;name) for Name, a native item's name or Divider,
  from Icons (name=icon); '' if Icons does not have it. }
function NativeConfigLine(const Name: string; Icons: TStrings): string;

{ Whether Control is a panel of clickable images, and nothing else. }
function IsImagePanel(Control: TControl): Boolean;

{ A menu caption as a toolbar label: no accelerator marks and no ellipsis. }
function NativeLabel(const Caption: string): string;

{ Shift state for raw NSEvent modifier flags. }
function ShiftFromModifiers(Flags: PtrUInt): TShiftState;

{ The items as one string, to tell whether they changed. }
function NativeItemsSignature(const Items: TNativeItems): string;

{$ifdef LCLCocoa}
type
  TNativeMainToolbar = class
  private
    FBar: TToolBar;
    FPanel: TControl;
    FHome: TWinControl;
    FParking: TWinControl;
    FHomeAlign: TAlign;
    FSearchName, FStepName, FUnitName: string;
    FSearchLabel, FStepLabel, FUnitLabel: string;
    FToolbar: NSObject;
    FTarget: NSObject;
    FIsChart: TIsChartForm;
    FActive: Boolean;
    FSignature: string;
    FImageIcons: TStringList;
    FPanelLabels: TStringList;
    { Toolbar Editor icons of every item Customize Toolbar offers (name=icon). }
    FConfigIcons: TStringList;
    { Actions Customize Toolbar offers, to show their state there. }
    FCatalogActions: TList;
    FOnCustomized: TNativeCustomizedEvent;
    function ImageNamed(const Name: string): TImage;
    function CatalogAction(const Name: string): TCustomAction;
    procedure AddPushItem(const Item: TNativeItem);
    procedure Park;
    procedure Unpark;
    procedure Push(const Items: TNativeItems);
  public
    destructor Destroy; override;
    { What Customize Toolbar offers: the actions of Lists the Toolbar Editor offers,
      and Controls, with their Toolbar Editor icons in Icons, that the native
      toolbar can show. Defaults are the default set, as Toolbar Editor lines. }
    procedure SetCatalog(const Lists: array of TActionList; const Controls: array of TControl;
      const Icons: array of Integer; Defaults: TStrings);
    { Open Customize Toolbar for the front chart window. }
    procedure Customize;
    function CanCustomize: Boolean;
    { The user customized the toolbar; Names come from WindowToolbar. }
    procedure Customized(Names: TStrings);
    { Follow the Lazarus bar: take or give back the main bar, send changed items,
      give every chart window the toolbar, and show or hide it. }
    procedure Sync(Shown, ShowsLabels: Boolean);
    function ButtonNamed(const Name: string): TToolButton;
    { What the native buttons do, through the Lazarus button. }
    procedure Perform(const Name: string; Shift: TShiftState);
    procedure ShowMenu(const Name: string);
    { WindowToolbar.enabledState and onState bits of the action. }
    function State(const Name: string): Integer;
    { Put the cursor in Window's search field; False when it shows none. }
    function FocusSearch(Window: NSWindow): Boolean;
    { Whether the native toolbar holds the main bar. }
    property Active: Boolean read FActive;
    { The CDCWindowToolbar, for tests. }
    property Toolbar: NSObject read FToolbar;
    { Icon indexes of images in panels of clickable images, as name=index. }
    property ImageIcons: TStringList read FImageIcons;
    { Labels of panels of clickable images, as name=label. }
    property PanelLabels: TStringList read FPanelLabels;
    { Called with the main bar's new Toolbar Editor lines after a customization. }
    property OnCustomized: TNativeCustomizedEvent read FOnCustomized write FOnCustomized;
  end;

{ Images' image Index as PNG, at twice the list's size for Retina screens, or nil. }
function NativeIconPNG(Images: TCustomImageList; Index: Integer): NSData;

{ NSString for S. }
function NativeStr(const S: string): NSString;

{ The native main bar for Bar, which sits in Panel. Panel waits in Parking while
  the native toolbar is active. The SwiftUI controls are the hosts named
  SearchName, StepName and UnitName on the bar, and Controls is their model
  (TSwiftToolbarControls.Model), or nil. IsChart picks the chart windows. Returns
  nil without the Swift object. }
function CreateNativeMainToolbar(Bar: TToolBar; Panel: TControl; Parking: TWinControl;
  Controls: NSObject; const SearchName, StepName, UnitName, SearchLabel, StepLabel,
  UnitLabel: string; IsChart: TIsChartForm): TNativeMainToolbar;
{$endif}

implementation

uses
  LCLType, Math {$ifdef LCLCocoa}, Graphics, cu_chart_tabs{$endif};

const
  { Widest the SwiftUI controls get in the native toolbar, in points. }
  SearchMaxWidth = 220;

function NativeLabel(const Caption: string): string;
var
  i: Integer;
begin
  Result := '';
  i := 1;
  while i <= Length(Caption) do
  begin
    if Caption[i] = '&' then
    begin
      // "&&" is a literal ampersand.
      if (i < Length(Caption)) and (Caption[i + 1] = '&') then
      begin
        Result := Result + '&';
        Inc(i);
      end;
    end
    else
      Result := Result + Caption[i];
    Inc(i);
  end;
  Result := Trim(Result);
  if (Length(Result) >= 3) and (Copy(Result, Length(Result) - 2, 3) = '...') then
    SetLength(Result, Length(Result) - 3)
  else if (Length(Result) >= 3) and (Copy(Result, Length(Result) - 2, 3) = #$E2#$80#$A6) then
    SetLength(Result, Length(Result) - 3);
  Result := Trim(Result);
end;

function ShiftFromModifiers(Flags: PtrUInt): TShiftState;
begin
  Result := [];
  // NSEventModifierFlagShift, Control, Option and Command.
  if Flags and (1 shl 17) <> 0 then Include(Result, ssShift);
  if Flags and (1 shl 18) <> 0 then Include(Result, ssCtrl);
  if Flags and (1 shl 19) <> 0 then Include(Result, ssAlt);
  if Flags and (1 shl 20) <> 0 then Include(Result, ssMeta);
end;

function IsImagePanel(Control: TControl): Boolean;
var
  i, Images: Integer;
  Child: TControl;
begin
  Result := False;
  if not (Control is TCustomPanel) then
    Exit;
  Images := 0;
  for i := 0 to TWinControl(Control).ControlCount - 1 do
  begin
    Child := TWinControl(Control).Controls[i];
    if not Child.Visible then
      Continue;
    if not ((Child is TImage) and Assigned(TImage(Child).OnClick)) then
      Exit;
    Inc(Images);
  end;
  Result := Images > 0;
end;

function ReadNativeAction(Action: TCustomAction; out Item: TNativeItem): Boolean;
begin
  Item := Default(TNativeItem);
  Item.ImageIndex := -1;
  // The Toolbar Editor's rule: actions without a hint are for internal use, but
  // Track has none and is offered.
  Result := (Action <> nil) and ((Action.Hint <> '') or (Action.Name = 'Track'));
  if Action = nil then
    Exit;
  Item.Kind := nikAction;
  Item.Name := Action.Name;
  Item.Caption := NativeLabel(Action.Caption);
  Item.Hint := GetShortHint(Action.Hint);
  if Item.Hint = '' then
    Item.Hint := Item.Caption;
  Item.ImageIndex := Action.ImageIndex;
end;

procedure AddItem(var Items: TNativeItems; const Item: TNativeItem);
begin
  SetLength(Items, Length(Items) + 1);
  Items[High(Items)] := Item;
end;

function ReadNativeControl(C: TControl; const SearchName, StepName, UnitName: string;
  var Items: TNativeItems; ImageIcons: TStrings; PanelLabels: TStrings): Boolean;
var
  j: Integer;
  Child: TControl;
  Item: TNativeItem;
  GroupLabel: string;
begin
  Result := True;
  Item := Default(TNativeItem);
  Item.ImageIndex := -1;
  if (C is TToolButton) and (TToolButton(C).Style in [tbsDivider, tbsSeparator]) then
    Item.Kind := nikSpace
  else if (C is TToolButton) and (TToolButton(C).Action is TCustomAction) then
    ReadNativeAction(TCustomAction(TToolButton(C).Action), Item)
  else if (SearchName <> '') and (C.Name = SearchName) then
    Item.Kind := nikSearch
  else if (StepName <> '') and (C.Name = StepName) then
    Item.Kind := nikTimeStep
  else if (UnitName <> '') and (C.Name = UnitName) then
    Item.Kind := nikTimeUnit
  else if IsImagePanel(C) then
  begin
    GroupLabel := '';
    if PanelLabels <> nil then
      GroupLabel := PanelLabels.Values[C.Name];
    if GroupLabel = '' then
      GroupLabel := GetShortHint(C.Hint);
    if GroupLabel = '' then
      GroupLabel := C.Name;
    for j := 0 to TWinControl(C).ControlCount - 1 do
    begin
      Child := TWinControl(C).Controls[j];
      if not Child.Visible then
        Continue;
      Item := Default(TNativeItem);
      Item.Kind := nikAction;
      Item.Name := Child.Name;
      Item.Caption := GetShortHint(Child.Hint);
      Item.Hint := Item.Caption;
      Item.ImageIndex := -1;
      if ImageIcons <> nil then
        Item.ImageIndex := StrToIntDef(ImageIcons.Values[Child.Name], -1);
      Item.Group := C.Name;
      Item.GroupLabel := GroupLabel;
      AddItem(Items, Item);
    end;
    Exit;
  end
  else
    Exit(False);
  if Item.Kind in [nikSearch, nikTimeStep, nikTimeUnit] then
  begin
    Item.Name := C.Name;
    Item.Width := C.Width;
  end;
  AddItem(Items, Item);
end;

function ReadNativeItems(Bar: TToolBar; const SearchName, StepName, UnitName: string;
  out Items: TNativeItems; ImageIcons: TStrings; PanelLabels: TStrings): Boolean;
var
  i: Integer;
  C: TControl;
begin
  Items := nil;
  Result := True;
  for i := 0 to Bar.ControlCount - 1 do
  begin
    C := Bar.Controls[i];
    // The editor's end marker keeps the bar's last divider in place.
    if (not C.Visible) or (C.Name = 'Divider_ToolBarMain_end') then
      Continue;
    if not ReadNativeControl(C, SearchName, StepName, UnitName, Items, ImageIcons,
      PanelLabels) then
      Exit(False);
  end;
end;

function NativeConfigLine(const Name: string; Icons: TStrings): string;
begin
  Result := '';
  if Name = 'Divider' then
    Result := '100;Divider'
  else if (Name <> '') and (Icons <> nil) and (Icons.IndexOfName(Name) >= 0) then
    Result := Icons.Values[Name] + ';' + Name;
end;

function NativeItemsSignature(const Items: TNativeItems): string;
var
  i: Integer;
begin
  Result := '';
  for i := 0 to High(Items) do
    with Items[i] do
      Result := Result + IntToStr(Ord(Kind)) + #1 + Name + #1 + Caption + #1 + Hint + #1 +
        IntToStr(ImageIndex) + #1 + IntToStr(Width) + #1 + Group + #1 + GroupLabel + #2;
end;

{$ifdef LCLCocoa}
type
  TCelesteWindowToolbarActions = objcprotocol external name 'CDCWindowToolbarActions'
    (NSObjectProtocol)
    procedure perform_modifiers(Name: NSString; Modifiers: NSInteger);
      message 'perform:modifiers:';
    procedure showMenu(Name: NSString); message 'showMenu:';
    function state(Name: NSString): NSInteger; message 'state:';
    procedure customized(Names: NSArray); message 'customized:';
  end;

  TCelesteWindowToolbar = objcclass external name 'CDCWindowToolbar' (NSObject)
    class function makeWithActions_controls(Actions: TCelesteWindowToolbarActions;
      Controls: NSObject): TCelesteWindowToolbar; message 'makeWithActions:controls:';
    procedure beginItems; message 'beginItems';
    procedure addAction_label_help_icon_png(Name, ALabel, Help: NSString;
      Icon: NSInteger; Png: NSData); message 'addAction:label:help:icon:png:';
    procedure addSpace; message 'addSpace';
    procedure addGroupedAction_label_help_icon_png_group_groupLabel(Name, ALabel,
      Help: NSString; Icon: NSInteger; Png: NSData; Group, GroupLabel: NSString);
      message 'addGroupedAction:label:help:icon:png:group:groupLabel:';
    procedure addControl_name_label_help_width(Kind: NSInteger; Name, ALabel, Help: NSString;
      Width: Double); message 'addControl:name:label:help:width:';
    procedure commitItems; message 'commitItems';
    procedure beginCatalog; message 'beginCatalog';
    procedure commitCatalog; message 'commitCatalog';
    procedure setDefaultNames(Names: NSArray); message 'setDefaultNames:';
    procedure customize; message 'customize';
    function canCustomize: ObjCBOOL; message 'canCustomize';
    procedure attach(Window: NSWindow); message 'attach:';
    procedure detachAll; message 'detachAll';
    procedure setShown(AValue: ObjCBOOL); message 'setShown:';
    procedure setShowsLabels(AValue: ObjCBOOL); message 'setShowsLabels:';
    function focusSearchIn(Window: NSWindow): ObjCBOOL; message 'focusSearchIn:';
  end;
  TCelesteWindowToolbarClass = class of TCelesteWindowToolbar;

  TWindowToolbarTarget = objcclass(NSObject, TCelesteWindowToolbarActions)
  public
    Owner: TNativeMainToolbar;
    procedure perform_modifiers(Name: NSString; Modifiers: NSInteger);
      message 'perform:modifiers:';
    procedure showMenu(Name: NSString); message 'showMenu:';
    function state(Name: NSString): NSInteger; message 'state:';
    procedure customized(Names: NSArray); message 'customized:';
  end;

function Str(const S: string): NSString;
begin
  Result := NSString.stringWithUTF8String(PChar(S));
end;

procedure TWindowToolbarTarget.perform_modifiers(Name: NSString; Modifiers: NSInteger);
begin
  if Owner <> nil then
    Owner.Perform(Name.UTF8String, ShiftFromModifiers(PtrUInt(Modifiers)));
end;

procedure TWindowToolbarTarget.showMenu(Name: NSString);
begin
  if Owner <> nil then
    Owner.ShowMenu(Name.UTF8String);
end;

function TWindowToolbarTarget.state(Name: NSString): NSInteger;
begin
  Result := 0;
  if Owner <> nil then
    Result := Owner.State(Name.UTF8String);
end;

procedure TWindowToolbarTarget.customized(Names: NSArray);
var
  List: TStringList;
  i: Integer;
begin
  if Owner = nil then
    Exit;
  List := TStringList.Create;
  try
    for i := 0 to Integer(Names.count) - 1 do
      List.Add(NSString(Names.objectAtIndex(i)).UTF8String);
    Owner.Customized(List);
  finally
    List.Free;
  end;
end;

{ The bar's image as PNG, at twice the bar's size for Retina screens, or nil. }
function IconPNG(Images: TCustomImageList; Index: Integer): NSData;
var
  Bitmap: TBitmap;
  Png: TPortableNetworkGraphic;
  Stream: TMemoryStream;
begin
  Result := nil;
  if (Images = nil) or (Index < 0) or (Index >= Images.Count) then
    Exit;
  Bitmap := TBitmap.Create;
  Png := TPortableNetworkGraphic.Create;
  Stream := TMemoryStream.Create;
  try
    Images.Resolution[Images.Width * 2].GetBitmap(Index, Bitmap);
    Png.Assign(Bitmap);
    Png.SaveToStream(Stream);
    if Stream.Size > 0 then
      Result := NSData.dataWithBytes_length(Stream.Memory, Stream.Size);
  finally
    Stream.Free;
    Png.Free;
    Bitmap.Free;
  end;
end;

function NativeStr(const S: string): NSString;
begin
  Result := Str(S);
end;

function NativeIconPNG(Images: TCustomImageList; Index: Integer): NSData;
begin
  Result := IconPNG(Images, Index);
end;

function CreateNativeMainToolbar(Bar: TToolBar; Panel: TControl; Parking: TWinControl;
  Controls: NSObject; const SearchName, StepName, UnitName, SearchLabel, StepLabel,
  UnitLabel: string; IsChart: TIsChartForm): TNativeMainToolbar;
var
  ToolbarClass: TCelesteWindowToolbarClass;
  Target: TWindowToolbarTarget;
begin
  Result := nil;
  // Native tools reuse these units without linking the Swift object.
  ToolbarClass := TCelesteWindowToolbarClass(NSClassFromString(Str('CDCWindowToolbar')));
  if (ToolbarClass = nil) or (Bar = nil) or (Panel = nil) or (Parking = nil) then
    Exit;
  Result := TNativeMainToolbar.Create;
  Result.FImageIcons := TStringList.Create;
  Result.FPanelLabels := TStringList.Create;
  Result.FConfigIcons := TStringList.Create;
  Result.FCatalogActions := TList.Create;
  Result.FBar := Bar;
  Result.FPanel := Panel;
  Result.FHome := Panel.Parent;
  Result.FParking := Parking;
  Result.FSearchName := SearchName;
  Result.FStepName := StepName;
  Result.FUnitName := UnitName;
  Result.FSearchLabel := SearchLabel;
  Result.FStepLabel := StepLabel;
  Result.FUnitLabel := UnitLabel;
  Result.FIsChart := IsChart;
  Target := TWindowToolbarTarget.alloc.init;
  Target.Owner := Result;
  Result.FTarget := Target;
  Result.FToolbar := ToolbarClass.makeWithActions_controls(
    TCelesteWindowToolbarActions(Target), Controls);
  Result.FToolbar.retain;
end;

destructor TNativeMainToolbar.Destroy;
begin
  if FToolbar <> nil then
    TCelesteWindowToolbar(FToolbar).detachAll;
  if FActive then
    Unpark;
  if FTarget <> nil then
    TWindowToolbarTarget(FTarget).Owner := nil;
  if FToolbar <> nil then
    FToolbar.release;
  if FTarget <> nil then
    FTarget.release;
  FImageIcons.Free;
  FPanelLabels.Free;
  FConfigIcons.Free;
  FCatalogActions.Free;
  inherited Destroy;
end;

procedure TNativeMainToolbar.Park;
begin
  FHomeAlign := FPanel.Align;
  FPanel.Align := alNone;
  FPanel.Parent := FParking;
  // One row, wide enough for every item, so the items keep their order.
  FPanel.SetBounds(0, 0, 10000, FPanel.Height);
  FActive := True;
end;

procedure TNativeMainToolbar.Unpark;
begin
  TCelesteWindowToolbar(FToolbar).detachAll;
  FSignature := '';
  FActive := False;
  if FHome = nil then
    Exit;
  FPanel.Parent := FHome;
  FPanel.Width := FHome.ClientWidth;
  // Above the object bar, as in the form.
  FPanel.Top := 0;
  FPanel.Align := FHomeAlign;
end;

procedure TNativeMainToolbar.AddPushItem(const Item: TNativeItem);
var
  Native: TCelesteWindowToolbar;
  Png: NSData;
begin
  Native := TCelesteWindowToolbar(FToolbar);
  with Item do
    case Kind of
      nikAction:
        begin
          Png := IconPNG(FBar.Images, ImageIndex);
          if Group <> '' then
            Native.addGroupedAction_label_help_icon_png_group_groupLabel(Str(Name),
              Str(Caption), Str(Hint), ImageIndex, Png, Str(Group), Str(GroupLabel))
          else
            Native.addAction_label_help_icon_png(Str(Name), Str(Caption), Str(Hint),
              ImageIndex, Png);
        end;
      nikSpace:
        Native.addSpace;
      nikSearch:
        Native.addControl_name_label_help_width(Ord(Kind), Str(Name), Str(FSearchLabel),
          Str(FSearchLabel), Min(Max(Width, 90), SearchMaxWidth));
      nikTimeStep:
        Native.addControl_name_label_help_width(Ord(Kind), Str(Name), Str(FStepLabel),
          Str(FStepLabel), Width);
      nikTimeUnit:
        Native.addControl_name_label_help_width(Ord(Kind), Str(Name), Str(FUnitLabel),
          Str(FUnitLabel), Width);
    end;
end;

procedure TNativeMainToolbar.Push(const Items: TNativeItems);
var
  i: Integer;
begin
  TCelesteWindowToolbar(FToolbar).beginItems;
  for i := 0 to High(Items) do
    AddPushItem(Items[i]);
  TCelesteWindowToolbar(FToolbar).commitItems;
end;

procedure TNativeMainToolbar.SetCatalog(const Lists: array of TActionList;
  const Controls: array of TControl; const Icons: array of Integer; Defaults: TStrings);
var
  Native: TCelesteWindowToolbar;
  Items: TNativeItems;
  Item: TNativeItem;
  Names: NSMutableArray;
  i, j, p: Integer;
  Line: string;
begin
  Native := TCelesteWindowToolbar(FToolbar);
  FConfigIcons.Clear;
  FCatalogActions.Clear;
  Native.beginCatalog;
  for i := 0 to High(Lists) do
    if Lists[i] <> nil then
      for j := 0 to Lists[i].ActionCount - 1 do
        if (Lists[i].Actions[j] is TCustomAction) and
          ReadNativeAction(TCustomAction(Lists[i].Actions[j]), Item) and
          (FConfigIcons.IndexOfName(Item.Name) < 0) then
        begin
          FConfigIcons.Values[Item.Name] := IntToStr(Item.ImageIndex);
          FCatalogActions.Add(Lists[i].Actions[j]);
          AddPushItem(Item);
        end;
  for i := 0 to High(Controls) do
  begin
    Items := nil;
    if (Controls[i] = nil) or not ReadNativeControl(Controls[i], FSearchName, FStepName,
      FUnitName, Items, FImageIcons, FPanelLabels) then
      Continue;
    if i <= High(Icons) then
      FConfigIcons.Values[Controls[i].Name] := IntToStr(Icons[i]);
    for j := 0 to High(Items) do
      AddPushItem(Items[j]);
  end;
  Native.commitCatalog;
  Names := NSMutableArray.array_;
  if Defaults <> nil then
    for i := 0 to Defaults.Count - 1 do
    begin
      Line := Defaults[i];
      p := Pos(';', Line);
      if p > 0 then
        Names.addObject(Str(Copy(Line, p + 1, MaxInt)));
    end;
  Native.setDefaultNames(Names);
end;

procedure TNativeMainToolbar.Customize;
begin
  TCelesteWindowToolbar(FToolbar).customize;
end;

function TNativeMainToolbar.CanCustomize: Boolean;
begin
  Result := FActive and TCelesteWindowToolbar(FToolbar).canCustomize;
end;

procedure TNativeMainToolbar.Customized(Names: TStrings);
var
  Lines: TStringList;
  i: Integer;
  Line: string;
begin
  // The next Sync sends the Lazarus bar again, even if it did not change, so the
  // toolbars show what Celeste laid out from the lines.
  FSignature := '';
  Lines := TStringList.Create;
  try
    for i := 0 to Names.Count - 1 do
    begin
      Line := NativeConfigLine(Names[i], FConfigIcons);
      if Line <> '' then
        Lines.Add(Line);
    end;
    if Assigned(FOnCustomized) then
      FOnCustomized(Lines);
  finally
    Lines.Free;
  end;
end;

procedure TNativeMainToolbar.Sync(Shown, ShowsLabels: Boolean);
var
  Items: TNativeItems;
  Signature: string;
  Window: NSWindow;
  i: Integer;
begin
  if not ReadNativeItems(FBar, FSearchName, FStepName, FUnitName, Items, FImageIcons,
    FPanelLabels) then
  begin
    if FActive then
      Unpark;
    Exit;
  end;
  if not FActive then
    Park;
  Signature := NativeItemsSignature(Items);
  if Signature <> FSignature then
  begin
    Push(Items);
    FSignature := Signature;
  end;
  for i := 0 to Screen.CustomFormCount - 1 do
    if Assigned(FIsChart) and FIsChart(Screen.CustomForms[i]) then
    begin
      Window := FormWindow(Screen.CustomForms[i]);
      if Window <> nil then
        TCelesteWindowToolbar(FToolbar).attach(Window);
    end;
  TCelesteWindowToolbar(FToolbar).setShown(ObjCBOOL(Shown));
  TCelesteWindowToolbar(FToolbar).setShowsLabels(ObjCBOOL(ShowsLabels));
end;

function TNativeMainToolbar.ButtonNamed(const Name: string): TToolButton;
var
  i: Integer;
begin
  Result := nil;
  for i := 0 to FBar.ButtonCount - 1 do
    if (FBar.Buttons[i].Action <> nil) and (FBar.Buttons[i].Action.Name = Name) then
      Exit(FBar.Buttons[i]);
end;

function TNativeMainToolbar.CatalogAction(const Name: string): TCustomAction;
var
  i: Integer;
begin
  Result := nil;
  for i := 0 to FCatalogActions.Count - 1 do
    if TCustomAction(FCatalogActions[i]).Name = Name then
      Exit(TCustomAction(FCatalogActions[i]));
end;

function TNativeMainToolbar.ImageNamed(const Name: string): TImage;
var
  i, j: Integer;
  Panel: TWinControl;
begin
  Result := nil;
  for i := 0 to FBar.ControlCount - 1 do
    if IsImagePanel(FBar.Controls[i]) then
    begin
      Panel := TWinControl(FBar.Controls[i]);
      for j := 0 to Panel.ControlCount - 1 do
        if Panel.Controls[j].Name = Name then
          Exit(TImage(Panel.Controls[j]));
    end;
end;

procedure TNativeMainToolbar.Perform(const Name: string; Shift: TShiftState);
var
  Button: TToolButton;
  Image: TImage;
begin
  Button := ButtonNamed(Name);
  if Button = nil then
  begin
    // An image in a panel of clickable images, such as More stars.
    Image := ImageNamed(Name);
    if (Image <> nil) and Image.Enabled then
      Image.OnClick(Image);
    Exit;
  end;
  if (Button = nil) or not (Button.Action is TCustomAction) or
    not TCustomAction(Button.Action).Enabled then
    Exit;
  // As a click on the Lazarus button: its mouse handlers see the modifier keys.
  if Assigned(Button.OnMouseDown) then
    Button.OnMouseDown(Button, mbLeft, Shift, 0, 0);
  Button.Action.Execute;
  if Assigned(Button.OnMouseUp) then
    Button.OnMouseUp(Button, mbLeft, Shift, 0, 0);
end;

procedure TNativeMainToolbar.ShowMenu(const Name: string);
var
  Button: TToolButton;
  Origin: TPoint;
begin
  Button := ButtonNamed(Name);
  if (Button = nil) or not Assigned(Button.OnMouseUp) then
    Exit;
  // The handler opens its menu at the button point it gets; give it the pointer.
  Origin := Button.ClientToScreen(Point(0, 0));
  Button.OnMouseUp(Button, mbRight, [], Mouse.CursorPos.X - Origin.X,
    Mouse.CursorPos.Y - Origin.Y);
end;

function TNativeMainToolbar.FocusSearch(Window: NSWindow): Boolean;
begin
  Result := (Window <> nil) and TCelesteWindowToolbar(FToolbar).focusSearchIn(Window);
end;

function TNativeMainToolbar.State(const Name: string): Integer;
var
  Button: TToolButton;
  Action: TCustomAction;
begin
  Result := 0;
  Button := ButtonNamed(Name);
  if Button = nil then
  begin
    if (ImageNamed(Name) <> nil) and ImageNamed(Name).Enabled then
      Exit(1);
    // An item just added in Customize Toolbar, before Celeste lays out the bar.
    Action := CatalogAction(Name);
  end
  else if Button.Action is TCustomAction then
    Action := TCustomAction(Button.Action)
  else
    Action := nil;
  if Action = nil then
    Exit;
  if Action.Enabled then
    Result := Result or 1;
  if Action.Checked then
    Result := Result or 2;
end;
{$endif}

end.
