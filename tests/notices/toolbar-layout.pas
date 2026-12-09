// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program ToolbarLayout;

{ The toolbar editor must keep the saved button order when the bar wraps onto
  extra rows, both for a new bar and when it loads a layout again. }

{$mode objfpc}{$H+}

uses Interfaces, Forms, Classes, SysUtils, ActnList, ComCtrls, Controls, cu_toolbar,
  pu_edittoolbar;

const
  ActionCount = 12;

var
  Checks: Integer = 0;

procedure Require(Condition: Boolean; const Description: String);
begin
  if not Condition then
  begin
    WriteLn('FAILED: ', Description);
    Halt(1);
  end;
  Inc(Checks);
end;

function Order(Bar: TToolBar): String;
var
  Sorted: TList;
  I, J: Integer;
  A, B: TControl;
begin
  // Reading order: row by row, then left to right.
  Sorted := TList.Create;
  try
    for I := 0 to Bar.ControlCount - 1 do
      if Bar.Controls[I].Visible then
        Sorted.Add(Bar.Controls[I]);
    for I := 0 to Sorted.Count - 2 do
      for J := 0 to Sorted.Count - 2 - I do
      begin
        A := TControl(Sorted[J]);
        B := TControl(Sorted[J + 1]);
        if (A.Top > B.Top) or ((A.Top = B.Top) and (A.Left > B.Left)) then
          Sorted.Exchange(J, J + 1);
      end;
    Result := '';
    for I := 0 to Sorted.Count - 1 do
      Result := Result + TToolButton(Sorted[I]).Action.Name + ' ';
  finally
    Sorted.Free;
  end;
end;

var
  Form: TForm;
  Actions: TActionList;
  Action: TAction;
  Bar: TCelesteToolBar;
  Editor: Tf_edittoolbar;
  Layout: TStringList;
  Expected: String;
  I, Pass, Rows: Integer;

begin
  Application.Initialize;
  Form := TForm.CreateNew(nil);
  Layout := TStringList.Create;
  try
    Form.SetBounds(0, 0, 400, 300);
    Actions := TActionList.Create(Form);
    Expected := '';
    for I := 0 to ActionCount - 1 do
    begin
      Action := TAction.Create(Form);
      Action.Name := Format('Act%.2d', [I]);
      Action.Caption := Action.Name;
      Action.Hint := 'Hint ' + Action.Name;
      Action.Category := 'Test';
      Action.ActionList := Actions;
      Layout.Add('0;' + Action.Name);
      Expected := Expected + Action.Name + ' ';
    end;
    Bar := TCelesteToolBar.Create(Form);
    Bar.Name := 'TestBar';
    Bar.Caption := 'Test bar';
    Bar.Parent := Form;
    Bar.Align := alTop;
    Bar.ButtonWidth := 40;
    Bar.ButtonHeight := 30;
    Bar.Height := 200;
    Bar.Wrapable := True;
    Form.Show;

    Application.CreateForm(Tf_edittoolbar, Editor);
    Editor.ClearAction;
    Editor.AddAction(Actions, 'Test');
    Editor.ClearControl;
    Editor.ClearToolbar;
    Editor.DefaultToolbar := Bar.Caption;
    Editor.AddToolbar(Bar);
    Editor.ProcessActions;
    // Twelve 40-pixel buttons do not fit in 400 pixels, so the bar has two rows.
    for Pass := 1 to 2 do
    begin
      Editor.LoadToolbar(0, Layout);
      Editor.ActivateToolbar;
      Application.ProcessMessages;
      Require(Bar.Wrapable, 'the bar still wraps after loading');
      Rows := 0;
      for I := 0 to Bar.ButtonCount - 1 do
        if Bar.Buttons[I].Top > Bar.Buttons[0].Top then
          Rows := 2;
      Require(Rows = 2, 'the buttons need two rows');
      Require(Order(Bar) = Expected,
        Format('load %d keeps the saved order: %s', [Pass, Order(Bar)]));
    end;
  finally
    Layout.Free;
    Form.Free;
  end;
  WriteLn(Format('PASS: %d toolbar layout checks', [Checks]));
end.
