// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_dialog_buttons;

{ On macOS the Help menu is the way to reach the manual, so windows do not
  repeat it with a Help button beside OK, Apply and Cancel. Each form is
  checked when it becomes visible, which covers every window opened from a
  menu without editing the upstream form files. A Help button inside a frame
  is part of a settings page's content rather than the window's button row,
  so it stays. }

{$mode objfpc}{$H+}

interface

uses Classes, Controls, Forms, StdCtrls;

function IsHelpCaption(const Caption: string): Boolean;
{ Hides the window-level Help buttons under Control; returns how many. }
function HideHelpButtons(Control: TWinControl): Integer;
procedure InstallHelpButtonHider;
procedure RemoveHelpButtonHider;

implementation

uses SysUtils, u_translation;

type
  THelpButtonHider = class
    procedure FormVisibleChanged(Sender: TObject; Form: TCustomForm);
  end;

var
  Hider: THelpButtonHider = nil;

function IsHelpCaption(const Caption: string): Boolean;
var Plain: string;
begin
  Plain := Trim(StringReplace(Caption, '&', '', [rfReplaceAll]));
  Result := SameText(Plain, 'Help') or
    SameText(Plain, Trim(StringReplace(rsHelp, '&', '', [rfReplaceAll])));
end;

function HideHelpButtons(Control: TWinControl): Integer;
var Index: Integer; Child: TControl;
begin
  Result := 0;
  for Index := 0 to Control.ControlCount - 1 do begin
    Child := Control.Controls[Index];
    if (Child is TCustomButton) and Child.Visible and IsHelpCaption(Child.Caption) and
      not (Child.Owner is TCustomFrame) then begin
      Child.Visible := False;
      Inc(Result);
    end;
    if Child is TWinControl then Inc(Result, HideHelpButtons(TWinControl(Child)));
  end;
end;

procedure THelpButtonHider.FormVisibleChanged(Sender: TObject; Form: TCustomForm);
begin
  if Form.Visible then HideHelpButtons(Form);
end;

procedure InstallHelpButtonHider;
begin
  if Hider <> nil then Exit;
  Hider := THelpButtonHider.Create;
  Screen.AddHandlerFormVisibleChanged(@Hider.FormVisibleChanged);
end;

procedure RemoveHelpButtonHider;
begin
  if Hider = nil then Exit;
  Screen.RemoveHandlerFormVisibleChanged(@Hider.FormVisibleChanged);
  FreeAndNil(Hider);
end;

end.
