// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 NavCeleste contributors
program ArgumentRecorder;
{$mode objfpc}{$H+}
uses Classes;
var Text: TStringList;
begin
  Text := TStringList.Create;
  try Text.Add(ParamStr(2)); Text.SaveToFile(ParamStr(1)); finally Text.Free; end;
  WriteLn('PASS: child argument recorded');
end.
