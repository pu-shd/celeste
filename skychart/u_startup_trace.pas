// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 catoastro contributors
unit u_startup_trace;

{$mode objfpc}{$H+}

interface

type
  TStartupTraceLog = procedure(MessageText: string);

procedure InstallStartupTrace(Log: TStartupTraceLog);
procedure SetStartupPhase(Phase: string);
procedure MarkStartupComplete;

implementation

uses SysUtils;

var
  LogMessage: TStartupTraceLog = nil;
  CurrentPhase: string = 'program initialization';
  Complete: Boolean = False;
  Installed: Boolean = False;

procedure Emit(MessageText: string);
begin
  if Assigned(LogMessage) then
    LogMessage(MessageText);
end;

procedure TraceProcessExit;
begin
  if Complete then
    Emit('Application exited (code ' + IntToStr(ExitCode) + ')')
  else
    Emit('Startup stopped before completion at ' + CurrentPhase +
      ' (code ' + IntToStr(ExitCode) + ')');
end;

procedure InstallStartupTrace(Log: TStartupTraceLog);
begin
  LogMessage := Log;
  if not Installed then begin
    AddExitProc(@TraceProcessExit);
    Installed := True;
  end;
end;

procedure SetStartupPhase(Phase: string);
begin
  CurrentPhase := Phase;
  Emit('Startup phase: ' + CurrentPhase);
end;

procedure MarkStartupComplete;
begin
  Complete := True;
  Emit('Startup complete');
end;

end.
