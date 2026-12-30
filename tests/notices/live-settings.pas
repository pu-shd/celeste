// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program LiveSettings;

{ On macOS the Setup windows have no OK, Apply or Cancel: TLiveSettings hides
  the button bar and applies each change once the controls stop changing.
  These checks guard against the failures that design invites: a change that
  is never applied, a redraw at every poll while nothing changes, a change
  lost when the window closes before the next poll, a hidden OK still
  answering Return, Observatory saving each half-typed site name to the
  favorites instead of saving the site once at close, and a list's items
  changing without its selection, as Solar System's ephemeris order does
  when an ephemeris is added or the defaults restored, never applying. }

{$mode objfpc}{$H+}

uses Interfaces, Classes, Forms, Controls, StdCtrls, ExtCtrls, ComCtrls, Grids,
  Graphics, LCLType, SysUtils, cu_live_settings;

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

type
  TCounter = class
    Applied, Done: Integer;
    procedure Apply(Sender: TObject);
    procedure Finish(Sender: TObject);
  end;

procedure TCounter.Apply(Sender: TObject);
begin
  Inc(Applied);
end;

procedure TCounter.Finish(Sender: TObject);
begin
  Inc(Done);
end;

type
  TSetupForm = class(TForm)
  public
    Bar: TPanel;
    Ok, Apply, Cancel: TButton;
    Edit: TEdit;
    Box: TCheckBox;
    Combo: TComboBox;
    Radio: TRadioGroup;
    Track: TTrackBar;
    Grid: TStringGrid;
    Order: TListBox;
    Swatch: TShape;
    Note: TLabel;
    Shown: Integer;
    procedure ShowIt(Sender: TObject);
    constructor Build;
  end;

procedure TSetupForm.ShowIt(Sender: TObject);
begin
  // As a Setup window's FormShow loads its page from the settings.
  Inc(Shown);
  Edit.Text := '45';
end;

constructor TSetupForm.Build;

  function Button(const Caption: string): TButton;
  begin
    Result := TButton.Create(Self);
    Result.Caption := Caption;
    Result.Parent := Bar;
  end;

begin
  inherited CreateNew(nil);
  Bar := TPanel.Create(Self);
  Bar.Parent := Self;
  Bar.Align := alBottom;
  Ok := Button('OK');
  Ok.Default := True;
  Ok.ModalResult := mrOk;
  Apply := Button('Apply');
  Cancel := Button('Cancel');
  Cancel.Cancel := True;
  Edit := TEdit.Create(Self);
  Edit.Parent := Self;
  Box := TCheckBox.Create(Self);
  Box.Parent := Self;
  Combo := TComboBox.Create(Self);
  Combo.Parent := Self;
  Combo.Items.CommaText := 'One,Two';
  Combo.ItemIndex := 0;
  Radio := TRadioGroup.Create(Self);
  Radio.Parent := Self;
  Radio.Items.CommaText := 'A,B';
  Radio.ItemIndex := 0;
  Track := TTrackBar.Create(Self);
  Track.Parent := Self;
  Grid := TStringGrid.Create(Self);
  Grid.Parent := Self;
  Grid.RowCount := 3;
  Grid.ColCount := 3;
  Order := TListBox.Create(Self);
  Order.Parent := Self;
  Order.Items.CommaText := '441,440';
  Swatch := TShape.Create(Self);
  Swatch.Parent := Self;
  Swatch.Brush.Color := clRed;
  Note := TLabel.Create(Self);
  Note.Parent := Self;
  OnShow := @ShowIt;
end;

{ Polls twice, as two timer ticks, and reports how many applies they made. }
function Polled(Live: TLiveSettings; Counter: TCounter): Integer;
var
  Before: Integer;
begin
  Before := Counter.Applied;
  Live.Poll;
  Live.Poll;
  Result := Counter.Applied - Before;
end;

var
  Form: TSetupForm;
  Live: TLiveSettings;
  Counter: TCounter;
  Before: string;
  Key: Word;
