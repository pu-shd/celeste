// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_general_settings;

{ The General pane of the macOS Settings window. Celeste keeps the values in
  the [main] section of skychart.ini; the Swift window reads and writes them
  here, and the main form saves and applies them through OnGeneralSettingsChange. }

{$mode objfpc}{$H+}

interface

uses Classes, LCLType;

const
  PromptSaveOnExitKey = 'PromptSaveOnExit';
  NativeKeyboardShortcutsKey = 'NativeKeyboardShortcuts';
  DefaultPromptSaveOnExit = False;
  DefaultNativeKeyboardShortcuts = True;
  PromptSaveOnChartCloseKey = 'PromptSaveOnChartClose';
  { On by default: closing a chart tab otherwise loses the chart. }
  DefaultPromptSaveOnChartClose = True;

type
  TGeneralSettingsChange = procedure of object;

var
  OnGeneralSettingsChange: TGeneralSettingsChange = nil;

function PromptSaveOnExit: Boolean;
procedure SetPromptSaveOnExit(Value: Boolean);
function NativeKeyboardShortcuts: Boolean;
procedure SetNativeKeyboardShortcuts(Value: Boolean);
{ Load values read from skychart.ini without notifying the main form. }
procedure LoadGeneralSettings(PromptSave, NativeShortcuts: Boolean);
{ Whether closing one chart, while others stay open, asks to save it first. }
function PromptSaveOnChartClose: Boolean;
procedure SetPromptSaveOnChartClose(Value: Boolean);
{ Load the value read from skychart.ini without notifying the main form. }
procedure LoadPromptSaveOnChartClose(Value: Boolean);

{ The shortcut a menu command uses when native shortcuts are on. Control
  becomes Command, except where macOS reserves the Command form:
  Control-Tab stays (Command-Tab switches apps), Control-M stays (Command-M
  minimizes), and Close Chart's Control-X becomes Command-W (Command-X is Cut). }
function NativeShortCut(Value: TShortCut): TShortCut;
{ The shortcut to show for Original in the selected mode. }
function KeyboardShortCut(Original: TShortCut; Native: Boolean): TShortCut;

implementation

var
  FPromptSaveOnExit: Boolean = DefaultPromptSaveOnExit;
  FNativeKeyboardShortcuts: Boolean = DefaultNativeKeyboardShortcuts;
  FPromptSaveOnChartClose: Boolean = DefaultPromptSaveOnChartClose;

procedure Changed;
begin
  if Assigned(OnGeneralSettingsChange) then OnGeneralSettingsChange();
end;

function PromptSaveOnExit: Boolean;
begin
  Result := FPromptSaveOnExit;
end;

procedure SetPromptSaveOnExit(Value: Boolean);
begin
  if Value = FPromptSaveOnExit then Exit;
  FPromptSaveOnExit := Value;
  Changed;
end;

function NativeKeyboardShortcuts: Boolean;
begin
  Result := FNativeKeyboardShortcuts;
end;

procedure SetNativeKeyboardShortcuts(Value: Boolean);
begin
  if Value = FNativeKeyboardShortcuts then Exit;
  FNativeKeyboardShortcuts := Value;
  Changed;
end;

procedure LoadGeneralSettings(PromptSave, NativeShortcuts: Boolean);
begin
  FPromptSaveOnExit := PromptSave;
  FNativeKeyboardShortcuts := NativeShortcuts;
end;

function PromptSaveOnChartClose: Boolean;
begin
  Result := FPromptSaveOnChartClose;
end;

procedure SetPromptSaveOnChartClose(Value: Boolean);
begin
  if Value = FPromptSaveOnChartClose then Exit;
  FPromptSaveOnChartClose := Value;
  Changed;
end;

procedure LoadPromptSaveOnChartClose(Value: Boolean);
begin
  FPromptSaveOnChartClose := Value;
end;

function NativeShortCut(Value: TShortCut): TShortCut;
var Key: Word; Modifiers: TShortCut;
begin
  Result := Value;
  Key := Value and $FF;
  Modifiers := Value and not TShortCut($FF);
  if (Modifiers and scCtrl = 0) or (Modifiers and scMeta <> 0) then Exit;
  if Key = VK_TAB then Exit;
  if (Key = VK_M) and (Modifiers = scCtrl) then Exit;
  if (Key = VK_X) and (Modifiers = scCtrl) then Exit(scMeta or VK_W);
  Result := (Modifiers and not scCtrl) or scMeta or Key;
end;

function KeyboardShortCut(Original: TShortCut; Native: Boolean): TShortCut;
begin
  if Native then Result := NativeShortCut(Original) else Result := Original;
end;

end.
