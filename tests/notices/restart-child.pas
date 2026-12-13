// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program RestartRecorder;

{ Stands in for Celeste when the restart test starts it again: it is run with
  no arguments, as the restart runs Celeste, and records the path it was
  started as next to itself. }

{$mode objfpc}{$H+}

uses Classes, SysUtils;

var
  Text: TStringList;
begin
  Text := TStringList.Create;
  try
    Text.Add(ParamStr(0));
    Text.SaveToFile(ExtractFilePath(ParamStr(0)) + 'restarted.txt');
  finally
    Text.Free;
  end;
end.
