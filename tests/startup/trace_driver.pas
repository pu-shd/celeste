// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 catoastro contributors
program TraceDriver;
{$mode objfpc}{$H+}
uses u_startup_trace;
procedure Log(MessageText: string);
begin
  WriteLn(MessageText);
end;
begin
  InstallStartupTrace(@Log);
  SetStartupPhase('database initialization');
  if ParamStr(1) = 'early' then Halt(17);
  MarkStartupComplete;
end.
