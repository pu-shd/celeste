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

  Each native button reads its action's Enabled and Checked when AppKit validates
  the toolbar, and runs the action through the Lazarus button's mouse handlers, so
  modifier keys and right-click menus work as on the Lazarus bar. }

{$mode objfpc}{$H+}
{$ifdef LCLCocoa}{$modeswitch objectivec1}{$endif}

interface

uses
  Classes, SysUtils, Controls, ComCtrls, ExtCtrls, Forms, ActnList
  {$ifdef LCLCocoa}, CocoaAll, cu_close_key{$endif};

type
  { Item kinds, as WindowToolbar.Kind numbers them. }
  TNativeItemKind = (nikAction, nikSpace, nikSearch, nikTimeStep, nikTimeUnit);

  TNativeItem = record
    Kind: TNativeItemKind;
    { Action name for nikAction. }
    Name: string;
    Caption: string;
    Hint: string;
    ImageIndex: Integer;
    Width: Integer;
  end;
  TNativeItems = array of TNativeItem;

{ Read Bar's visible controls in the bar's order as native items. The Toolbar
  Editor rebuilds the bar in its configured order, so the order of Bar.Controls
  is that order; positions are not used, as a bar in the hidden container is not
  laid out. A panel of clickable images, such as the magnitude panel, gives one
  action item per image, named after the image, with its icon index from
  ImageIcons (name=index), if given. Buttons with
  an action become actions, dividers and separators spaces, and the controls
  named SearchName, StepName and UnitName the SwiftUI controls. Returns False,
  and the items before it, at the first control the native toolbar cannot show. }
function ReadNativeItems(Bar: TToolBar; const SearchName, StepName, UnitName: string;
  out Items: TNativeItems; ImageIcons: TStrings = nil): Boolean;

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
    function ImageNamed(const Name: string): TImage;
    procedure Park;
    procedure Unpark;
    procedure Push(const Items: TNativeItems);
  public
    destructor Destroy; override;
    { Follow the Lazarus bar: take or give back the main bar, send changed items,
      give every chart window the toolbar, and show or hide it. }
    procedure Sync(Shown, ShowsLabels: Boolean);
    function ButtonNamed(const Name: string): TToolButton;
    { What the native buttons do, through the Lazarus button. }
    procedure Perform(const Name: string; Shift: TShiftState);
    procedure ShowMenu(const Name: string);
    { WindowToolbar.enabledState and onState bits of the action. }
    function State(const Name: string): Integer;
    { Whether the native toolbar holds the main bar. }
    property Active: Boolean read FActive;
    { The CDCWindowToolbar, for tests. }
    property Toolbar: NSObject read FToolbar;
    { Icon indexes of images in panels of clickable images, as name=index. }
    property ImageIcons: TStringList read FImageIcons;
  end;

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
  LCLType, Math {$ifdef LCLCocoa}, Graphics, ImgList, cu_chart_tabs{$endif};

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

function ReadNativeItems(Bar: TToolBar; const SearchName, StepName, UnitName: string;
  out Items: TNativeItems; ImageIcons: TStrings): Boolean;
var
  i, j: Integer;
  C, Child: TControl;
  Item: TNativeItem;
  Action: TCustomAction;

  procedure Add;
  begin
    SetLength(Items, Length(Items) + 1);
    Items[High(Items)] := Item;
  end;

begin
  Items := nil;
  Result := True;
  for i := 0 to Bar.ControlCount - 1 do
  begin
    C := Bar.Controls[i];
    // The editor's end marker keeps the bar's last divider in place.
    if (not C.Visible) or (C.Name = 'Divider_ToolBarMain_end') then
      Continue;
    Item := Default(TNativeItem);
    Item.ImageIndex := -1;
    if (C is TToolButton) and (TToolButton(C).Style in [tbsDivider, tbsSeparator]) then
      Item.Kind := nikSpace
    else if (C is TToolButton) and (TToolButton(C).Action is TCustomAction) then
    begin
      Action := TCustomAction(TToolButton(C).Action);
      Item.Kind := nikAction;
      Item.Name := Action.Name;
      Item.Caption := NativeLabel(Action.Caption);
      Item.Hint := GetShortHint(Action.Hint);
      if Item.Hint = '' then
        Item.Hint := Item.Caption;
      Item.ImageIndex := Action.ImageIndex;
    end
    else if (SearchName <> '') and (C.Name = SearchName) then
      Item.Kind := nikSearch
    else if (StepName <> '') and (C.Name = StepName) then
      Item.Kind := nikTimeStep
    else if (UnitName <> '') and (C.Name = UnitName) then
      Item.Kind := nikTimeUnit
    else if IsImagePanel(C) then
    begin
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
        Add;
      end;
      Continue;
    end
    else
      Exit(False);
    if Item.Kind in [nikSearch, nikTimeStep, nikTimeUnit] then
      Item.Width := C.Width;
    Add;
  end;
