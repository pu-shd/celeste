// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_language_settings;

{ The language choice on the General pane of the macOS Settings window. It
  replaces the Language page of Setup > General on macOS; other systems keep
  that page.

  The choices are the ones Setup lists: the system default, then each
  language in data/language/skychart.lang that has its skychart.<code>.po
  translation. The main form owns the language and assigns the handlers. }

{$mode objfpc}{$H+}

interface

uses Classes;

type
  TLanguageText = function: string of object;
  TLanguageUse = procedure(const Code: string) of object;

  TLanguageSettingsHandlers = record
    { The folder holding skychart.lang and the translations. }
    Folder: TLanguageText;
    { The system language, shown with the default choice. }
    SystemLanguage: TLanguageText;
    { The chosen language code; empty for the system default. }
    Language: TLanguageText;
    UseLanguage: TLanguageUse;
  end;

var
  LanguageSettings: TLanguageSettingsHandlers;

{ Fills Codes and Names with the choices, the system default first (code ''). }
procedure ReadLanguages(const Folder, SystemLanguage: string; Codes, Names: TStrings);
{ The names of the choices, one per line. }
function LanguageNames: string;
{ The position of the chosen language among the choices. }
function LanguageSelection: Integer;
{ Switches to the choice at Index when it differs from the current one. }
procedure SetLanguageSelection(Index: Integer);
procedure ClearLanguageSettings;

implementation

uses SysUtils;

procedure ReadLanguages(const Folder, SystemLanguage: string; Codes, Names: TStrings);
var
  Lines: TStringList;
  Line, Code, Name, Dir: string;
  Space: Integer;
begin
  Codes.Clear;
  Names.Clear;
  Codes.Add('');
  if SystemLanguage = '' then
    Names.Add('System Default')
  else
    Names.Add('System Default (' + SystemLanguage + ')');
  Dir := IncludeTrailingPathDelimiter(Folder);
  if not FileExists(Dir + 'skychart.lang') then Exit;
  Lines := TStringList.Create;
  try
    try
      Lines.LoadFromFile(Dir + 'skychart.lang');
    except
      Exit;
    end;
    for Line in Lines do
    begin
      Space := Pos(' ', Trim(Line));
      if Space = 0 then Continue;
      Code := Copy(Trim(Line), 1, Space - 1);
      Name := Trim(Copy(Trim(Line), Space + 1, MaxInt));
      // As Setup: offer only languages whose translation is installed.
      if (Name <> '') and FileExists(Dir + 'skychart.' + Code + '.po') then
      begin
        Codes.Add(Code);
        Names.Add(Name + ' (' + Code + ')');
      end;
    end;
  finally
    Lines.Free;
  end;
end;

procedure Choices(Codes, Names: TStrings);
var
  Folder, System: string;
begin
  Folder := '';
  System := '';
  if Assigned(LanguageSettings.Folder) then Folder := LanguageSettings.Folder();
  if Assigned(LanguageSettings.SystemLanguage) then
    System := LanguageSettings.SystemLanguage();
  ReadLanguages(Folder, System, Codes, Names);
end;

function CurrentLanguage: string;
begin
  if Assigned(LanguageSettings.Language) then
    Result := LanguageSettings.Language()
  else
    Result := '';
end;

function LanguageNames: string;
var
  Codes, Names: TStringList;
  i: Integer;
begin
  Codes := TStringList.Create;
  Names := TStringList.Create;
  try
    Choices(Codes, Names);
    Result := '';
    for i := 0 to Names.Count - 1 do
    begin
      if i > 0 then Result := Result + #10;
      Result := Result + Names[i];
    end;
  finally
    Codes.Free;
    Names.Free;
  end;
end;

function LanguageSelection: Integer;
var
  Codes, Names: TStringList;
begin
  Codes := TStringList.Create;
  Names := TStringList.Create;
  try
    Choices(Codes, Names);
    Result := Codes.IndexOf(CurrentLanguage);
    if Result < 0 then Result := 0;
  finally
    Codes.Free;
    Names.Free;
  end;
end;

procedure SetLanguageSelection(Index: Integer);
var
  Codes, Names: TStringList;
begin
  if not Assigned(LanguageSettings.UseLanguage) then Exit;
  Codes := TStringList.Create;
  Names := TStringList.Create;
  try
    Choices(Codes, Names);
    if (Index < 0) or (Index >= Codes.Count) then Exit;
    if Codes[Index] <> CurrentLanguage then
      LanguageSettings.UseLanguage(Codes[Index]);
  finally
    Codes.Free;
    Names.Free;
  end;
end;

procedure ClearLanguageSettings;
begin
  LanguageSettings := Default(TLanguageSettingsHandlers);
end;

end.
