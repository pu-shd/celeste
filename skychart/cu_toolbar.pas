// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_toolbar;

{$mode objfpc}{$H+}
{$ifdef LCLcocoa}
{$modeswitch objectivec1}
{$endif}

interface

uses
  {$ifdef LCLcocoa}CocoaAll, cu_sf_symbols, GraphType, ImgList, Themes,{$endif}
  Classes, ComCtrls, Controls, Types;

type
  TCelesteToolBar = class(TToolBar)
  public
    { Height that the buttons of a horizontal bar need when wrapped to AWidth. }
    function RowsHeight(AWidth: Integer): Integer;
    { Width that the buttons of a vertical bar need when wrapped to AHeight. }
    function ColumnsWidth(AHeight: Integer): Integer;
  {$ifdef LCLcocoa}
  private
    FToolTipOwner: NSObject;
    FToolTipUpdateQueued: Boolean;
    procedure QueueToolTipUpdate;
    procedure UpdateToolTips(Data: PtrInt);
  protected
    function ToolTipTextAt(const Position: TPoint): String;
    procedure AlignControls(AControl: TControl; var RemainingClientRect: TRect); override;
    procedure CreateWnd; override;
    procedure DestroyWnd; override;
  {$endif}
  end;

  {$ifdef LCLcocoa}
  { How a symbol toolbar button looks: its icon and the capsule behind it. }
  TSymbolButtonLook = record
    Icon: (sbiNormal, sbiSelected, sbiFaded);
    Background: TSymbolBackground;
  end;
  {$endif}

  { A toolbar button. On macOS 13 and later, when the toolbar's images are SF
    Symbols, it draws its states as SwiftUI draws toolbar toggle buttons: an icon
    that is on is white on an accent capsule, a disabled icon is faded, and in a
    window that is not key the accent turns grey and icons fade. Elsewhere it is a
    plain TToolButton. }
  TCelesteToolButton = class(TToolButton)
  {$ifdef LCLcocoa}
  private
    FHot, FPressed: Boolean;
    function WindowIsKey: Boolean;
    function IconBounds: TRect;
  protected
    function GetButtonDrawDetail: TThemedElementDetails; override;
    procedure MouseEnter; override;
    procedure MouseLeave; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure Paint; override;
  public
    { The button's look in its current state. }
    function Look: TSymbolButtonLook;
    { Whether the button draws symbol states: on Cocoa with symbol images. }
    function SymbolStyled: Boolean;
    procedure GetCurrentIcon(var ImageList: TCustomImageList; var TheIndex: Integer;
      var TheEffect: TGraphicsDrawEffect); override;
  {$endif}
  end;

{$ifdef LCLcocoa}
{ The look SwiftUI gives a toolbar toggle button in these states. }
function SymbolButtonLook(Down, Enabled, WindowIsKey, Hot, Pressed: Boolean): TSymbolButtonLook;
{$endif}

implementation

{$ifdef LCLcocoa}
uses Buttons, Forms, cu_mac_appearance;

type
  TToolbarToolTipOwner = objcclass(NSObject)
    Toolbar: TCelesteToolBar;
    function ToolTipAtPoint(View: NSView; Tag: NSToolTipTag; Location: NSPoint;
      Data: Pointer): NSString; message 'view:stringForToolTip:point:userData:';
    procedure KeyWindowChanged(Notification: NSNotification);
      message 'celesteKeyWindowChanged:';
  end;

procedure TToolbarToolTipOwner.KeyWindowChanged(Notification: NSNotification);
begin
  // Button states depend on whether the toolbar's window is key.
  if (Toolbar <> nil) and Toolbar.HandleAllocated and
    (Notification.object_ = NSView(Toolbar.Handle).window) then
    Toolbar.Invalidate;
end;

function IsToolTipButton(Control: TControl): Boolean;
begin
  Result := (Control is TSpeedButton) or ((Control is TToolButton) and
    not (TToolButton(Control).Style in [tbsDivider, tbsSeparator]));
end;

function TToolbarToolTipOwner.ToolTipAtPoint(View: NSView; Tag: NSToolTipTag;
  Location: NSPoint; Data: Pointer): NSString;
var
  Text: String;
begin
  Result := nil;
  if not View.isFlipped then
    Location.y := NSHeight(View.bounds) - Location.y;
  Text := Toolbar.ToolTipTextAt(Point(Trunc(Location.x), Trunc(Location.y)));
  if Text <> '' then
    Result := NSString.stringWithUTF8String(PChar(Text));
end;

function TCelesteToolBar.ToolTipTextAt(const Position: TPoint): String;
var
  Control: TControl;
begin
  Result := '';
  if not Application.ShowHint or not ShowHint or not PtInRect(ClientRect, Position) then Exit;
  Control := ControlAtPos(Position, [capfAllowDisabled, capfAllowWinControls, capfRecursive]);
  if IsToolTipButton(Control) then
    Result := GetShortHint(Control.Hint);
end;

procedure TCelesteToolBar.CreateWnd;
var
  Center: NSNotificationCenter;
begin
  inherited CreateWnd;
  if FToolTipOwner = nil then
  begin
    FToolTipOwner := TToolbarToolTipOwner.alloc.init;
    TToolbarToolTipOwner(FToolTipOwner).Toolbar := Self;
  end;
  Center := NSNotificationCenter.defaultCenter;
  Center.addObserver_selector_name_object(FToolTipOwner,
    objcselector('celesteKeyWindowChanged:'), NSWindowDidBecomeKeyNotification, nil);
  Center.addObserver_selector_name_object(FToolTipOwner,
    objcselector('celesteKeyWindowChanged:'), NSWindowDidResignKeyNotification, nil);
  QueueToolTipUpdate;
end;

procedure TCelesteToolBar.DestroyWnd;
begin
  Application.RemoveAsyncCalls(Self);
  FToolTipUpdateQueued := False;
  if HandleAllocated then
    NSView(Handle).removeAllToolTips;
  if FToolTipOwner <> nil then
    NSNotificationCenter.defaultCenter.removeObserver(FToolTipOwner);
  FToolTipOwner.release;
  FToolTipOwner := nil;
  inherited DestroyWnd;
end;

procedure TCelesteToolBar.AlignControls(AControl: TControl; var RemainingClientRect: TRect);
begin
  inherited AlignControls(AControl, RemainingClientRect);
  QueueToolTipUpdate;
end;

procedure TCelesteToolBar.QueueToolTipUpdate;
begin
  if HandleAllocated and not (csDestroying in ComponentState) and not FToolTipUpdateQueued then
  begin
    // Use the final button positions after Lazarus finishes aligning the toolbar.
    FToolTipUpdateQueued := True;
    Application.QueueAsyncCall(@UpdateToolTips, 0);
  end;
end;

procedure TCelesteToolBar.UpdateToolTips(Data: PtrInt);
var
  View: NSView;

  procedure RegisterButtons(ParentControl: TWinControl);
  var
    I: Integer;
    Control: TControl;
    Origin: TPoint;
    Area: NSRect;
  begin
    for I := 0 to ParentControl.ControlCount - 1 do
    begin
      Control := ParentControl.Controls[I];
      if not Control.Visible then Continue;
      if Control is TWinControl then
        RegisterButtons(TWinControl(Control))
      else if IsToolTipButton(Control) and (Control.Hint <> '') then
      begin
        // AppKit presents the button hint. Other controls use Lazarus hints.
        Control.ShowHint := False;
        Origin := Control.ClientToParent(Point(0, 0), Self);
        if not View.isFlipped then
          Origin.y := Trunc(NSHeight(View.bounds)) - Origin.y - Control.Height;
        Area := NSIntersectionRect(View.bounds,
          NSMakeRect(Origin.x, Origin.y, Control.Width, Control.Height));
        if not NSIsEmptyRect(Area) then
          View.addToolTipRect_owner_userData(Area, FToolTipOwner, nil);
      end;
    end;
  end;

begin
  FToolTipUpdateQueued := False;
  if not HandleAllocated then Exit;
  View := NSView(Handle);
  View.removeAllToolTips;
  if FToolTipOwner = nil then Exit;
  RegisterButtons(Self);
end;

function TCelesteToolButton.SymbolStyled: Boolean;
begin
  Result := (FToolBar <> nil) and (Style in [tbsButton, tbsCheck]) and
    (ImageIndex >= 0) and (SymbolStateImages(FToolBar.Images, ssSelected) <> nil);
end;

function TCelesteToolButton.WindowIsKey: Boolean;
var
  Window: NSWindow;
begin
  Result := True;
  if (FToolBar = nil) or not FToolBar.HandleAllocated then Exit;
  Window := NSView(FToolBar.Handle).window;
  Result := (Window = nil) or Window.isKeyWindow;
end;

function SymbolButtonLook(Down, Enabled, WindowIsKey, Hot, Pressed: Boolean): TSymbolButtonLook;
begin
  Result.Icon := sbiNormal;
  Result.Background := sbNone;
  if Down then
  begin
    if not Enabled then
    begin
      Result.Icon := sbiSelected;
      Result.Background := sbSelectedDisabled;
    end
    else if not WindowIsKey then
    begin
      Result.Icon := sbiFaded;
      Result.Background := sbSelectedInactive;
    end
    else
    begin
      Result.Icon := sbiSelected;
      Result.Background := sbSelected;
    end;
  end
  else if not Enabled or not WindowIsKey then
    Result.Icon := sbiFaded
  else if Hot and Pressed then
    Result.Background := sbPressed
  else if Hot then
    Result.Background := sbHover;
end;

function TCelesteToolButton.Look: TSymbolButtonLook;
begin
  Result := SymbolButtonLook(Down, Enabled, WindowIsKey, FHot, FPressed);
end;

procedure TCelesteToolButton.GetCurrentIcon(var ImageList: TCustomImageList;
  var TheIndex: Integer; var TheEffect: TGraphicsDrawEffect);
var
  States: TCustomImageList;
begin
  inherited GetCurrentIcon(ImageList, TheIndex, TheEffect);
  if (TheIndex < 0) or not SymbolStyled then Exit;
  // The capsule shows hover and press, so the icon itself does not change.
  TheEffect := gdeNormal;
  ImageList := FToolBar.Images;
  case Look.Icon of
    sbiSelected: States := SymbolStateImages(FToolBar.Images, ssSelected);
    sbiFaded: States := SymbolStateImages(FToolBar.Images, ssFaded);
  else
    States := nil;
  end;
  if States <> nil then
    ImageList := States;
end;

function TCelesteToolButton.GetButtonDrawDetail: TThemedElementDetails;
begin
  if SymbolStyled then
    // Paint draws the capsule; the theme's bevel would draw over it.
    Result := ThemeServices.GetElementDetails(ttbButtonNormal)
  else
    Result := inherited GetButtonDrawDetail;
end;

function TCelesteToolButton.IconBounds: TRect;
var
  Icon, CaptionSize: TSize;
  X, Y: Integer;
begin
  // Where TToolButton.Paint puts the icon.
  Icon := FToolBar.Images.SizeForPPI[FToolBar.ImagesWidth, Font.PixelsPerInch];
  CaptionSize := Size(0, 0);
  if FToolBar.ShowCaptions and ((FToolBar.List and ShowCaption) or not FToolBar.List) and
    (Caption <> '') then
  begin
    Canvas.Font := Font;
    CaptionSize := Canvas.TextExtent(Caption);
  end;
  if CaptionSize.cx = 0 then
  begin
    X := (ClientWidth - Icon.cx) div 2;
    Y := (ClientHeight - Icon.cy) div 2;
  end
  else if FToolBar.List then
  begin
    X := (ClientWidth - Icon.cx - CaptionSize.cx - FToolBar.Scale96ToFont(cHorIconTextDist)) div 2;
    Y := (ClientHeight - Icon.cy) div 2;
  end
  else
  begin
    X := (ClientWidth - Icon.cx) div 2;
    Y := (ClientHeight - Icon.cy - CaptionSize.cy - cVertIconTextDist) div 2;
  end;
  Result := Bounds(X, Y, Icon.cx, Icon.cy);
end;

procedure TCelesteToolButton.Paint;
const
  CapsuleGap = 4;
var
  Kind: TSymbolBackground;
  Icon, Capsule: TRect;
  W, H, CX, CY: Integer;
begin
  if SymbolStyled then
    Kind := Look.Background
  else
    Kind := sbNone;
  if Kind <> sbNone then
  begin
    Icon := IconBounds;
    // SwiftUI's capsule is about 1.55 by 1.35 times the icon box, with a gap of
    // a few points to the next button, and is always wider than tall.
    W := Round((Icon.Right - Icon.Left) * 1.55);
    H := Round((Icon.Bottom - Icon.Top) * 1.35);
    if W > ClientWidth - CapsuleGap then W := ClientWidth - CapsuleGap;
    if H > ClientHeight - CapsuleGap then H := ClientHeight - CapsuleGap;
    if H > Round(W / 1.15) then H := Round(W / 1.15);
    if (Caption <> '') and FToolBar.ShowCaptions and not FToolBar.List and
      (H > Icon.Bottom - Icon.Top + 4) then
      // Leave the caption under the icon clear.
      H := Icon.Bottom - Icon.Top + 4;
    CX := (Icon.Left + Icon.Right) div 2;
    CY := (Icon.Top + Icon.Bottom) div 2;
    Capsule := Bounds(CX - W div 2, CY - H div 2, W, H);
    DrawSymbolBackground(Canvas, Capsule, Kind, MacAppearanceIsDark);
  end;
  inherited Paint;
end;

procedure TCelesteToolButton.MouseEnter;
begin
  FHot := True;
  inherited MouseEnter;
  Invalidate;
end;

procedure TCelesteToolButton.MouseLeave;
begin
  FHot := False;
  inherited MouseLeave;
  Invalidate;
end;

procedure TCelesteToolButton.MouseDown(Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
begin
  if Button = mbLeft then
    FPressed := True;
  inherited MouseDown(Button, Shift, X, Y);
  Invalidate;
end;

procedure TCelesteToolButton.MouseUp(Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
begin
  if Button = mbLeft then
    FPressed := False;
  inherited MouseUp(Button, Shift, X, Y);
  Invalidate;
end;
{$endif}

function TCelesteToolBar.RowsHeight(AWidth: Integer): Integer;
var
  NewWidth: Integer;
begin
  WrapButtons(AWidth, NewWidth, Result, True);
end;

function TCelesteToolBar.ColumnsWidth(AHeight: Integer): Integer;
var
  NewHeight: Integer;
begin
  WrapButtons(AHeight, Result, NewHeight, True);
end;

initialization
  RegisterClasses([TCelesteToolBar, TCelesteToolButton]);

end.
