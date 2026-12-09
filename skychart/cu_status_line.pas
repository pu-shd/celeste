// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_status_line;

{ The status bar at the bottom of the main window. On macOS it shows one line,
  inset from the window's rounded corners, so the text is not clipped. }

{$mode objfpc}{$H+}

interface

const
  // Separates the lines of a status message joined on one line.
  StatusSeparator = '   ';
  // Clears the macOS window corner (radius about 16 points) at the text baseline.
  StatusCornerInset = 12;
  // Space above and below the single status line.
  StatusLinePadding = 4;

{ Joins the lines of Text with StatusSeparator. Blank lines are dropped and each
  line is trimmed, so a message with an empty second line ends cleanly. }
function OneLineStatus(const Text: string): string;

implementation

uses Classes, SysUtils;

function OneLineStatus(const Text: string): string;
var
  Lines: TStringList;
  Line: string;
  i: Integer;
begin
  Result := '';
  Lines := TStringList.Create;
  try
    Lines.Text := Text;
    for i := 0 to Lines.Count - 1 do
    begin
      Line := Trim(Lines[i]);
      if Line = '' then
        Continue;
      if Result <> '' then
        Result := Result + StatusSeparator;
      Result := Result + Line;
    end;
  finally
    Lines.Free;
  end;
end;

end.