begin
  Application.Initialize;
  Check(IsCloseKey(VK_ESCAPE, []), 'Escape closes');
  Check(not IsCloseKey(VK_W, []) and not IsCloseKey(VK_ESCAPE, [ssShift]) and
    not IsCloseKey(VK_RETURN, []), 'other keys do not close');

  Counter := TCounter.Create;
  Form := TSetupForm.Build;
  try
    Before := ControlState(Form);
    Form.Note.Caption := 'Pointer at 12h 30m';
    Check(ControlState(Form) = Before, 'labels are not settings');
    Form.Edit.Text := '12';
    Check(ControlState(Form) <> Before, 'edit text is a setting');

    Live := TLiveSettings.Attach(Form, Form.Bar, @Counter.Apply);
    Check(Live.Owner = Form, 'the form owns the live settings');
    Check(not Form.Bar.Visible, 'the OK, Apply and Cancel bar is hidden');
    Check(not Form.Ok.Default and not Form.Cancel.Cancel,
      'the hidden OK and Cancel no longer answer Return and Escape');
    Form.Show;
    Application.ProcessMessages;
    Live.Timer.Enabled := False;
    Check(Form.Shown = 1, 'the form''s own OnShow still runs');
    Check(Form.Edit.Text = '45', 'the page loaded by OnShow is the starting point');
    Live.Poll;
    Live.Poll;
    Check(Counter.Applied = 0, 'showing the window applies nothing');

    Form.Edit.Text := '4';
    Live.Poll;
    Check(Counter.Applied = 0, 'a change still being typed waits for the next poll');
    Form.Edit.Text := '46';
    Live.Poll;
    Check(Counter.Applied = 0, 'typing that continues keeps waiting');
    Live.Poll;
    Check(Counter.Applied = 1, 'a change applies once the controls stop changing');
    Live.Poll;
    Live.Poll;
    Check(Counter.Applied = 1, 'polls without a change apply nothing');

    Form.Box.Checked := True;
    Check(Polled(Live, Counter) = 1, 'a check box change applies');
    Form.Combo.ItemIndex := 1;
    Check(Polled(Live, Counter) = 1, 'a pop-up choice applies');
    Form.Radio.ItemIndex := 1;
    Check(Polled(Live, Counter) = 1, 'a radio choice applies');
    Form.Track.Position := 5;
    Check(Polled(Live, Counter) = 1, 'a slider change applies');
    Form.Grid.Cells[1, 1] := 'x';
    Check(Polled(Live, Counter) = 1, 'a grid cell change applies');
    Form.Order.Items.Insert(0, '430');
    Check(Polled(Live, Counter) = 1, 'a list''s items changing applies, its selection unchanged');
    Form.Swatch.Brush.Color := clBlue;
    Check(Polled(Live, Counter) = 1, 'a color swatch change applies');
    Form.Note.Caption := 'RA 1h';
    Check(Polled(Live, Counter) = 0, 'a label change does not apply');

    Form.Edit.Text := '47';
    Form.Close;
    Application.ProcessMessages;
    Check(Counter.Applied = 9, 'closing applies a change the polls had not reached');
    Check(not Live.Timer.Enabled, 'polling stops while the window is closed');
    // Update > Comet, Asteroid and Great Red Spot borrow Solar System and
    // show its bar again as they finish; the next showing hides it.
    Form.Bar.Visible := True;
    Form.Show;
    Check(not Form.Bar.Visible, 'the bar stays hidden after other code shows it');
    Application.ProcessMessages;
    Live.Timer.Enabled := False;
    Form.Close;
    Application.ProcessMessages;
    Check(Counter.Applied = 9, 'closing without a change applies nothing');
    Check(Live.ApplyCount = 9, 'the live settings count every apply');
  finally
    Form.Free;
  end;

  // Observatory: Apply while editing, and the favorites-saving Apply once at close.
  Counter.Applied := 0;
  Form := TSetupForm.Build;
  try
    Live := TLiveSettings.Attach(Form, Form.Bar, @Counter.Apply, @Counter.Finish);
    Form.Show;
    Application.ProcessMessages;
    Live.Timer.Enabled := False;
    Form.Edit.Text := 'H';
    Live.Poll;
    Live.Poll;
    Form.Edit.Text := 'Home';
    Live.Poll;
    Live.Poll;
    Check((Counter.Applied = 2) and (Counter.Done = 0), 'editing applies without saving the site');
    Form.Close;
    Application.ProcessMessages;
    Check((Counter.Done = 1) and (Counter.Applied = 2), 'closing saves the site once');
    Form.Show;
    Application.ProcessMessages;
    Live.Timer.Enabled := False;
    Form.Close;
    Application.ProcessMessages;
    Check(Counter.Done = 1, 'closing without a change does not save the site again');
  finally
    Form.Free;
  end;

  // A window with nothing to apply, such as the tool box script list.
  Form := TSetupForm.Build;
  try
    Live := TLiveSettings.Attach(Form, Form.Bar, nil);
    Form.Show;
    Application.ProcessMessages;
    Live.Timer.Enabled := False;
    Form.Edit.Text := 'changed';
    Live.Poll;
    Live.Poll;
    Form.Close;
    Application.ProcessMessages;
    Check(not Form.Bar.Visible and not Form.Visible, 'a window without Apply loses its Close bar');
    Key := VK_ESCAPE;
    Check(IsCloseKey(Key, []), 'Escape is a close key');
  finally
    Form.Free;
  end;
  Counter.Free;
  WriteLn('PASS: ', Checks, ' live settings checks');
end.
