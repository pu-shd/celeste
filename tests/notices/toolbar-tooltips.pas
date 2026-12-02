// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program ToolbarToolTips;

{$mode objfpc}{$H+}

uses Interfaces, ActnList, Buttons, ComCtrls, Controls, ExtCtrls, Forms, SysUtils,
  Types, cu_toolbar;

type
  TTestToolbar = class(TCelesteToolBar)
    function HintFor(Control: TControl): String;
    function HintAt(const Position: TPoint): String;
  end;

var
  Checks: Integer = 0;

function TTestToolbar.HintFor(Control: TControl): String;
begin
  Result := ToolTipTextAt(Control.ClientToParent(
    Point(Control.Width div 2, Control.Height div 2), Self));
end;

function TTestToolbar.HintAt(const Position: TPoint): String;
begin
  Result := ToolTipTextAt(Position);
end;

procedure Require(Condition: Boolean; const Description: String);
begin
  if not Condition then raise Exception.Create(Description);
  Inc(Checks);
end;

procedure TestToolTips;
var
  Form: TForm;
  Toolbar: TTestToolbar;
  Search, Divider: TToolButton;
  Panel: TPanel;
  SpeedButton: TSpeedButton;
  Action: TAction;
begin
  Form := TForm.CreateNew(nil);
  try
    Toolbar := TTestToolbar.Create(Form);
    Toolbar.Parent := Form;
    Toolbar.Align := alTop;
    Toolbar.Height := 32;
    Toolbar.ShowHint := True;

    Action := TAction.Create(Form);
    Action.Caption := 'Search for a catalog object';
    Action.Hint := 'Advanced search|Search the catalog by name';
    Search := TToolButton.Create(Toolbar);
    Search.Parent := Toolbar;
    Search.Action := Action;
    Divider := TToolButton.Create(Toolbar);
    Divider.Parent := Toolbar;
    Divider.Style := tbsDivider;
    Divider.Hint := 'Divider';

    Panel := TPanel.Create(Toolbar);
    Panel.Parent := Toolbar;
    Panel.SetBounds(100, 0, 32, 28);
    SpeedButton := TSpeedButton.Create(Panel);
    SpeedButton.Parent := Panel;
    SpeedButton.Align := alClient;
    SpeedButton.Hint := 'More stars';

    Form.Show;
    Application.ProcessMessages;
    Require(not Toolbar.ShowCaptions, 'toolbar starts with compact buttons');
    Require(Toolbar.HintFor(Search) = 'Advanced search', 'hover uses the short action hint');
    Require(Toolbar.HintFor(Divider) = '', 'divider has no tooltip');
    Require(Toolbar.HintFor(SpeedButton) = 'More stars', 'nested toolbar button has a tooltip');
    Require(not Search.ShowHint and Panel.ShowHint, 'the panel retains its Lazarus hint setting');
    Require(Toolbar.HintAt(Point(-1, 0)) = '', 'outside the toolbar has no tooltip');

    Action.Hint := 'Recherche avancée';
    Require(Toolbar.HintFor(Search) = 'Recherche avancée', 'updated action hint appears on hover');
    Toolbar.ButtonWidth := 36;
    Application.ProcessMessages;
    Require(Toolbar.HintFor(Search) = 'Recherche avancée', 'button still has a hint after resize');

    Application.ShowHint := False;
    Require(Toolbar.HintFor(Search) = '', 'tooltips honor the application hint setting');
    Application.ShowHint := True;
    Require(not Toolbar.ShowCaptions, 'tooltips leave button captions off');
  finally
    Form.Free;
  end;
  Application.ProcessMessages;
end;

begin
  Application.Initialize;
  TestToolTips;
  WriteLn('PASS: ', Checks, ' Cocoa toolbar tooltip checks');
end.