end;

function NativeItemsSignature(const Items: TNativeItems): string;
var
  i: Integer;
begin
  Result := '';
  for i := 0 to High(Items) do
    with Items[i] do
      Result := Result + IntToStr(Ord(Kind)) + #1 + Name + #1 + Caption + #1 + Hint + #1 +
        IntToStr(ImageIndex) + #1 + IntToStr(Width) + #2;
end;

{$ifdef LCLCocoa}
type
  TCelesteWindowToolbarActions = objcprotocol external name 'CDCWindowToolbarActions'
    (NSObjectProtocol)
    procedure perform_modifiers(Name: NSString; Modifiers: NSInteger);
      message 'perform:modifiers:';
    procedure showMenu(Name: NSString); message 'showMenu:';
    function state(Name: NSString): NSInteger; message 'state:';
  end;

  TCelesteWindowToolbar = objcclass external name 'CDCWindowToolbar' (NSObject)
    class function makeWithActions_controls(Actions: TCelesteWindowToolbarActions;
      Controls: NSObject): TCelesteWindowToolbar; message 'makeWithActions:controls:';
    procedure beginItems; message 'beginItems';
    procedure addAction_label_help_icon_png(Name, ALabel, Help: NSString;
      Icon: NSInteger; Png: NSData); message 'addAction:label:help:icon:png:';
    procedure addSpace; message 'addSpace';
    procedure addControl_label_help_width(Kind: NSInteger; ALabel, Help: NSString;
      Width: Double); message 'addControl:label:help:width:';
    procedure commitItems; message 'commitItems';
    procedure attach(Window: NSWindow); message 'attach:';
    procedure detachAll; message 'detachAll';
    procedure setShown(AValue: ObjCBOOL); message 'setShown:';
    procedure setShowsLabels(AValue: ObjCBOOL); message 'setShowsLabels:';
  end;
  TCelesteWindowToolbarClass = class of TCelesteWindowToolbar;

  TWindowToolbarTarget = objcclass(NSObject, TCelesteWindowToolbarActions)
  public
    Owner: TNativeMainToolbar;
    procedure perform_modifiers(Name: NSString; Modifiers: NSInteger);
      message 'perform:modifiers:';
    procedure showMenu(Name: NSString); message 'showMenu:';
    function state(Name: NSString): NSInteger; message 'state:';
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

procedure TNativeMainToolbar.Push(const Items: TNativeItems);
var
  Native: TCelesteWindowToolbar;
  i: Integer;
  Images: TCustomImageList;
begin
  Native := TCelesteWindowToolbar(FToolbar);
  Images := FBar.Images;
  Native.beginItems;
  for i := 0 to High(Items) do
    with Items[i] do
      case Kind of
        nikAction:
          Native.addAction_label_help_icon_png(Str(Name), Str(Caption), Str(Hint),
            ImageIndex, IconPNG(Images, ImageIndex));
        nikSpace:
          Native.addSpace;
        nikSearch:
          Native.addControl_label_help_width(Ord(Kind), Str(FSearchLabel),
            Str(FSearchLabel), Min(Width, SearchMaxWidth));
        nikTimeStep:
          Native.addControl_label_help_width(Ord(Kind), Str(FStepLabel),
            Str(FStepLabel), Width);
        nikTimeUnit:
          Native.addControl_label_help_width(Ord(Kind), Str(FUnitLabel),
            Str(FUnitLabel), Width);
      end;
  Native.commitItems;
end;

procedure TNativeMainToolbar.Sync(Shown, ShowsLabels: Boolean);
var
  Items: TNativeItems;
  Signature: string;
  Window: NSWindow;
  i: Integer;
begin
  if not ReadNativeItems(FBar, FSearchName, FStepName, FUnitName, Items, FImageIcons) then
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
      Result := 1;
    Exit;
  end;
  if not (Button.Action is TCustomAction) then
    Exit;
  Action := TCustomAction(Button.Action);
  if Action.Enabled then
    Result := Result or 1;
  if Action.Checked then
    Result := Result or 2;
end;
{$endif}

end.
