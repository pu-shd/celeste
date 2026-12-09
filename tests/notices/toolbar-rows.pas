// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program ToolbarRows;

{ Celeste sizes its toolbars from TCelesteToolBar.RowsHeight and ColumnsWidth, so
  buttons that do not fit wrap onto extra rows or columns instead of being cut off. }

{$mode objfpc}{$H+}

uses Interfaces, ComCtrls, Controls, Forms, SysUtils, cu_toolbar;

const
  ButtonCount = 12;
  ButtonSize = 40;
  RowHeight = 46;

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

var
  Form: TForm;
  Bar, Side: TCelesteToolBar;
  Button: TToolButton;
  I, Wide, Narrow, Tall, Short: Integer;

begin
  Application.Initialize;
  Form := TForm.CreateNew(nil);
  try
    Form.SetBounds(0, 0, 1000, 300);
    Bar := TCelesteToolBar.Create(Form);
    Bar.Parent := Form;
    Bar.Align := alTop;
    Bar.ButtonWidth := ButtonSize;
    Bar.ButtonHeight := RowHeight;
    Bar.Wrapable := True;
    for I := 0 to ButtonCount - 1 do
    begin
      Button := TToolButton.Create(Bar);
      Button.Caption := '';
      Button.Parent := Bar;
    end;
    // A vertical bar like the right-hand zoom and direction bar.
    Side := TCelesteToolBar.Create(Form);
    Side.Parent := Form;
    Side.Align := alLeft;
    Side.Width := ButtonSize + 4;
    Side.ButtonWidth := ButtonSize;
    Side.ButtonHeight := ButtonSize;
    Side.Wrapable := True;
    for I := 0 to ButtonCount - 1 do
    begin
      Button := TToolButton.Create(Side);
      Button.Caption := '';
      Button.Parent := Side;
    end;
    Form.HandleNeeded;

    Wide := Bar.RowsHeight(ButtonCount * ButtonSize + 100);
    Require((Wide >= RowHeight) and (Wide < 2 * RowHeight),
      Format('one row when every button fits (%d)', [Wide]));
    // Four buttons per row: three rows.
    Narrow := Bar.RowsHeight(4 * ButtonSize + ButtonSize div 2);
    Require((Narrow >= 3 * RowHeight) and (Narrow < 4 * RowHeight),
      Format('three rows when four buttons fit per row (%d)', [Narrow]));
    Require(Bar.RowsHeight(ButtonSize) >= ButtonCount * RowHeight,
      'one button per row when the bar is one button wide');
    Tall := Side.ColumnsWidth(ButtonCount * ButtonSize + 100);
    Require((Tall >= ButtonSize) and (Tall < 2 * ButtonSize),
      Format('one column when every button fits (%d)', [Tall]));
    // Five buttons per column: three columns.
    Short := Side.ColumnsWidth(5 * ButtonSize + ButtonSize div 2);
    Require((Short >= 3 * ButtonSize) and (Short < 4 * ButtonSize),
      Format('three columns when five buttons fit per column (%d)', [Short]));
    // Measuring must not move the buttons.
    Require(Bar.Buttons[ButtonCount - 1].Top = Bar.Buttons[0].Top,
      'measuring leaves the buttons where they are');
  finally
    Form.Free;
  end;
  WriteLn(Format('PASS: %d toolbar row and column checks', [Checks]));
end.
