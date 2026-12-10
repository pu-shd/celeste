// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program HelpButtons;

{ On macOS the Help menu reaches the manual, so window Help buttons beside
  OK, Apply and Cancel are hidden when a window is shown. A Help button that
  belongs to a frame (a settings page's inline Help) stays. }

{$mode objfpc}{$H+}

uses Interfaces, Classes, Forms, Controls, StdCtrls, ExtCtrls, Buttons, SysUtils,
  cu_dialog_buttons;

var
  Checks: Integer = 0;

procedure Check(Condition: Boolean; const Description: string);
begin
  if not Condition then
  begin
    WriteLn(StdErr, 'FAIL: ', Description);
    Halt(1);
  end;
  Inc(Checks);
end;

function Button(Parent: TWinControl; Owner: TComponent; const Caption: string): TButton;
begin
  Result := TButton.Create(Owner);
  Result.Caption := Caption;
  Result.Parent := Parent;
end;

var
  Form: TForm;
  Panel: TPanel;
  Frame: TFrame;
  Ok, Cancel, Help, Translated, FrameHelp: TButton;
  Speed: TSpeedButton;
begin
  Application.Initialize;
  Check(IsHelpCaption('Help') and IsHelpCaption('&Help') and IsHelpCaption(' help '),
    'Help captions match with or without an accelerator');
  Check(not IsHelpCaption('Helper') and not IsHelpCaption('OK'), 'other captions do not match');
  Form := TForm.CreateNew(nil);
  try
    Panel := TPanel.Create(Form);
    Panel.Parent := Form;
    Ok := Button(Panel, Form, 'OK');
    Cancel := Button(Panel, Form, 'Cancel');
    Help := Button(Panel, Form, 'Help');
    Translated := Button(Form, Form, '&Help');
    Speed := TSpeedButton.Create(Form);
    Speed.Caption := 'Help';
    Speed.Parent := Form;
    Frame := TFrame.Create(Form);
    Frame.Parent := Form;
    FrameHelp := Button(Frame, Frame, 'Help');
    InstallHelpButtonHider;
    Form.Show;
    Application.ProcessMessages;
    Check(not Help.Visible and not Translated.Visible, 'window Help buttons are hidden on show');
    Check(Ok.Visible and Cancel.Visible, 'OK and Cancel stay');
    Check(FrameHelp.Visible, 'an inline Help button in a settings frame stays');
    Check(Speed.Visible, 'toolbar speed buttons are not dialog buttons');
    Help.Visible := True;
    Check(HideHelpButtons(Form) = 1, 'hiding reports the buttons it hid');
    RemoveHelpButtonHider;
    Form.Hide;
    Help.Visible := True;
    Form.Show;
    Application.ProcessMessages;
    Check(Help.Visible, 'removing the hider stops it');
  finally
    Form.Free;
  end;
  WriteLn('PASS: ', Checks, ' help button checks');
end.
