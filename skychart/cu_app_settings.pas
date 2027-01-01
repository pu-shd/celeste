// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_app_settings;

{ Settings the macOS Settings window names by key, such as Appearance's
  chart choices: the icon theme, night vision's colour, the chart
  information in the menu bar, the position in the title bar, and
  text-only object details, which replace those controls of Chart > Display
  on macOS; other systems keep them.

  The keys are cu_data_settings'. The handlers are set by
  cu_data_settings_ui, which saves and applies each change. }

{$mode objfpc}{$H+}

interface

type
  TSettingFlag = function(const Key: string): Boolean;
  TSetSettingFlag = procedure(const Key: string; Value: Boolean);
  TSettingChoices = function(const Key: string): string;
  TSettingChoice = function(const Key: string): Integer;
  TSetSettingChoice = procedure(const Key: string; Value: Integer);

  TSettingHandlers = record
    Flag: TSettingFlag;
    SetFlag: TSetSettingFlag;
    { A choice's names, one per line: 'theme' or 'nightColor'. }
    Choices: TSettingChoices;
    Choice: TSettingChoice;
    SetChoice: TSetSettingChoice;
  end;

var
  SettingHandlers: TSettingHandlers;

function SettingFlag(const Key: string): Boolean;
procedure SetSettingFlag(const Key: string; Value: Boolean);
function SettingChoices(const Key: string): string;
{ -1 without a handler. }
function SettingChoice(const Key: string): Integer;
procedure SetSettingChoice(const Key: string; Value: Integer);

implementation

function SettingFlag(const Key: string): Boolean;
begin
  Result := Assigned(SettingHandlers.Flag) and SettingHandlers.Flag(Key);
end;

procedure SetSettingFlag(const Key: string; Value: Boolean);
begin
  if Assigned(SettingHandlers.SetFlag) then
    SettingHandlers.SetFlag(Key, Value);
end;

function SettingChoices(const Key: string): string;
begin
  if Assigned(SettingHandlers.Choices) then
    Result := SettingHandlers.Choices(Key)
  else
    Result := '';
end;

function SettingChoice(const Key: string): Integer;
begin
  if Assigned(SettingHandlers.Choice) then
    Result := SettingHandlers.Choice(Key)
  else
    Result := -1;
end;

procedure SetSettingChoice(const Key: string; Value: Integer);
begin
  if Assigned(SettingHandlers.SetChoice) then
    SettingHandlers.SetChoice(Key, Value);
end;

end.
