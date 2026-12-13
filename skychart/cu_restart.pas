// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_restart;

{ Starting Celeste again after a change that needs a restart (screen
  resolution, personal data folder, language and the like).

  The main form used to run ParamStr(0) through the shell, unquoted, so an
  executable path with a space in it ("Celeste Test.app", a folder such as
  "My Apps") was split by the shell and Celeste quit without coming back.
  On Unix the executable is now started directly, with no shell, so the path
  is passed as one argument whatever it contains. }

{$mode objfpc}{$H+}

interface

{ Starts Executable as a new process and returns its process id (0 when no
  id is available). The caller does not wait for it. }
function RestartProcess(const Executable: string): Integer;

implementation

uses
  {$ifdef unix}BaseUnix,{$endif} u_util;

function RestartProcess(const Executable: string): Integer;
begin
  {$ifdef unix}
  Result := ExecFork(Executable);
  // ExecFork returns 0 in the child only when exec failed. Leave at once, so
  // the child does not run the rest of the quitting application's shutdown.
  if Result = 0 then
    fpExit(127);
  {$else}
  ExecNoWait(Executable);
  Result := 0;
  {$endif}
end;

end.
