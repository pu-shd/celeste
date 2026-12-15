// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program GeneralSettings;

{ The General pane of macOS Settings:
  - native shortcuts turn Control into Command, except where macOS reserves
    the Command form (Tab, M, and X for Close Chart, which becomes Command-W);
  - a settings change notifies the main form once and loading does not. }

{$mode objfpc}{$H+}

uses Interfaces, Classes, Forms, Menus, LCLType, LCLProc, SysUtils, cu_general_settings;

type
  TChanges = class
    Count: Integer;
    procedure Changed;
  end;

var
  Checks: Integer = 0;

procedure TChanges.Changed;
begin
  Inc(Count);
end;

procedure Check(Condition: Boolean; const Description: string);
begin
  if not Condition then
  begin
    WriteLn(StdErr, 'FAIL: ', Description);
    Halt(1);
  end;
  Inc(Checks);
end;

var
  Changes: TChanges;
begin
  Application.Initialize;
  // Every Control shortcut Celeste's main menu uses, in its native form.
  Check(NativeShortCut(scCtrl or VK_T) = scMeta or VK_T, 'New Chart becomes Command-T');
  Check(NativeShortCut(scCtrl or VK_O) = scMeta or VK_O, 'Open becomes Command-O');
  Check(NativeShortCut(scCtrl or scShift or VK_S) = scMeta or scShift or VK_S,
    'Save As keeps Shift with Command');
  Check(NativeShortCut(scCtrl or VK_P) = scMeta or VK_P, 'Print becomes Command-P');
  Check(NativeShortCut(scCtrl or VK_Z) = scMeta or VK_Z, 'Undo becomes Command-Z');
  Check(NativeShortCut(scCtrl or scShift or VK_Z) = scMeta or scShift or VK_Z,
    'Redo becomes Shift-Command-Z');
  Check(NativeShortCut(scCtrl or VK_C) = scMeta or VK_C, 'Copy becomes Command-C');
  Check(NativeShortCut(scCtrl or VK_X) = scMeta or VK_W,
    'Close Chart becomes Command-W, not Cut');
  Check(NativeShortCut(scCtrl or VK_M) = scCtrl or VK_M, 'Control-M stays: Command-M minimizes');
  Check(NativeShortCut(scCtrl or scShift or VK_M) = scMeta or scShift or VK_M,
    'only the bare Control-M is reserved');
  Check(NativeShortCut(scCtrl or VK_TAB) = scCtrl or VK_TAB,
    'Control-Tab stays: Command-Tab switches apps');
  Check(NativeShortCut(VK_F11) = VK_F11, 'function keys are unchanged');
  Check(NativeShortCut(scMeta or VK_OEM_COMMA) = scMeta or VK_OEM_COMMA,
    'Command shortcuts are unchanged');
  Check(NativeShortCut(scCtrl or scMeta or VK_F) = scCtrl or scMeta or VK_F,
    'Control-Command shortcuts are unchanged');
  Check(KeyboardShortCut(scCtrl or VK_T, False) = scCtrl or VK_T,
    'with native shortcuts off the Control shortcut stays');
  Check(ShortCutToText(KeyboardShortCut(scCtrl or VK_O, True)) =
    ShortCutToText(scMeta or VK_O), 'menus show the Command form');

  Check(NativeKeyboardShortcuts = DefaultNativeKeyboardShortcuts, 'native shortcuts default');
  Check(DefaultNativeKeyboardShortcuts, 'native shortcuts are on by default');
  Check(not PromptSaveOnExit and not DefaultPromptSaveOnExit,
    'Celeste saves at quit without asking by default');
  Changes := TChanges.Create;
  OnGeneralSettingsChange := @Changes.Changed;
  LoadGeneralSettings(True, False);
  Check(PromptSaveOnExit and not NativeKeyboardShortcuts and (Changes.Count = 0),
    'loading saved values does not notify');
  SetNativeKeyboardShortcuts(True);
  Check(NativeKeyboardShortcuts and (Changes.Count = 1), 'a change notifies once');
  SetNativeKeyboardShortcuts(True);
  Check(Changes.Count = 1, 'an unchanged value does not notify');
  SetPromptSaveOnExit(False);
  Check(not PromptSaveOnExit and (Changes.Count = 2), 'the save prompt can be turned off');
  // Closing a chart tab loses the chart, so Celeste asks by default.
  Check(PromptSaveOnChartClose and DefaultPromptSaveOnChartClose,
    'Celeste asks to save a closing chart by default');
  LoadGeneralSettings(False, True);
  Check(PromptSaveOnChartClose, 'loading the other General values keeps the chart close prompt');
  LoadPromptSaveOnChartClose(False);
  Check(not PromptSaveOnChartClose and (Changes.Count = 2),
    'loading the chart close prompt does not notify');
  SetPromptSaveOnChartClose(True);
  Check(PromptSaveOnChartClose and (Changes.Count = 3), 'the chart close prompt can be turned on');
  SetPromptSaveOnChartClose(True);
  Check(Changes.Count = 3, 'an unchanged chart close prompt does not notify');
  OnGeneralSettingsChange := nil;
  Changes.Free;

  WriteLn('PASS: ', Checks, ' general settings checks');
end.
