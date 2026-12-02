// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_toolbar;

{$mode objfpc}{$H+}
{$ifdef LCLcocoa}
{$modeswitch objectivec1}
{$endif}

interface

uses
  {$ifdef LCLcocoa}CocoaAll,{$endif}
  Classes, ComCtrls, Controls, Types;

type
  TCelesteToolBar = class(TToolBar)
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

implementation

{$ifdef LCLcocoa}
uses Buttons, Forms;

type
  TToolbarToolTipOwner = objcclass(NSObject)
    Toolbar: TCelesteToolBar;
    function ToolTipAtPoint(View: NSView; Tag: NSToolTipTag; Location: NSPoint;
      Data: Pointer): NSString; message 'view:stringForToolTip:point:userData:';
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
begin
  inherited CreateWnd;
  QueueToolTipUpdate;
end;

procedure TCelesteToolBar.DestroyWnd;
begin
  Application.RemoveAsyncCalls(Self);
  FToolTipUpdateQueued := False;
  if HandleAllocated then
    NSView(Handle).removeAllToolTips;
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
  if FToolTipOwner = nil then
  begin
    FToolTipOwner := TToolbarToolTipOwner.alloc.init;
    TToolbarToolTipOwner(FToolTipOwner).Toolbar := Self;
  end;
  RegisterButtons(Self);
end;
{$endif}

initialization
  RegisterClass(TCelesteToolBar);

end.
